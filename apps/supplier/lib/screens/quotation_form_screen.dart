import 'package:material_ui/material_ui.dart';
import 'package:nakservis_core/nakservis_core.dart';

import '../app.dart';
import '../supplier_api.dart';

/// Write an itemised quotation. Returns the updated booking when sent.
class QuotationFormScreen extends StatefulWidget {
  const QuotationFormScreen({super.key, required this.job, this.startFrom});

  final Booking job;

  /// A previous quotation to start from (e.g. a declined one being revised).
  final Quotation? startFrom;

  @override
  State<QuotationFormScreen> createState() => _QuotationFormScreenState();
}

class _Line {
  _Line({String description = '', int quantity = 1, int? unitPriceSen})
    : description = TextEditingController(text: description),
      quantity = TextEditingController(text: '$quantity'),
      price = TextEditingController(
        text: unitPriceSen == null ? '' : formatRinggit(unitPriceSen).replaceFirst('RM ', '').replaceAll(',', ''),
      );

  final TextEditingController description;
  final TextEditingController quantity;
  final TextEditingController price;

  int? get qty => int.tryParse(quantity.text.trim());
  int? get priceSen => parseRinggit(price.text);

  void dispose() {
    description.dispose();
    quantity.dispose();
    price.dispose();
  }
}

class _QuotationFormScreenState extends State<QuotationFormScreen> {
  final _form = GlobalKey<FormState>();
  late final List<_Line> _lines = [
    for (final i in widget.startFrom?.items ?? const <QuotationItem>[])
      _Line(description: i.description, quantity: i.quantity, unitPriceSen: i.unitPriceSen),
  ];
  late final _note = TextEditingController(text: widget.startFrom?.note ?? '');
  bool _sending = false;
  String? _error;

  @override
  void initState() {
    super.initState();
    if (_lines.isEmpty) _lines.add(_Line(description: widget.job.service?.name ?? ''));
  }

  @override
  void dispose() {
    for (final l in _lines) {
      l.dispose();
    }
    _note.dispose();
    super.dispose();
  }

  late final num? _payoutPercent = AppServices.of(context).profile.profile?.payoutPercent;

  int get _total => _lines.fold(0, (sum, l) => sum + (l.qty ?? 0) * (l.priceSen ?? 0));

  Future<void> _send() async {
    if (!_form.currentState!.validate()) return;
    final ok = await showDialog<bool>(
      context: context,
      builder: (context) => AlertDialog(
        title: Text(tr('Send {0} to the customer?', [formatRinggit(_total)])),
        content: Text(
          tr('The customer pays for it or declines it in their app. You can start the job once it is paid.'),
        ),
        actions: [
          TextButton(onPressed: () => Navigator.pop(context, false), child: Text(tr('Back'))),
          TextButton(onPressed: () => Navigator.pop(context, true), child: Text(tr('Send'))),
        ],
      ),
    );
    if (ok != true || !mounted) return;

    setState(() {
      _sending = true;
      _error = null;
    });
    final navigator = Navigator.of(context);
    try {
      final job = await AppServices.of(context).supplier.sendQuotation(widget.job.id, [
        for (final l in _lines)
          QuotationItem(description: l.description.text.trim(), quantity: l.qty!, unitPriceSen: l.priceSen!),
      ], note: _note.text);
      navigator.pop(job);
    } on ApiException catch (e) {
      if (mounted) setState(() => _error = e.message);
    } finally {
      if (mounted) setState(() => _sending = false);
    }
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(title: Text(tr('Quotation'))),
      body: Form(
        key: _form,
        onChanged: () => setState(() {}),
        child: ListView(
          padding: const EdgeInsets.fromLTRB(16, 16, 16, 24),
          children: [
            Text(
              tr('List each part of the work. The customer sees every line and the total.'),
              style: const TextStyle(color: NakColors.muted, height: 1.45),
            ),
            const SizedBox(height: 12),
            for (final (i, line) in _lines.indexed)
              Card(
                margin: const EdgeInsets.only(bottom: 12),
                child: Padding(
                  padding: const EdgeInsets.fromLTRB(14, 8, 8, 14),
                  child: Column(
                    children: [
                      Row(
                        children: [
                          Expanded(
                            child: Text(tr('Item {0}', [i + 1]), style: const TextStyle(fontWeight: FontWeight.w700)),
                          ),
                          if (_lines.length > 1)
                            IconButton(
                              tooltip: tr('Remove item {0}', [i + 1]),
                              icon: const Icon(Icons.delete_outline),
                              onPressed: () => setState(() => _lines.removeAt(i).dispose()),
                            ),
                        ],
                      ),
                      TextFormField(
                        controller: line.description,
                        maxLength: 200,
                        decoration: InputDecoration(labelText: tr('Description'), counterText: ''),
                        validator: (v) => (v == null || v.trim().isEmpty) ? tr('Describe this item.') : null,
                      ),
                      const SizedBox(height: 10),
                      Row(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          SizedBox(
                            width: 90,
                            child: TextFormField(
                              controller: line.quantity,
                              keyboardType: TextInputType.number,
                              decoration: InputDecoration(labelText: tr('Qty')),
                              validator: (v) {
                                final n = int.tryParse(v?.trim() ?? '');
                                return (n == null || n < 1 || n > 999) ? '1–999' : null;
                              },
                            ),
                          ),
                          const SizedBox(width: 10),
                          Expanded(
                            child: TextFormField(
                              controller: line.price,
                              keyboardType: const TextInputType.numberWithOptions(decimal: true),
                              decoration: InputDecoration(labelText: tr('Price each (RM)'), prefixText: 'RM '),
                              validator: (v) => parseRinggit(v ?? '') == null ? tr('e.g. 120 or 120.50') : null,
                            ),
                          ),
                        ],
                      ),
                    ],
                  ),
                ),
              ),
            if (_lines.length < 20)
              Align(
                alignment: Alignment.centerLeft,
                child: TextButton.icon(
                  onPressed: () => setState(() => _lines.add(_Line())),
                  icon: const Icon(Icons.add),
                  label: Text(tr('Add item')),
                ),
              ),
            const SizedBox(height: 8),
            TextFormField(
              controller: _note,
              maxLength: 1000,
              maxLines: 3,
              minLines: 1,
              decoration: InputDecoration(labelText: tr('Note for the customer (optional)')),
            ),
          ],
        ),
      ),
      bottomNavigationBar: SafeArea(
        child: Container(
          padding: const EdgeInsets.fromLTRB(16, 12, 16, 12),
          decoration: const BoxDecoration(
            color: NakColors.surface,
            border: Border(top: BorderSide(color: NakColors.border)),
          ),
          child: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              if (_error != null) ...[ErrorNotice(_error!), const SizedBox(height: 10)],
              Row(
                children: [
                  Expanded(
                    child: Text(tr('Total'), style: TextStyle(fontWeight: FontWeight.w800)),
                  ),
                  Text(formatRinggit(_total), style: const TextStyle(fontWeight: FontWeight.w800, fontSize: 18)),
                ],
              ),
              if (_payoutPercent != null && _total > 0) ...[
                const SizedBox(height: 2),
                Align(
                  alignment: Alignment.centerRight,
                  child: Text(
                    tr('You receive {0} ({1}%) after the job is done', [
                      formatRinggit(_total - (_total * (100 - _payoutPercent) / 100).round()),
                      _payoutPercent.toStringAsFixed(0),
                    ]),
                    style: const TextStyle(color: NakColors.muted, fontSize: 12),
                  ),
                ),
              ],
              const SizedBox(height: 10),
              PrimaryButton(label: tr('Send quotation'), loading: _sending, onPressed: _send),
            ],
          ),
        ),
      ),
    );
  }
}
