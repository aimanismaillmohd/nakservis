import 'package:material_ui/material_ui.dart';

import '../i18n.dart';

/// Rebuilds the whole app when the language changes (ADR 0010). Wrap the MaterialApp with it.
class LanguageBuilder extends StatelessWidget {
  const LanguageBuilder({super.key, required this.builder});

  final Widget Function(BuildContext context, String language) builder;

  @override
  Widget build(BuildContext context) => ValueListenableBuilder<String>(
        valueListenable: appLanguage,
        builder: (context, language, _) => KeyedSubtree(key: ValueKey(language), child: builder(context, language)),
      );
}

/// "English" / "Bahasa Melayu" switch for screens shown before sign-in. Each name is shown in its own language.
class LanguageSwitch extends StatelessWidget {
  const LanguageSwitch({super.key, this.onChanged});

  /// Called with `ms` or `en` after switching, e.g. to save the choice.
  final ValueChanged<String>? onChanged;

  @override
  Widget build(BuildContext context) {
    final toEnglish = currentLanguage == 'ms';
    return TextButton.icon(
      onPressed: () {
        final next = toEnglish ? 'en' : 'ms';
        setAppLanguage(next);
        onChanged?.call(next);
      },
      icon: const Icon(Icons.translate, size: 18),
      label: Text(toEnglish ? 'English' : 'Bahasa Melayu'),
    );
  }
}
