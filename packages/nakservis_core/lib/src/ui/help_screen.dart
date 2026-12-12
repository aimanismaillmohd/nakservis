import 'package:material_ui/material_ui.dart';

import '../api/api_client.dart';
import '../api/catalogue_api.dart';
import '../phone.dart';
import 'theme.dart';
import 'widgets.dart';

/// One question and answer on the Help screen.
typedef Faq = ({String question, String answer});

/// Common questions, then how to reach NAKservis! support.
class HelpScreen extends StatefulWidget {
  const HelpScreen({super.key, required this.catalogue, required this.faqs});

  final CatalogueApi catalogue;
  final List<Faq> faqs;

  @override
  State<HelpScreen> createState() => _HelpScreenState();
}

class _HelpScreenState extends State<HelpScreen> {
  late Future<SupportInfo> _support = widget.catalogue.support();

  @override
  Widget build(BuildContext context) {
    final text = Theme.of(context).textTheme;
    return Scaffold(
      appBar: AppBar(title: const Text('Help & support')),
      body: ListView(
        padding: const EdgeInsets.all(16),
        children: [
          Text('Common questions', style: text.titleMedium?.copyWith(fontWeight: FontWeight.w700)),
          const SizedBox(height: 8),
          Card(
            child: Column(
              children: [
                for (final f in widget.faqs)
                  ExpansionTile(
                    title: Text(f.question, style: const TextStyle(fontWeight: FontWeight.w600)),
                    childrenPadding: const EdgeInsets.fromLTRB(16, 0, 16, 16),
                    expandedCrossAxisAlignment: CrossAxisAlignment.start,
                    children: [Text(f.answer, style: const TextStyle(color: NakColors.body, height: 1.5))],
                  ),
              ],
            ),
          ),
          const SizedBox(height: 24),
          Text('Contact NAKservis!', style: text.titleMedium?.copyWith(fontWeight: FontWeight.w700)),
          const SizedBox(height: 8),
          FutureBuilder<SupportInfo>(
            future: _support,
            builder: (context, snap) {
              if (snap.connectionState != ConnectionState.done) {
                return const Padding(
                  padding: EdgeInsets.all(16),
                  child: Center(child: CircularProgressIndicator()),
                );
              }
              if (snap.hasError) {
                final e = snap.error;
                return LoadError(
                  message: e is ApiException ? e.message : 'Could not load the support contact.',
                  onRetry: () => setState(() => _support = widget.catalogue.support()),
                );
              }
              final s = snap.data!;
              if (s.isEmpty) {
                return const Text(
                  'Support contact details are coming soon. For a booking, use the supplier\'s phone number '
                  'on the booking.',
                  style: TextStyle(color: NakColors.body, height: 1.5),
                );
              }
              return Column(
                crossAxisAlignment: CrossAxisAlignment.stretch,
                children: [
                  if (s.hours != null) ...[
                    Text('Open ${s.hours}', style: const TextStyle(color: NakColors.body)),
                    const SizedBox(height: 10),
                  ],
                  if (s.whatsappUrl != null)
                    FilledButton.icon(
                      onPressed: () => openExternalUrl(Uri.parse(s.whatsappUrl!)),
                      icon: const Icon(Icons.chat_outlined),
                      label: const Text('WhatsApp us'),
                    ),
                  if (s.phone != null) ...[
                    const SizedBox(height: 8),
                    OutlinedButton.icon(
                      onPressed: () => openExternalUrl(Uri(scheme: 'tel', path: s.phone)),
                      icon: const Icon(Icons.call_outlined),
                      label: Text('Call ${formatMalaysianMobile(s.phone!)}'),
                    ),
                  ],
                  if (s.email != null) ...[
                    const SizedBox(height: 8),
                    OutlinedButton.icon(
                      onPressed: () => openExternalUrl(Uri(scheme: 'mailto', path: s.email)),
                      icon: const Icon(Icons.mail_outline),
                      label: Text('Email ${s.email}'),
                    ),
                  ],
                  const SizedBox(height: 10),
                  const Text(
                    'Please have your booking reference (e.g. NKS-AB12CD) ready.',
                    style: TextStyle(color: NakColors.muted, fontSize: 13),
                  ),
                ],
              );
            },
          ),
        ],
      ),
    );
  }
}
