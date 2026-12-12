import 'package:material_ui/material_ui.dart';
import 'package:nakservis_core/nakservis_core.dart';

class WelcomeScreen extends StatelessWidget {
  const WelcomeScreen({super.key});

  @override
  Widget build(BuildContext context) {
    final text = Theme.of(context).textTheme;
    final reason = SessionScope.of(context).signedOutReason;

    return Scaffold(
      body: SafeArea(
        child: LayoutBuilder(
          builder: (context, constraints) => SingleChildScrollView(
            padding: const EdgeInsets.all(24),
            child: ConstrainedBox(
              constraints: BoxConstraints(minHeight: constraints.maxHeight - 48),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.stretch,
                children: [
                  const Align(alignment: Alignment.centerRight, child: LanguageSwitch()),
                  const Align(alignment: Alignment.centerLeft, child: NakLogo(size: 34)),
                  const SizedBox(height: 16),
                  Text(
                    tr('Home services from verified suppliers.'),
                    style: text.headlineMedium?.copyWith(fontWeight: FontWeight.w800, height: 1.2),
                  ),
                  const SizedBox(height: 12),
                  Text(
                    tr('Aircond, plumbing, electrical, cleaning and more, across Malaysia.'),
                    style: text.bodyLarge?.copyWith(color: NakColors.muted, height: 1.45),
                  ),
                  const SizedBox(height: 32),
                  _Point(
                    icon: Icons.verified_user_outlined,
                    title: tr('Verified suppliers'),
                    body: tr('Every supplier is checked by our team before they can take jobs.'),
                  ),
                  _Point(
                    icon: Icons.request_quote_outlined,
                    title: tr('Clear quotations'),
                    body: tr('You approve the price before anything is charged.'),
                  ),
                  _Point(
                    icon: Icons.lock_outline,
                    title: tr('Pay with confidence'),
                    body: tr('The supplier is paid only after you confirm the job is done.'),
                  ),
                  const SizedBox(height: 24),
                  if (reason != null) ...[ErrorNotice(reason), const SizedBox(height: 16)],
                  PrimaryButton(
                    label: tr('Get started'),
                    onPressed: () => Navigator.of(context).push(MaterialPageRoute<void>(
                      builder: (_) => PhoneLoginScreen(
                        title: tr('Sign in or sign up'),
                        intro: tr("We'll send a 6-digit code by SMS. New here? Your account is created when you verify."),
                      ),
                    )),
                  ),
                ],
              ),
            ),
          ),
        ),
      ),
    );
  }
}

class _Point extends StatelessWidget {
  const _Point({required this.icon, required this.title, required this.body});

  final IconData icon;
  final String title;
  final String body;

  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: const EdgeInsets.only(bottom: 18),
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Container(
            width: 44,
            height: 44,
            decoration: BoxDecoration(color: NakColors.primaryTint, borderRadius: BorderRadius.circular(12)),
            child: Icon(icon, color: NakColors.primary),
          ),
          const SizedBox(width: 14),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(title, style: const TextStyle(fontWeight: FontWeight.w700, fontSize: 15)),
                const SizedBox(height: 2),
                Text(body, style: const TextStyle(color: NakColors.body, fontSize: 13, height: 1.45)),
              ],
            ),
          ),
        ],
      ),
    );
  }
}
