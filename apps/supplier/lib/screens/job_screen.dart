import 'dart:async';

import 'package:material_ui/material_ui.dart';
import 'package:nakservis_core/nakservis_core.dart';

import '../app.dart';
import '../supplier_api.dart';
import 'quotation_form_screen.dart';

/// An accepted booking: where, when and who, then quotation → start → done (ADR 0006).
class JobScreen extends StatefulWidget {
  const JobScreen({super.key, required this.initial, this.justAccepted = false});

  final Booking initial;
  final bool justAccepted;

  @override
  State<JobScreen> createState() => _JobScreenState();
}

class _JobScreenState extends State<JobScreen> {
  late Booking _job = widget.initial;
  String? _error;
  bool _busy = false;
  Timer? _timer;

  /// How often to check whether the customer answered, while the job is open.
  static const _refreshEvery = Duration(seconds: 30);

  @override
  void initState() {
    super.initState();
    _timer = Timer.periodic(_refreshEvery, (_) {
      if (_job.status.isOpen) _refresh();
    });
  }

  @override
  void dispose() {
    _timer?.cancel();
    super.dispose();
  }

  Future<void> _writeQuotation() async {
    final declined = _job.quotations.where((q) => q.status == QuotationStatus.declined).firstOrNull;
    final updated = await Navigator.of(context).push<Booking>(
      MaterialPageRoute(
        builder: (_) => QuotationFormScreen(job: _job, startFrom: _job.pendingQuotation ?? declined),
      ),
    );
    if (updated != null && mounted) {
      setState(() => _job = updated);
      ScaffoldMessenger.of(context)
        ..clearSnackBars()
        ..showSnackBar(SnackBar(content: Text(tr('Quotation sent to the customer'))));
    }
  }

  Future<void> _step({
    required String title,
    required String body,
    required String confirm,
    required Future<Booking> Function(SupplierApi api) action,
  }) async {
    final ok = await showDialog<bool>(
      context: context,
      builder: (context) => AlertDialog(
        title: Text(title),
        content: Text(body),
        actions: [
          TextButton(onPressed: () => Navigator.pop(context, false), child: Text(tr('Back'))),
          TextButton(onPressed: () => Navigator.pop(context, true), child: Text(confirm)),
        ],
      ),
    );
    if (ok != true || !mounted) return;
    setState(() {
      _busy = true;
      _error = null;
    });
    try {
      final job = await action(AppServices.of(context).supplier);
      if (mounted) setState(() => _job = job);
    } on ApiException catch (e) {
      if (mounted) setState(() => _error = e.message);
      await _refresh();
    } finally {
      if (mounted) setState(() => _busy = false);
    }
  }

  Future<void> _refresh() async {
    try {
      final job = await AppServices.of(context).supplier.job(_job.id);
      if (mounted) setState(() => _job = job);
    } on ApiException catch (e) {
      if (mounted) setState(() => _error = e.message);
    }
  }

  @override
  Widget build(BuildContext context) {
    final b = _job;
    final cancelled = b.status == BookingStatus.cancelled;

    return Scaffold(
      appBar: AppBar(title: Text(b.reference)),
      body: RefreshIndicator(
        onRefresh: _refresh,
        child: ListView(
          padding: const EdgeInsets.all(16),
          children: [
            if (widget.justAccepted && !cancelled)
              Container(
                margin: const EdgeInsets.only(bottom: 14),
                padding: const EdgeInsets.all(12),
                decoration: BoxDecoration(color: NakColors.primaryTint, borderRadius: BorderRadius.circular(12)),
                child: Text(
                  tr('Booking accepted. The customer can now see your business name, phone number and visit time.'),
                  style: TextStyle(color: NakColors.primaryDark, height: 1.45),
                ),
              ),
            if (cancelled)
              Container(
                margin: const EdgeInsets.only(bottom: 14),
                padding: const EdgeInsets.all(12),
                decoration: BoxDecoration(color: NakColors.errorTint, borderRadius: BorderRadius.circular(12)),
                child: Text(
                  tr('This booking was cancelled{0}. Please do not visit.', [
                    b.cancelledBy == 'admin' ? tr(' by NAKservis') : tr(' by the customer'),
                  ]),
                  style: const TextStyle(color: Color(0xFF912018), height: 1.45),
                ),
              ),
            Card(
              child: Padding(
                padding: const EdgeInsets.all(16),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Row(
                      children: [
                        Expanded(
                          child: Text(
                            b.service?.name ?? tr('Service'),
                            style: const TextStyle(fontSize: 17, fontWeight: FontWeight.w800),
                          ),
                        ),
                        BookingStatusChip(b.status),
                      ],
                    ),
                    const SizedBox(height: 10),
                    _Row(
                      tr('When'),
                      [formatDay(b.preferredDate), if (b.visitTime != null) formatTime(b.visitTime!)].join(', '),
                    ),
                    if (b.address != null && !cancelled) _Row(tr('Address'), b.address!),
                    if (b.area != null) _Row(tr('Area'), b.area!.label),
                    if (b.notes != null) _Row(tr('Customer note'), b.notes!),
                  ],
                ),
              ),
            ),
            if (b.customer != null) ...[
              const SizedBox(height: 12),
              Card(
                child: Padding(
                  padding: const EdgeInsets.all(16),
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(tr('Customer'), style: TextStyle(color: NakColors.muted, fontSize: 13)),
                      const SizedBox(height: 4),
                      Text(b.customer!.name, style: const TextStyle(fontSize: 16, fontWeight: FontWeight.w800)),
                      if (b.customer!.phone != null) PhoneLink(b.customer!.phone!),
                    ],
                  ),
                ),
              ),
            ],
            if (b.status == BookingStatus.accepted ||
                b.status == BookingStatus.inProgress ||
                b.status == BookingStatus.completed) ...[
              const SizedBox(height: 12),
              _QuotationCard(job: b, busy: _busy, onWrite: _writeQuotation),
            ],
            if (_error != null) ...[const SizedBox(height: 12), ErrorNotice(_error!)],
            if (b.status == BookingStatus.accepted && b.approvedQuotation != null) ...[
              const SizedBox(height: 16),
              PrimaryButton(
                label: tr('Start job'),
                loading: _busy,
                onPressed: () => _step(
                  title: tr('Start the job now?'),
                  body: tr('The customer has paid in the app and will see that work has started.'),
                  confirm: tr('Start job'),
                  action: (api) => api.startJob(b.id),
                ),
              ),
            ],
            if (b.status == BookingStatus.inProgress) ...[
              const SizedBox(height: 16),
              PrimaryButton(
                label: tr('Mark job as done'),
                loading: _busy,
                onPressed: () => _step(
                  title: tr('Is the job done?'),
                  body: tr(
                    'The customer has already paid {0} in the app. NAKservis! will transfer your earnings to your bank account, and the customer is asked to rate your work.',
                    [formatRinggit(b.payment?.amountSen ?? 0)],
                  ),
                  confirm: tr('Job is done'),
                  action: (api) => api.completeJob(b.id),
                ),
              ),
            ],
            if (b.status == BookingStatus.completed) ...[const SizedBox(height: 12), _DoneCard(job: b)],
          ],
        ),
      ),
    );
  }
}

class _Row extends StatelessWidget {
  const _Row(this.label, this.value);

  final String label;
  final String value;

  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: const EdgeInsets.only(top: 8),
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          SizedBox(
            width: 110,
            child: Text(label, style: const TextStyle(color: NakColors.muted, fontSize: 13)),
          ),
          Expanded(child: Text(value, style: const TextStyle(fontSize: 14, height: 1.4))),
        ],
      ),
    );
  }
}

class _QuotationCard extends StatelessWidget {
  const _QuotationCard({required this.job, required this.busy, required this.onWrite});

  final Booking job;
  final bool busy;
  final VoidCallback onWrite;

  @override
  Widget build(BuildContext context) {
    final pending = job.pendingQuotation;
    final approved = job.approvedQuotation;
    final declined = job.quotations.where((q) => q.status == QuotationStatus.declined).firstOrNull;
    final canWrite = job.status == BookingStatus.accepted && approved == null;

    final (String status, Color color) = approved != null
        ? (tr('Paid by the customer: you can start'), NakColors.primaryDark)
        : pending != null
        ? (job.isPaying ? tr('The customer is paying now') : tr('Waiting for the customer to pay'), NakColors.amberText)
        : (tr('Not sent yet'), NakColors.muted);

    return Card(
      child: Padding(
        padding: const EdgeInsets.all(16),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            Text(tr('Quotation'), style: TextStyle(fontSize: 16, fontWeight: FontWeight.w800)),
            const SizedBox(height: 2),
            Text(
              status,
              style: TextStyle(color: color, fontWeight: FontWeight.w700),
            ),
            const SizedBox(height: 12),
            if (approved ?? pending case final q?)
              QuotationTable(q)
            else
              Text(
                declined != null
                    ? tr(
                        'The customer declined your quotation of {0}{1} You can send a new one, or call them to agree a price.',
                        [
                          formatRinggit(declined.totalSen),
                          declined.declineReason == null ? '.' : ': "${declined.declineReason}".',
                        ],
                      )
                    : tr(
                        'Check the job, then send the customer your price. They pay for it in the app; start work only after it shows as paid.',
                      ),
                style: const TextStyle(color: NakColors.body, height: 1.45),
              ),
            if (canWrite) ...[
              const SizedBox(height: 14),
              OutlinedButton.icon(
                onPressed: busy ? null : onWrite,
                icon: const Icon(Icons.request_quote_outlined),
                label: Text(pending != null ? tr('Send a revised quotation') : tr('Write quotation')),
              ),
            ],
          ],
        ),
      ),
    );
  }
}

class _DoneCard extends StatelessWidget {
  const _DoneCard({required this.job});

  final Booking job;

  @override
  Widget build(BuildContext context) {
    final review = job.review;
    final payout = job.payout;
    final paid = formatRinggit(job.finalAmountSen ?? 0);
    final String body;
    if (payout == null) {
      body = tr('The customer paid {0} in the app.', [paid]);
    } else if (payout.isPaid) {
      body = tr('The customer paid {0} in the app. NAKservis! transferred {1} to your bank{2}{3}.', [
        paid,
        formatRinggit(payout.netSen),
        payout.paidAt == null ? '' : ' on ${formatDay(toYmd(payout.paidAt!))}',
        payout.reference == null ? '' : tr(' (ref {0})', [payout.reference]),
      ]);
    } else {
      body = tr('The customer paid {0} in the app. NAKservis! will transfer {1} to your bank{2}{3}.', [
        paid,
        formatRinggit(payout.netSen),
        payout.commissionSen > 0 ? tr(' (after {0} commission)', [formatRinggit(payout.commissionSen)]) : '',
        payout.dueBy == null ? '' : ' by ${formatDay(payout.dueBy!)}',
      ]);
    }
    return Container(
      padding: const EdgeInsets.all(16),
      decoration: BoxDecoration(color: NakColors.primaryTint, borderRadius: BorderRadius.circular(16)),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text(
            tr('Job done'),
            style: TextStyle(color: NakColors.primaryDark, fontWeight: FontWeight.w800, fontSize: 16),
          ),
          const SizedBox(height: 4),
          Text(body, style: const TextStyle(color: NakColors.primaryDark, height: 1.45)),
          if (review != null) ...[
            const SizedBox(height: 12),
            Semantics(
              label: tr('Customer rated {0} out of 5 stars', [review.rating]),
              child: ExcludeSemantics(
                child: Row(
                  children: [
                    for (var i = 1; i <= 5; i++)
                      Icon(
                        i <= review.rating ? Icons.star_rounded : Icons.star_outline_rounded,
                        color: const Color(0xFFE8A317),
                      ),
                  ],
                ),
              ),
            ),
            if (review.comment != null) Text('"${review.comment}"', style: const TextStyle(height: 1.45)),
          ],
        ],
      ),
    );
  }
}
