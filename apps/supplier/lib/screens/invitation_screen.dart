import 'dart:async';

import 'package:material_ui/material_ui.dart';
import 'package:nakservis_core/nakservis_core.dart';

import '../app.dart';
import '../supplier_api.dart';
import 'job_screen.dart';

/// A booking offered to this supplier: accept with a visit time, or decline.
class InvitationScreen extends StatefulWidget {
  const InvitationScreen({super.key, required this.invitation});

  final Invitation invitation;

  @override
  State<InvitationScreen> createState() => _InvitationScreenState();
}

class _InvitationScreenState extends State<InvitationScreen> {
  Timer? _ticker;
  String? _error;
  bool _busy = false;

  @override
  void initState() {
    super.initState();
    // Keep the countdown current.
    _ticker = Timer.periodic(const Duration(seconds: 30), (_) => setState(() {}));
  }

  @override
  void dispose() {
    _ticker?.cancel();
    super.dispose();
  }

  Invitation get _inv => widget.invitation;

  /// This supplier's working hours on the booking's weekday.
  List<AvailabilitySlot> _hoursThatDay() {
    final date = DateTime.parse(_inv.booking.preferredDate);
    final dayOfWeek = date.weekday % 7; // Dart: Mon=1..Sun=7 → API: Sun=0..Sat=6
    final slots = AppServices.of(context).profile.profile?.availability ?? const <AvailabilitySlot>[];
    return slots.where((s) => s.dayOfWeek == dayOfWeek).toList();
  }

  Future<void> _accept() async {
    final hours = _hoursThatDay();
    final first = hours.isEmpty ? '09:00' : hours.first.startTime;
    final parts = first.split(':');
    final picked = await showTimePicker(
      context: context,
      initialTime: TimeOfDay(hour: int.parse(parts[0]), minute: int.parse(parts[1])),
      helpText: tr('Visit time on {0}', [formatDay(_inv.booking.preferredDate)]),
      initialEntryMode: TimePickerEntryMode.input,
    );
    if (picked == null || !mounted) return;
    final visit = '${picked.hour.toString().padLeft(2, '0')}:${picked.minute.toString().padLeft(2, '0')}';

    setState(() {
      _busy = true;
      _error = null;
    });
    final services = AppServices.of(context);
    final navigator = Navigator.of(context);
    try {
      final booking = await services.supplier.accept(_inv.id, visit);
      final job = MaterialPageRoute<void>(builder: (_) => JobScreen(initial: booking, justAccepted: true));
      // The screen that opened this one waits until the job screen closes too, then refreshes its lists.
      navigator.pushReplacement(job, result: job.popped);
    } on ApiException catch (e) {
      if (mounted) setState(() => _error = e.fieldError('visit_time') ?? e.message);
    } finally {
      if (mounted) setState(() => _busy = false);
    }
  }

  Future<void> _decline() async {
    final reason = TextEditingController();
    final confirmed = await showDialog<bool>(
      context: context,
      builder: (context) => AlertDialog(
        title: Text(tr('Decline this booking?')),
        content: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            Text(tr("We'll offer it to another supplier.")),
            const SizedBox(height: 12),
            TextField(
              controller: reason,
              maxLength: 500,
              decoration: InputDecoration(
                labelText: tr('Reason (optional)'),
                hintText: tr('e.g. Fully booked that day'),
              ),
            ),
          ],
        ),
        actions: [
          TextButton(onPressed: () => Navigator.pop(context, false), child: Text(tr('Back'))),
          TextButton(onPressed: () => Navigator.pop(context, true), child: Text(tr('Decline'))),
        ],
      ),
    );
    final text = reason.text;
    reason.dispose();
    if (confirmed != true || !mounted) return;

    setState(() {
      _busy = true;
      _error = null;
    });
    final services = AppServices.of(context);
    final navigator = Navigator.of(context);
    final messenger = ScaffoldMessenger.of(context);
    try {
      await services.supplier.decline(_inv.id, reason: text);
      messenger
        ..clearSnackBars()
        ..showSnackBar(SnackBar(content: Text(tr('Booking declined'))));
      navigator.pop(true);
    } on ApiException catch (e) {
      if (mounted) setState(() => _error = e.message);
    } finally {
      if (mounted) setState(() => _busy = false);
    }
  }

  @override
  Widget build(BuildContext context) {
    final b = _inv.booking;
    final remaining = formatRemaining(_inv.expiresAt);
    final expired = remaining == 'expired';
    final hours = _hoursThatDay();

    return Scaffold(
      appBar: AppBar(title: Text(tr('Booking invitation'))),
      body: ListView(
        padding: const EdgeInsets.all(16),
        children: [
          Container(
            padding: const EdgeInsets.all(12),
            decoration: BoxDecoration(
              color: expired ? NakColors.errorTint : NakColors.amberTint,
              borderRadius: BorderRadius.circular(12),
            ),
            child: Text(
              expired
                  ? tr('This invitation has expired.')
                  : tr('Respond within {0}, or it goes to another supplier.', [remaining]),
              style: TextStyle(
                color: expired ? const Color(0xFF912018) : NakColors.amberText,
                fontWeight: FontWeight.w600,
              ),
            ),
          ),
          const SizedBox(height: 14),
          Card(
            child: Padding(
              padding: const EdgeInsets.all(16),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(
                    [
                      if (b.service?.category != null) b.service!.category!.name,
                      b.service?.name ?? tr('Service'),
                    ].join(' · '),
                    style: const TextStyle(fontSize: 17, fontWeight: FontWeight.w800),
                  ),
                  const SizedBox(height: 10),
                  _Row(tr('Booking'), b.reference),
                  if (b.area != null) _Row(tr('Area'), b.area!.label),
                  _Row(tr('Date'), formatDay(b.preferredDate)),
                  if (b.notes != null) ...[
                    const Divider(height: 24),
                    Text(tr('Customer note'), style: TextStyle(color: NakColors.muted, fontSize: 12)),
                    const SizedBox(height: 4),
                    Text(b.notes!, style: const TextStyle(height: 1.5)),
                  ],
                ],
              ),
            ),
          ),
          const SizedBox(height: 10),
          Text(
            [
              tr('The full address and customer contact are shared after you accept.'),
              if (hours.isNotEmpty)
                tr('Your hours that day: {0}.', [
                  hours.map((h) => '${formatTime(h.startTime)}–${formatTime(h.endTime)}').join(', '),
                ]),
            ].join(' '),
            style: const TextStyle(color: NakColors.muted, fontSize: 12, height: 1.5),
          ),
          if (_error != null) ...[const SizedBox(height: 14), ErrorNotice(_error!)],
          const SizedBox(height: 18),
          PrimaryButton(label: tr('Accept and choose visit time'), loading: _busy, onPressed: expired ? null : _accept),
          const SizedBox(height: 10),
          OutlinedButton(onPressed: (_busy || expired) ? null : _decline, child: Text(tr('Decline'))),
        ],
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
      padding: const EdgeInsets.only(top: 6),
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          SizedBox(
            width: 80,
            child: Text(label, style: const TextStyle(color: NakColors.muted, fontSize: 13)),
          ),
          Expanded(
            child: Text(value, style: const TextStyle(fontWeight: FontWeight.w600)),
          ),
        ],
      ),
    );
  }
}
