import 'package:flutter_test/flutter_test.dart';
import 'package:nakservis_core/nakservis_core.dart';

void main() {
  setUp(() {
    debugForceLanguage = null;
    setAppLanguage('ms');
  });

  test('Bahasa Melayu is the default; English on request', () {
    expect(tr('Sign in'), 'Log masuk');
    setAppLanguage('en');
    expect(tr('Sign in'), 'Sign in');
    setAppLanguage('anything else');
    expect(appLanguage.value, 'ms');
  });

  test('placeholders are filled, and missing text stays in English', () {
    expect(tr('Notifications, {0} unread', [3]), 'Pemberitahuan, 3 belum dibaca');
    expect(tr('Not translated yet {0}', ['x']), 'Not translated yet x');
  });

  test('dates and times', () {
    expect(formatDay('2026-12-12'), 'Sab, 12 Dis 2026');
    final now = DateTime(2026, 12, 12, 10);
    expect(formatAgo(now.subtract(const Duration(minutes: 5)), now: now), '5 min lalu');
    expect(formatRemaining(now.add(const Duration(minutes: 85)), now: now), '1 jam 25 min');
    setAppLanguage('en');
    expect(formatDay('2026-12-12'), 'Sat, 12 Dec 2026');
  });

  test('apps add their own text', () {
    registerTranslations({'Book again': 'Tempah semula'});
    expect(tr('Book again'), 'Tempah semula');
    expect(registeredTranslationKeys, contains('Sign in'));
  });
}
