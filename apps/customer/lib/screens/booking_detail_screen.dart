import 'dart:async';

import 'package:material_ui/material_ui.dart';
import 'package:nakservis_core/nakservis_core.dart';

import '../app.dart';

/// One booking: its status, the supplier once confirmed, and cancel.
class BookingDetailScreen extends StatefulWidget {
  const BookingDetailScreen({super.key, required this.initial});

  final Booking initial;

  /// How often to check for a supplier while matching.
  static const refreshEvery = Duration(seconds: 20);

  @override
  State<BookingDetailScreen> createState() => _BookingDetailScreenState();
}

class _BookingDetailScreenState extends State<BookingDetailScreen> {
  late Booking _booking = widget.initial;
  Timer? _timer;
  String? _error;
  bool _cancelling = false;

  @override
  void initState() {
    super.initState();
    _timer = Timer.periodic(BookingDetailScreen.refreshEvery, (_) {
      if (_booking.status == BookingStatus.matching) _refresh();
    });
  }

  @override
  void dispose() {
    _timer?.cancel();
    super.dispose();
  }

  Future<void> _refresh() async {
    try {
      final b = await AppServices.of(context).bookings.get(_booking.id);
      if (mounted) setState(() => _booking = b);
    } on ApiException catch (e) {
      if (mounted) setState(() => _error = e.message);
    }
  }

  Future<void> _cancel() async {
    final reason = TextEditingController();
    final confirmed = await showDialog<bool>(
      context: context,
      builder: (context) => AlertDialog(
        title: const Text('Cancel this booking?'),
        content: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            Text(_booking.status == BookingStatus.accepted
                ? 'The supplier will see that you cancelled.'
                : "We'll stop looking for a supplier."),
            const SizedBox(height: 12),
            TextField(
              controller: reason,
              maxLength: 500,
              decoration: const InputDecoration(labelText: 'Reason (optional)'),
            ),
          ],
        ),
        actions: [
          TextButton(onPressed: () => Navigator.pop(context, false), child: const Text('Keep booking')),
          TextButton(
            onPressed: () => Navigator.pop(context, true),
            style: TextButton.styleFrom(foregroundColor: NakColors.error),
            child: const Text('Cancel booking'),
          ),
        ],
      ),
    );
    final text = reason.text;
    reason.dispose();
    if (confirmed != true || !mounted) return;

    setState(() {
      _cancelling = true;
      _error = null;
    });
    try {
      final b = await AppServices.of(context).bookings.cancel(_booking.id, reason: text);
      if (mounted) setState(() => _booking = b);
    } on ApiException catch (e) {
      if (mounted) setState(() => _error = e.message);
    } finally {
      if (mounted) setState(() => _cancelling = false);
    }
  }

  @override
  Widget build(BuildContext context) {
    final b = _booking;
    final service = b.service;

    return Scaffold(
      appBar: AppBar(title: Text(b.reference)),
      body: RefreshIndicator(
        onRefresh: _refresh,
        child: ListView(
          padding: const EdgeInsets.all(20),
          children: [
            _StatusPanel(booking: b),
            const SizedBox(height: 16),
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
                            service == null ? 'Service' : service.name,
                            style: const TextStyle(fontSize: 16, fontWeight: FontWeight.w800),
                          ),
                        ),
                        BookingStatusChip(b.status),
                      ],
                    ),
                    if (service?.category != null) ...[
                      const SizedBox(height: 2),
                      Text(service!.category!.name, style: const TextStyle(color: NakColors.muted)),
                    ],
                    const SizedBox(height: 12),
                    _Row('Date', formatDay(b.preferredDate)),
                    if (b.visitTime != null) _Row('Visit time', formatTime(b.visitTime!)),
                    if (b.area != null) _Row('Area', b.area!.label),
                    if (b.address != null) _Row('Address', b.address!),
                    if (b.notes != null) _Row('Your note', b.notes!),
                  ],
                ),
              ),
            ),
            if (b.supplier != null) ...[
              const SizedBox(height: 16),
              Card(
                child: Padding(
                  padding: const EdgeInsets.all(16),
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      const Text('Your supplier', style: TextStyle(color: NakColors.muted, fontSize: 13)),
                      const SizedBox(height: 4),
                      Text(
                        b.supplier!.businessName ?? b.supplier!.name,
                        style: const TextStyle(fontSize: 16, fontWeight: FontWeight.w800),
                      ),
                      if (b.supplier!.businessName != null) Text('Contact: ${b.supplier!.name}'),
                      if (b.supplier!.phone != null) PhoneLink(b.supplier!.phone!),
                    ],
                  ),
                ),
              ),
            ],
            if (_error != null) ...[const SizedBox(height: 16), ErrorNotice(_error!)],
            if (b.status.canCancel) ...[
              const SizedBox(height: 20),
              OutlinedButton(
                style: OutlinedButton.styleFrom(
                  foregroundColor: NakColors.error,
                  side: const BorderSide(color: NakColors.error),
                ),
                onPressed: _cancelling ? null : _cancel,
                child: Text(_cancelling ? 'Cancelling…' : 'Cancel booking'),
              ),
            ],
          ],
        ),
      ),
    );
  }
}

class _StatusPanel extends StatelessWidget {
  const _StatusPanel({required this.booking});

  final Booking booking;

  @override
  Widget build(BuildContext context) {
    final (icon, title, body, bg, fg) = switch (booking.status) {
      BookingStatus.matching => (
          Icons.search,
          'Finding a verified supplier',
          "We're offering your booking to verified suppliers in your area, one at a time. "
              "You'll see who accepted here. Pull down to check.",
          NakColors.amberTint,
          NakColors.amberText,
        ),
      BookingStatus.accepted => (
          Icons.check_circle_outline,
          'Booking confirmed',
          '${booking.supplier?.businessName ?? 'Your supplier'} will visit on ${formatDay(booking.preferredDate)}'
              '${booking.visitTime == null ? '' : ' at ${formatTime(booking.visitTime!)}'}. '
              "They'll send a quotation for you to approve before any work is charged.",
          NakColors.primaryTint,
          NakColors.primaryDark,
        ),
      BookingStatus.noSupplier => (
          Icons.event_busy_outlined,
          'No supplier available',
          'Sorry, no verified supplier could take this booking. Try another date, or book again later.',
          NakColors.errorTint,
          const Color(0xFF912018),
        ),
      BookingStatus.cancelled => (
          Icons.cancel_outlined,
          'Booking cancelled',
          booking.cancelledBy == 'admin'
              ? 'NAKservis cancelled this booking${booking.cancelReason == null ? '.' : ': ${booking.cancelReason}'}'
              : 'You cancelled this booking.',
          NakColors.background,
          NakColors.body,
        ),
    };
    return Semantics(
      liveRegion: true,
      child: Container(
        padding: const EdgeInsets.all(16),
        decoration: BoxDecoration(color: bg, borderRadius: BorderRadius.circular(16)),
        child: Row(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Icon(icon, color: fg),
            const SizedBox(width: 12),
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(title, style: TextStyle(color: fg, fontWeight: FontWeight.w800, fontSize: 16)),
                  const SizedBox(height: 4),
                  Text(body, style: TextStyle(color: fg, fontSize: 13, height: 1.45)),
                ],
              ),
            ),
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
          SizedBox(width: 92, child: Text(label, style: const TextStyle(color: NakColors.muted, fontSize: 13))),
          Expanded(child: Text(value, style: const TextStyle(fontSize: 14))),
        ],
      ),
    );
  }
}
