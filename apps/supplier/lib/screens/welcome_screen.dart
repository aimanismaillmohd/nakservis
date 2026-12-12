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
                  const SizedBox(height: 32),
                  const Align(alignment: Alignment.centerRight, child: LanguageSwitch()),
                  const Align(alignment: Alignment.centerLeft, child: NakLogo(size: 34)),
                  Text(
                    'PARTNER',
                    style: text.labelLarge?.copyWith(
                      color: NakColors.muted,
                      letterSpacing: 2,
                      fontWeight: FontWeight.w700,
                    ),
                  ),
                  const SizedBox(height: 16),
                  Text(
                    tr('Get jobs from customers near you.'),
                    style: text.headlineMedium?.copyWith(fontWeight: FontWeight.w800, height: 1.2),
                  ),
                  const SizedBox(height: 12),
                  Text(
                    tr('For aircond, plumbing, electrical, cleaning, renovation and pest control businesses.'),
                    style: text.bodyLarge?.copyWith(color: NakColors.muted, height: 1.45),
                  ),
                  const SizedBox(height: 32),
                  _Step(n: 1, title: tr('Sign up with your phone'), body: tr('A 6-digit SMS code, no password.')),
                  _Step(
                    n: 2,
                    title: tr('Set up your business'),
                    body: tr('Your details, the services you offer and your working hours.'),
                  ),
                  _Step(
                    n: 3,
                    title: tr('Get verified'),
                    body: tr('Our team checks your profile before you can take jobs.'),
                  ),
                  const SizedBox(height: 24),
                  if (reason != null) ...[ErrorNotice(reason), const SizedBox(height: 16)],
                  PrimaryButton(
                    label: tr('Get started'),
                    onPressed: () => Navigator.of(context).push(
                      MaterialPageRoute<void>(
                        builder: (_) => PhoneLoginScreen(
                          title: tr('Partner sign in'),
                          intro: tr(
                            "We'll send a 6-digit code by SMS. New partner? Your account is created when you verify. Use a different number from your customer account.",
                          ),
                        ),
                      ),
                    ),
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

class _Step extends StatelessWidget {
  const _Step({required this.n, required this.title, required this.body});

  final int n;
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
            width: 32,
            height: 32,
            alignment: Alignment.center,
            decoration: const BoxDecoration(color: NakColors.amberTint, shape: BoxShape.circle),
            child: Text(
              '$n',
              style: const TextStyle(color: NakColors.amberText, fontWeight: FontWeight.w800),
            ),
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
