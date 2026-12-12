import 'dart:convert';

import 'package:flutter_test/flutter_test.dart';
import 'package:http/http.dart' as http;
import 'package:http/testing.dart';
import 'package:material_ui/material_ui.dart';
import 'package:nakservis_core/nakservis_core.dart';

Future<void> pumpHelp(WidgetTester tester, Map<String, dynamic> support) async {
  final catalogue = CatalogueApi(ApiClient(
    baseUrl: 'http://api.test/api/v1/',
    httpClient: MockClient((r) async => http.Response(jsonEncode({'data': support}), 200,
        headers: {'content-type': 'application/json'})),
  ));
  await tester.pumpWidget(MaterialApp(
    theme: nakTheme(googleFonts: false),
    home: HelpScreen(
      catalogue: catalogue,
      faqs: const [(question: 'How do I pay?', answer: "In the app only, by FPX or Touch 'n Go.")],
    ),
  ));
  await tester.pumpAndSettle();
}

void main() {
  setUpAll(() => debugForceLanguage = 'en');

  testWidgets('shows answers and the configured contact buttons', (tester) async {
    final opened = <Uri>[];
    openExternalUrl = (url) async {
      opened.add(url);
      return true;
    };
    await pumpHelp(tester, {
      'phone': '+60123456789',
      'whatsapp_url': 'https://wa.me/60123456789',
      'email': 'help@example.test',
      'hours': 'Mon–Sat, 9 am – 6 pm',
    });

    await tester.tap(find.text('How do I pay?'));
    await tester.pumpAndSettle();
    expect(find.text("In the app only, by FPX or Touch 'n Go."), findsOneWidget);
    expect(find.text('Open Mon–Sat, 9 am – 6 pm'), findsOneWidget);

    await tester.tap(find.text('WhatsApp us'));
    await tester.tap(find.text('Call +60 12-345 6789'));
    await tester.tap(find.text('Email help@example.test'));
    expect(opened.map((u) => u.toString()), [
      'https://wa.me/60123456789',
      'tel:+60123456789',
      'mailto:help@example.test',
    ]);
  });

  testWidgets('says support details are coming when none are set', (tester) async {
    await pumpHelp(tester, {'phone': null, 'whatsapp_url': null, 'email': null, 'hours': null});
    expect(find.textContaining('Support contact details are coming soon'), findsOneWidget);
    expect(find.text('WhatsApp us'), findsNothing);
  });
}
