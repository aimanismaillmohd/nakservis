import 'package:material_ui/material_ui.dart';
import 'package:url_launcher/url_launcher.dart';

import '../api/models.dart';
import '../phone.dart';

import '../auth/session.dart';
import '../format.dart';
import 'theme.dart';
import '../i18n.dart';

/// Makes the [Session] available to every screen below it.
class SessionScope extends InheritedNotifier<Session> {
  const SessionScope({super.key, required Session session, required super.child}) : super(notifier: session);

  static Session of(BuildContext context) {
    final scope = context.dependOnInheritedWidgetOfExactType<SessionScope>();
    assert(scope != null, 'No SessionScope above this widget');
    return scope!.notifier!;
  }

  /// Without listening for changes; for callbacks.
  static Session read(BuildContext context) =>
      context.getInheritedWidgetOfExactType<SessionScope>()!.notifier!;
}

/// The "NAKservis!" wordmark.
class NakLogo extends StatelessWidget {
  const NakLogo({super.key, this.size = 26});

  final double size;

  @override
  Widget build(BuildContext context) {
    final style = Theme.of(context).textTheme.headlineSmall?.copyWith(
          fontSize: size,
          fontWeight: FontWeight.w800,
          letterSpacing: -0.5,
          color: NakColors.navy,
        );
    return Semantics(
      label: 'NAKservis!',
      excludeSemantics: true,
      child: Text.rich(
        TextSpan(text: 'NAK', children: [
          TextSpan(text: 'servis!', style: style?.copyWith(color: NakColors.primary)),
        ]),
        style: style,
      ),
    );
  }
}

/// A filled button that shows a spinner and ignores taps while [loading].
class PrimaryButton extends StatelessWidget {
  const PrimaryButton({super.key, required this.label, required this.onPressed, this.loading = false});

  final String label;
  final VoidCallback? onPressed;
  final bool loading;

  @override
  Widget build(BuildContext context) {
    return FilledButton(
      onPressed: loading ? null : onPressed,
      child: loading
          ? const SizedBox.square(
              dimension: 22,
              child: CircularProgressIndicator(strokeWidth: 2.5, color: Colors.white),
            )
          : Text(label),
    );
  }
}

/// A red notice box for errors that are not tied to one field.
class ErrorNotice extends StatelessWidget {
  const ErrorNotice(this.message, {super.key});

  final String message;

  @override
  Widget build(BuildContext context) {
    return Semantics(
      liveRegion: true,
      child: Container(
        width: double.infinity,
        padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 12),
        decoration: BoxDecoration(color: NakColors.errorTint, borderRadius: BorderRadius.circular(12)),
        child: Text(message, style: const TextStyle(color: Color(0xFF912018), fontSize: 13, height: 1.45)),
      ),
    );
  }
}

/// Full-screen error with a retry button, for screens whose data failed to load.
class LoadError extends StatelessWidget {
  const LoadError({super.key, required this.message, required this.onRetry});

  final String message;
  final VoidCallback onRetry;

  @override
  Widget build(BuildContext context) {
    return Center(
      child: Padding(
        padding: const EdgeInsets.all(24),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            const Icon(Icons.cloud_off_outlined, size: 40, color: NakColors.muted),
            const SizedBox(height: 12),
            Text(message, textAlign: TextAlign.center, style: const TextStyle(color: NakColors.body)),
            const SizedBox(height: 16),
            OutlinedButton(
              style: OutlinedButton.styleFrom(minimumSize: const Size(160, 48)),
              onPressed: onRetry,
              child: Text(tr('Try again')),
            ),
          ],
        ),
      ),
    );
  }
}

/// A phone number that opens the dialer when tapped.
class PhoneLink extends StatelessWidget {
  const PhoneLink(this.e164, {super.key});

  final String e164;

  @override
  Widget build(BuildContext context) {
    return TextButton.icon(
      style: TextButton.styleFrom(padding: EdgeInsets.zero, minimumSize: const Size(0, 44), alignment: Alignment.centerLeft),
      icon: const Icon(Icons.call_outlined, size: 18),
      label: Text(formatMalaysianMobile(e164)),
      onPressed: () => launchUrl(Uri(scheme: 'tel', path: e164)),
    );
  }
}

/// Opens a web page outside the app (e.g. the payment provider's checkout). Tests replace it.
Future<bool> Function(Uri url) openExternalUrl = (url) => launchUrl(url, mode: LaunchMode.externalApplication);

/// Small grey pill for a district that does not take bookings yet.
class ComingSoonLabel extends StatelessWidget {
  const ComingSoonLabel({super.key});

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 3),
      decoration: BoxDecoration(
          color: NakColors.background, borderRadius: BorderRadius.circular(8)),
      child: Text(
        tr('Coming soon'),
        style: TextStyle(
            color: NakColors.muted, fontSize: 12, fontWeight: FontWeight.w700),
      ),
    );
  }
}

/// A coloured pill for a booking's status.
class BookingStatusChip extends StatelessWidget {
  const BookingStatusChip(this.status, {super.key});

  final BookingStatus status;

  @override
  Widget build(BuildContext context) {
    final (label, bg, fg) = switch (status) {
      BookingStatus.matching => (tr('Finding a supplier'), NakColors.amberTint, NakColors.amberText),
      BookingStatus.accepted => (tr('Confirmed'), NakColors.primaryTint, NakColors.primaryDark),
      BookingStatus.inProgress => (tr('Job in progress'), const Color(0xFFEAF0F6), const Color(0xFF1F3A52)),
      BookingStatus.completed => (tr('Completed'), NakColors.primaryTint, NakColors.primaryDark),
      BookingStatus.noSupplier => (tr('No supplier found'), NakColors.errorTint, const Color(0xFF912018)),
      BookingStatus.cancelled => (tr('Cancelled'), NakColors.background, NakColors.muted),
    };
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 4),
      decoration: BoxDecoration(color: bg, borderRadius: BorderRadius.circular(8)),
      child: Text(label, style: TextStyle(color: fg, fontSize: 12, fontWeight: FontWeight.w700)),
    );
  }
}

/// The lines and total of a quotation, as both apps show it.
class QuotationTable extends StatelessWidget {
  const QuotationTable(this.quotation, {super.key});

  final Quotation quotation;

  @override
  Widget build(BuildContext context) {
    const muted = TextStyle(color: NakColors.muted, fontSize: 13);
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        for (final item in quotation.items)
          Padding(
            padding: const EdgeInsets.only(bottom: 8),
            child: Row(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(item.description, style: const TextStyle(fontSize: 14)),
                      if (item.quantity > 1)
                        Text('${item.quantity} × ${formatRinggit(item.unitPriceSen)}', style: muted),
                    ],
                  ),
                ),
                const SizedBox(width: 12),
                Text(formatRinggit(item.amountSen), style: const TextStyle(fontSize: 14)),
              ],
            ),
          ),
        const Divider(height: 16),
        Row(
          children: [
            Expanded(child: Text(tr('Total'), style: TextStyle(fontWeight: FontWeight.w800))),
            Text(formatRinggit(quotation.totalSen), style: const TextStyle(fontWeight: FontWeight.w800, fontSize: 16)),
          ],
        ),
        if (quotation.note != null) ...[
          const SizedBox(height: 8),
          Text(tr('Note: {0}', [quotation.note]), style: muted),
        ],
      ],
    );
  }
}
