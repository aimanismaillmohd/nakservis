import 'dart:async';

import 'package:material_ui/material_ui.dart';
import 'package:nakservis_core/nakservis_core.dart';

import '../app.dart';
import 'booking_form_screen.dart';
import '../customer_api.dart';

/// One booking: its status, the supplier once confirmed, quotations, payment, rating and cancel.
class BookingDetailScreen extends StatefulWidget {
  const BookingDetailScreen({super.key, required this.initial});

  final Booking initial;

  /// How often to check for news (a supplier, a quotation, job progress) while the booking is open.
  static const refreshEvery = Duration(seconds: 20);

  /// How often to check while the customer is paying on the bank's or eWallet's page.
  static const paymentRefreshEvery = Duration(seconds: 5);

  @override
  State<BookingDetailScreen> createState() => _BookingDetailScreenState();
}

class _BookingDetailScreenState extends State<BookingDetailScreen> {
  late Booking _booking = widget.initial;
  Timer? _timer;
  String? _error;
  bool _cancelling = false;
  bool _busy = false;

  /// Runs a booking action, showing its error and the updated booking.
  Future<void> _act(Future<Booking> Function(BookingApi api) action) async {
    setState(() {
      _busy = true;
      _error = null;
    });
    try {
      final b = await action(AppServices.of(context).bookings);
      if (mounted) setState(() => _booking = b);
    } on ApiException catch (e) {
      if (mounted) setState(() => _error = e.message);
      await _refresh();
    } finally {
      if (mounted) setState(() => _busy = false);
    }
  }

  Future<void> _pay(Quotation q) async {
    final method = await showModalBottomSheet<PaymentMethod>(
      context: context,
      showDragHandle: true,
      builder: (context) => SafeArea(
        child: Padding(
          padding: const EdgeInsets.fromLTRB(16, 0, 16, 16),
          child: Column(
            mainAxisSize: MainAxisSize.min,
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              Text('Pay ${formatRinggit(q.totalSen)}',
                  style: const TextStyle(fontSize: 18, fontWeight: FontWeight.w800)),
              const SizedBox(height: 4),
              const Text(
                'NAKservis! keeps your payment safe and pays the supplier only after the job is done.',
                style: TextStyle(color: NakColors.body, height: 1.45),
              ),
              const SizedBox(height: 12),
              for (final m in PaymentMethod.values)
                Card(
                  margin: const EdgeInsets.only(bottom: 8),
                  child: ListTile(
                    leading: Icon(m == PaymentMethod.fpx ? Icons.account_balance_outlined : Icons.account_balance_wallet_outlined,
                        color: NakColors.primary),
                    title: Text(m.label, style: const TextStyle(fontWeight: FontWeight.w700)),
                    subtitle: Text(m.hint),
                    trailing: const Icon(Icons.chevron_right),
                    onTap: () => Navigator.pop(context, m),
                  ),
                ),
            ],
          ),
        ),
      ),
    );
    if (method == null || !mounted) return;

    setState(() {
      _busy = true;
      _error = null;
    });
    try {
      final url = await AppServices.of(context).bookings.payQuotation(_booking.id, q.id, method);
      await openExternalUrl(Uri.parse(url));
      await _refresh(); // shows "waiting for payment"
    } on ApiException catch (e) {
      if (mounted) setState(() => _error = e.message);
      await _refresh();
    } finally {
      if (mounted) setState(() => _busy = false);
    }
  }

  Future<void> _decline(Quotation q) async {
    final reason = TextEditingController();
    final ok = await showDialog<bool>(
      context: context,
      builder: (context) => AlertDialog(
        title: const Text('Decline this quotation?'),
        content: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            const Text('The supplier can send you a new one.'),
            const SizedBox(height: 12),
            TextField(
              controller: reason,
              maxLength: 500,
              decoration: const InputDecoration(labelText: 'Reason (optional, the supplier sees it)'),
            ),
          ],
        ),
        actions: [
          TextButton(onPressed: () => Navigator.pop(context, false), child: const Text('Back')),
          TextButton(onPressed: () => Navigator.pop(context, true), child: const Text('Decline')),
        ],
      ),
    );
    final text = reason.text;
    reason.dispose();
    if (ok == true && mounted) await _act((api) => api.declineQuotation(_booking.id, q.id, reason: text));
  }

  @override
  void initState() {
    super.initState();
    _timer = Timer.periodic(BookingDetailScreen.paymentRefreshEvery, (t) {
      // Every 5 s while a payment is being made, otherwise every 20 s while the booking is open.
      final due = _booking.isPaying ||
          (t.tick % (BookingDetailScreen.refreshEvery.inSeconds ~/ BookingDetailScreen.paymentRefreshEvery.inSeconds) == 0);
      if (_booking.status.isOpen && due) _refresh();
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
            if (b.status.hasQuotationStep) ...[
              const SizedBox(height: 16),
              _QuotationCard(booking: b, busy: _busy, onPay: _pay, onDecline: _decline),
              if (b.payment != null && b.status != BookingStatus.completed) ...[
                const SizedBox(height: 16),
                _PaymentCard(booking: b),
              ],
            ],
            if (b.status == BookingStatus.completed) ...[
              const SizedBox(height: 16),
              _PaymentCard(booking: b),
              const SizedBox(height: 16),
              b.review == null
                  ? _ReviewForm(
                      busy: _busy,
                      onSubmit: (rating, comment) =>
                          _act((api) => api.review(b.id, rating: rating, comment: comment)),
                    )
                  : _ReviewDone(b.review!),
            ],
            if (_error != null) ...[const SizedBox(height: 16), ErrorNotice(_error!)],
            if (b.status.canCancel && b.isPaid) ...[
              const SizedBox(height: 20),
              const Text(
                'This job is paid, so it can no longer be cancelled in the app. '
                'If something is wrong, contact NAKservis! support for help or a refund.',
                style: TextStyle(color: NakColors.muted, fontSize: 13, height: 1.45),
              ),
            ],
            if ((b.status == BookingStatus.noSupplier || b.status == BookingStatus.cancelled) && b.service != null) ...[
              const SizedBox(height: 20),
              FilledButton.icon(
                onPressed: () => Navigator.of(context).push(
                  MaterialPageRoute<void>(builder: (_) => BookingFormScreen(service: b.service!, copyFrom: b)),
                ),
                icon: const Icon(Icons.replay),
                label: Text(b.status == BookingStatus.noSupplier ? 'Try another date' : 'Book again'),
              ),
            ],
            if (b.status.canCancel && !b.isPaid) ...[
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
              "They'll send a quotation. You pay for it here in the app, and work starts only after that.",
          NakColors.primaryTint,
          NakColors.primaryDark,
        ),
      BookingStatus.inProgress => (
          Icons.handyman_outlined,
          'Job in progress',
          '${booking.supplier?.businessName ?? 'Your supplier'} has started work. '
              "You'll see here when they mark it as done.",
          const Color(0xFFEAF0F6),
          const Color(0xFF1F3A52),
        ),
      BookingStatus.completed => (
          Icons.task_alt,
          'Job done',
          'Thank you for paying in the app. Please rate the supplier below.',
          NakColors.primaryTint,
          NakColors.primaryDark,
        ),
      BookingStatus.noSupplier => (
          Icons.event_busy_outlined,
          'No supplier available',
          'Sorry, no verified supplier could take this booking. Try another date: your address and note are filled in for you.',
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

extension on BookingStatus {
  /// From acceptance on, the booking shows its quotation.
  bool get hasQuotationStep =>
      this == BookingStatus.accepted || this == BookingStatus.inProgress || this == BookingStatus.completed;
}

class _QuotationCard extends StatelessWidget {
  const _QuotationCard({required this.booking, required this.busy, required this.onPay, required this.onDecline});

  final Booking booking;
  final bool busy;
  final void Function(Quotation) onPay;
  final void Function(Quotation) onDecline;

  @override
  Widget build(BuildContext context) {
    final pending = booking.pendingQuotation;
    final approved = booking.approvedQuotation;
    final shown = pending ?? approved;
    final lastDeclined = booking.quotations.where((q) => q.status == QuotationStatus.declined).firstOrNull;
    final supplier = booking.supplier?.businessName ?? 'Your supplier';

    return Card(
      child: Padding(
        padding: const EdgeInsets.all(16),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            Row(
              children: [
                const Expanded(
                  child: Text('Quotation', style: TextStyle(fontSize: 16, fontWeight: FontWeight.w800)),
                ),
                if (approved != null)
                  const Text('Paid', style: TextStyle(color: NakColors.primaryDark, fontWeight: FontWeight.w700)),
                if (pending != null)
                  Text(booking.isPaying ? 'Payment in progress' : 'Needs your answer',
                      style: const TextStyle(color: NakColors.amberText, fontWeight: FontWeight.w700)),
              ],
            ),
            const SizedBox(height: 12),
            if (shown == null)
              Text(
                lastDeclined != null
                    ? 'You declined a quotation of ${formatRinggit(lastDeclined.totalSen)}. '
                        '$supplier can send you a new one.'
                    : '$supplier will send a quotation here, often after checking the job on the visit. '
                        'You pay for it in the app; nothing is charged before that.',
                style: const TextStyle(color: NakColors.body, height: 1.45),
              )
            else
              QuotationTable(shown),
            if (pending != null && booking.isPaying) ...[
              const SizedBox(height: 16),
              const Text(
                'Finish paying on the bank or eWallet page. This screen updates by itself when the payment goes through.',
                style: TextStyle(color: NakColors.body, height: 1.45),
              ),
              if (booking.payment?.checkoutUrl != null) ...[
                const SizedBox(height: 10),
                OutlinedButton.icon(
                  onPressed: () => openExternalUrl(Uri.parse(booking.payment!.checkoutUrl!)),
                  icon: const Icon(Icons.open_in_new),
                  label: const Text('Open payment page again'),
                ),
              ],
              TextButton(onPressed: busy ? null : () => onPay(pending), child: const Text('Start again with another method')),
            ] else if (pending != null) ...[
              if (booking.payment?.status == PaymentStatus.failed) ...[
                const SizedBox(height: 12),
                ErrorNotice('Payment not completed. ${booking.payment!.failureReason ?? ''} You can try again.'.trim()),
              ],
              const SizedBox(height: 16),
              Row(
                children: [
                  Expanded(
                    child: OutlinedButton(
                      onPressed: busy ? null : () => onDecline(pending),
                      child: const Text('Decline'),
                    ),
                  ),
                  const SizedBox(width: 12),
                  Expanded(
                    flex: 2,
                    child: FilledButton(
                      onPressed: busy ? null : () => onPay(pending),
                      child: Text('Pay ${formatRinggit(pending.totalSen)}'),
                    ),
                  ),
                ],
              ),
            ],
          ],
        ),
      ),
    );
  }
}

class _PaymentCard extends StatelessWidget {
  const _PaymentCard({required this.booking});

  final Booking booking;

  @override
  Widget build(BuildContext context) {
    final p = booking.payment;
    if (p == null || p.status == PaymentStatus.pending || p.status == PaymentStatus.failed) {
      return const SizedBox.shrink();
    }
    final how = p.method == null ? '' : ' by ${p.method!.label}';
    final when = p.paidAt == null ? '' : ' on ${formatDay(toYmd(p.paidAt!))}';
    final (String title, String body) = switch (p.status) {
      PaymentStatus.refundDue => (
          'Refund on its way',
          'NAKservis! will refund ${formatRinggit(p.amountSen)} to you.',
        ),
      PaymentStatus.refunded => ('Refunded', '${formatRinggit(p.amountSen)} was refunded to you.'),
      _ => (
          'Paid ${formatRinggit(p.amountSen)}',
          booking.status == BookingStatus.completed
              ? 'Paid$how$when. NAKservis! pays the supplier for you; no cash is needed.'
              : 'Paid$how$when. NAKservis! holds it and pays the supplier only after the job is done.',
        ),
    };
    return Container(
      padding: const EdgeInsets.all(16),
      decoration: BoxDecoration(
        color: NakColors.surface,
        border: Border.all(color: NakColors.border),
        borderRadius: BorderRadius.circular(16),
      ),
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          const Icon(Icons.verified_user_outlined, color: NakColors.primary),
          const SizedBox(width: 12),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(title, style: const TextStyle(fontSize: 16, fontWeight: FontWeight.w800)),
                const SizedBox(height: 4),
                Text(body, style: const TextStyle(color: NakColors.body, fontSize: 13, height: 1.45)),
              ],
            ),
          ),
        ],
      ),
    );
  }
}

class _ReviewForm extends StatefulWidget {
  const _ReviewForm({required this.busy, required this.onSubmit});

  final bool busy;
  final Future<void> Function(int rating, String comment) onSubmit;

  @override
  State<_ReviewForm> createState() => _ReviewFormState();
}

class _ReviewFormState extends State<_ReviewForm> {
  int _rating = 0;
  final _comment = TextEditingController();

  @override
  void dispose() {
    _comment.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return Card(
      child: Padding(
        padding: const EdgeInsets.all(16),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            const Text('Rate the supplier', style: TextStyle(fontSize: 16, fontWeight: FontWeight.w800)),
            const SizedBox(height: 8),
            Row(
              mainAxisAlignment: MainAxisAlignment.center,
              children: [
                for (var i = 1; i <= 5; i++)
                  IconButton(
                    iconSize: 36,
                    tooltip: '$i star${i == 1 ? '' : 's'}',
                    onPressed: () => setState(() => _rating = i),
                    icon: Icon(i <= _rating ? Icons.star_rounded : Icons.star_outline_rounded,
                        color: i <= _rating ? const Color(0xFFE8A317) : NakColors.muted),
                  ),
              ],
            ),
            TextField(
              controller: _comment,
              maxLength: 1000,
              maxLines: 3,
              minLines: 1,
              decoration: const InputDecoration(labelText: 'Comment (optional)'),
            ),
            const SizedBox(height: 8),
            PrimaryButton(
              label: _rating == 0 ? 'Choose a rating' : 'Submit rating',
              loading: widget.busy,
              onPressed: _rating == 0 ? null : () => widget.onSubmit(_rating, _comment.text),
            ),
          ],
        ),
      ),
    );
  }
}

class _ReviewDone extends StatelessWidget {
  const _ReviewDone(this.review);

  final BookingReview review;

  @override
  Widget build(BuildContext context) {
    return Card(
      child: Padding(
        padding: const EdgeInsets.all(16),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            const Text('Your rating', style: TextStyle(color: NakColors.muted, fontSize: 13)),
            const SizedBox(height: 4),
            Semantics(
              label: '${review.rating} out of 5 stars',
              child: ExcludeSemantics(
                child: Row(
                  children: [
                    for (var i = 1; i <= 5; i++)
                      Icon(i <= review.rating ? Icons.star_rounded : Icons.star_outline_rounded,
                          color: const Color(0xFFE8A317)),
                  ],
                ),
              ),
            ),
            if (review.comment != null) ...[const SizedBox(height: 6), Text(review.comment!)],
          ],
        ),
      ),
    );
  }
}
