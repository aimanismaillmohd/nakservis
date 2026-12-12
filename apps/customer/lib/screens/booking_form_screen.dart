import 'package:material_ui/material_ui.dart';
import 'package:nakservis_core/nakservis_core.dart';

import '../app.dart';
import 'booking_detail_screen.dart';

/// Book a service: area, address, preferred date and a note for the supplier.
class BookingFormScreen extends StatefulWidget {
  const BookingFormScreen({super.key, required this.service, this.categoryName, this.copyFrom});

  final Service service;
  final String? categoryName;

  /// "Book again": fills in the district, address and note of an earlier booking (not the date).
  final Booking? copyFrom;

  /// Bookings open from tomorrow up to 14 days ahead (same rule as the API).
  static const minDaysAhead = 1;
  static const maxDaysAhead = 14;

  @override
  State<BookingFormScreen> createState() => _BookingFormScreenState();
}

class _BookingFormScreenState extends State<BookingFormScreen> {
  final _formKey = GlobalKey<FormState>();
  final _address = TextEditingController();
  final _notes = TextEditingController();
  Area? _area;
  DateTime? _date;
  Map<String, String?> _fieldErrors = {};
  String? _error;
  bool _saving = false;

  @override
  void initState() {
    super.initState();
    final from = widget.copyFrom;
    if (from != null) {
      _address.text = from.address ?? '';
      _notes.text = from.notes ?? '';
      if (from.area?.isOpen ?? false) _area = from.area;
    }
  }

  @override
  void dispose() {
    _address.dispose();
    _notes.dispose();
    super.dispose();
  }

  Future<void> _pickArea() async {
    final picked = await Navigator.of(context).push<Area>(
      MaterialPageRoute(builder: (_) => AreaPickerScreen(selected: _area)),
    );
    if (picked != null) setState(() => _area = picked);
  }

  Future<void> _pickDate() async {
    final today = DateUtils.dateOnly(DateTime.now());
    final first = today.add(const Duration(days: BookingFormScreen.minDaysAhead));
    final picked = await showDatePicker(
      context: context,
      firstDate: first,
      lastDate: today.add(const Duration(days: BookingFormScreen.maxDaysAhead)),
      initialDate: _date ?? first,
      helpText: tr('Preferred date'),
    );
    if (picked != null) setState(() => _date = picked);
  }

  Future<void> _submit() async {
    setState(() {
      _fieldErrors = {
        'area_id': _area == null ? tr('Choose your area.') : null,
        'preferred_date': _date == null ? tr('Choose a date.') : null,
      };
      _error = null;
    });
    final formOk = _formKey.currentState!.validate();
    if (!formOk || _area == null || _date == null) return;

    setState(() => _saving = true);
    final navigator = Navigator.of(context);
    try {
      final booking = await AppServices.of(context).bookings.create(
            serviceId: widget.service.id,
            areaId: _area!.id,
            address: _address.text,
            preferredDate: toYmd(_date!),
            notes: _notes.text,
          );
      navigator.pushReplacement(MaterialPageRoute<void>(builder: (_) => BookingDetailScreen(initial: booking)));
    } on ApiException catch (e) {
      if (!mounted) return;
      setState(() {
        _fieldErrors = {for (final k in e.errors.keys) k: e.fieldError(k)};
        _error = e.errors.isEmpty ? e.message : null;
      });
    } finally {
      if (mounted) setState(() => _saving = false);
    }
  }

  @override
  Widget build(BuildContext context) {
    final text = Theme.of(context).textTheme;
    final category = widget.categoryName ?? widget.service.category?.name;

    return Scaffold(
      appBar: AppBar(title: Text(tr('Book a service'))),
      body: SafeArea(
        child: Form(
          key: _formKey,
          child: ListView(
            padding: const EdgeInsets.all(20),
            children: [
              Container(
                padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 12),
                decoration: BoxDecoration(color: NakColors.primaryTint, borderRadius: BorderRadius.circular(12)),
                child: Text(
                  category == null ? widget.service.name : '$category · ${widget.service.name}',
                  style: const TextStyle(color: NakColors.primaryDark, fontWeight: FontWeight.w600),
                ),
              ),
              const SizedBox(height: 20),
              _PickerField(
                label: tr('Area'),
                value: _area?.label,
                placeholder: tr('Choose your area'),
                icon: Icons.location_on_outlined,
                error: _fieldErrors['area_id'],
                onTap: _pickArea,
              ),
              const SizedBox(height: 16),
              TextFormField(
                controller: _address,
                minLines: 2,
                maxLines: 4,
                maxLength: 500,
                textCapitalization: TextCapitalization.words,
                autofillHints: const [AutofillHints.fullStreetAddress],
                decoration: InputDecoration(
                  labelText: tr('Service address'),
                  hintText: tr('House number, street, taman, postcode'),
                  helperText: tr('Shared with the supplier only after they accept.'),
                  alignLabelWithHint: true,
                  errorText: _fieldErrors['address'],
                ),
                validator: (v) => (v == null || v.trim().isEmpty) ? tr('Enter the address.') : null,
              ),
              const SizedBox(height: 16),
              _PickerField(
                label: tr('Preferred date'),
                value: _date == null ? null : formatDay(toYmd(_date!)),
                placeholder: tr('Choose a date'),
                icon: Icons.event_outlined,
                error: _fieldErrors['preferred_date'],
                helper: tr('The supplier proposes a time on this day when they accept.'),
                onTap: _pickDate,
              ),
              const SizedBox(height: 16),
              TextFormField(
                controller: _notes,
                minLines: 3,
                maxLines: 6,
                maxLength: 1000,
                decoration: InputDecoration(
                  labelText: tr('Describe the problem (optional)'),
                  hintText: tr('e.g. Unit in master bedroom drips water and is not cold.'),
                  alignLabelWithHint: true,
                  errorText: _fieldErrors['notes'],
                ),
              ),
              if (_error != null) ...[const SizedBox(height: 8), ErrorNotice(_error!)],
              const SizedBox(height: 20),
              Text(
                tr("We'll offer your booking to a verified supplier near you. You won't pay anything now."),
                style: text.bodySmall?.copyWith(color: NakColors.muted, height: 1.45),
              ),
              const SizedBox(height: 12),
              PrimaryButton(label: tr('Submit booking'), loading: _saving, onPressed: _submit),
            ],
          ),
        ),
      ),
    );
  }
}

/// A tappable field that opens a picker.
class _PickerField extends StatelessWidget {
  const _PickerField({
    required this.label,
    required this.value,
    required this.placeholder,
    required this.icon,
    required this.onTap,
    this.error,
    this.helper,
  });

  final String label;
  final String? value;
  final String placeholder;
  final IconData icon;
  final VoidCallback onTap;
  final String? error;
  final String? helper;

  @override
  Widget build(BuildContext context) {
    return Semantics(
      button: true,
      child: InkWell(
        onTap: onTap,
        borderRadius: BorderRadius.circular(12),
        child: InputDecorator(
          isEmpty: value == null,
          decoration: InputDecoration(
            labelText: label,
            prefixIcon: Icon(icon),
            suffixIcon: const Icon(Icons.expand_more),
            errorText: error,
            helperText: helper,
            helperMaxLines: 2,
          ),
          child: Text(value ?? placeholder, style: TextStyle(color: value == null ? NakColors.muted : null)),
        ),
      ),
    );
  }
}

/// Choose one district, grouped by state, with search. Districts that are not
/// open show "Coming soon" and cannot be picked.
class AreaPickerScreen extends StatefulWidget {
  const AreaPickerScreen({super.key, this.selected});

  final Area? selected;

  @override
  State<AreaPickerScreen> createState() => _AreaPickerScreenState();
}

class _AreaPickerScreenState extends State<AreaPickerScreen> {
  late Future<List<Area>> _future;
  String _query = '';

  void _showComingSoon(Area area) {
    showDialog<void>(
      context: context,
      builder: (context) => AlertDialog(
        title: Text(tr('Coming soon to {0}', [area.name])),
        content: Text(
          tr("NAKservis! isn't taking bookings in {0} yet. We're opening districts across Malaysia one by one. Please check again soon.", [area.label]),
        ),
        actions: [
          TextButton(
              onPressed: () => Navigator.of(context).pop(),
              child: const Text('OK')),
        ],
      ),
    );
  }

  @override
  void initState() {
    super.initState();
    _future = AppServices.of(context).catalogue.areas();
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(title: Text(tr('Your area'))),
      body: FutureBuilder<List<Area>>(
        future: _future,
        builder: (context, snap) {
          if (snap.hasError) {
            final e = snap.error;
            return LoadError(
              message: e is ApiException ? e.message : tr('Could not load areas.'),
              onRetry: () => setState(() => _future = AppServices.of(context).catalogue.areas()),
            );
          }
          if (!snap.hasData) return const Center(child: CircularProgressIndicator());

          final q = _query.trim().toLowerCase();
          final matches = snap.data!.where((a) => q.isEmpty || a.label.toLowerCase().contains(q));
          final groups = groupAreasOpenFirst(matches);
          return ListView(
            padding: const EdgeInsets.only(bottom: 24),
            children: [
              Padding(
                padding: const EdgeInsets.fromLTRB(16, 16, 16, 8),
                child: TextField(
                  onChanged: (v) => setState(() => _query = v),
                  decoration: InputDecoration(hintText: tr('Search your district or state'), prefixIcon: Icon(Icons.search)),
                ),
              ),
              if (groups.isEmpty)
                Padding(
                  padding: EdgeInsets.all(24),
                  child: Text(
                    tr('No matching area. NAKservis! may not serve your area yet.'),
                    textAlign: TextAlign.center,
                    style: TextStyle(color: NakColors.body),
                  ),
                ),
              for (final (state, areas) in groups) ...[
                Padding(
                  padding: const EdgeInsets.fromLTRB(16, 16, 16, 4),
                  child: Text(state, style: const TextStyle(fontWeight: FontWeight.w700, color: NakColors.muted)),
                ),
                for (final a in areas)
                  ListTile(
                    title: Text(a.name,
                        style: a.isOpen
                            ? null
                            : const TextStyle(color: NakColors.muted)),
                    trailing: !a.isOpen
                        ? const ComingSoonLabel()
                        : a.id == widget.selected?.id
                            ? const Icon(Icons.check, color: NakColors.primary)
                            : null,
                    onTap: a.isOpen
                        ? () => Navigator.of(context).pop(a)
                        : () => _showComingSoon(a),
                  ),
              ],
            ],
          );
        },
      ),
    );
  }
}
