/// App text in Bahasa Melayu or English (ADR 0010).
///
/// Text is written in English in the code and passed through [tr]. When the language is `ms`, [tr] looks the
/// English text up in the Malay dictionaries registered with [registerTranslations]; anything not found stays in
/// English, so a missing translation never breaks a screen. Placeholders `{0}`, `{1}` … are filled from `args`.
library;

import 'package:material_ui/material_ui.dart';

import 'i18n_ms_core.dart';

/// `ms` (Bahasa Melayu, the default) or `en`.
final ValueNotifier<String> appLanguage = ValueNotifier('ms');

/// Tests set this to `en` so they can find English text whatever the profile says.
String? debugForceLanguage;

String get currentLanguage => debugForceLanguage ?? appLanguage.value;

final Map<String, String> _ms = {...msCore};

/// Adds Malay text, keyed by the English text exactly as written in the code.
void registerTranslations(Map<String, String> ms) => _ms.addAll(ms);

/// Switches the language; anything else than `en` means Bahasa Melayu.
void setAppLanguage(String? language) => appLanguage.value = language == 'en' ? 'en' : 'ms';

/// [en] in the current language, with `{0}`, `{1}` … replaced by [args].
String tr(String en, [List<Object?> args = const []]) {
  var text = currentLanguage == 'ms' ? (_ms[en] ?? en) : en;
  for (var i = 0; i < args.length; i++) {
    text = text.replaceAll('{$i}', '${args[i] ?? ''}');
  }
  return text;
}

/// Every key registered so far (for the dictionary completeness test).
Set<String> get registeredTranslationKeys => _ms.keys.toSet();
