import 'dart:convert';

import 'package:flutter_test/flutter_test.dart';
import 'package:http/http.dart' as http;
import 'package:http/testing.dart';
import 'package:material_ui/material_ui.dart';
import 'package:nakservis_core/nakservis_core.dart';
import 'package:nakservis_customer/app.dart';

/// A small in-memory stand-in for the API, following docs/api/v1.md.
class FakeApi {
  final requests = <String>[];
  bool profileComplete = false;
  String? fullName;

  Map<String, dynamic> get profile => {
        'full_name': fullName,
        'email': null,
        'preferred_language': 'ms',
        'is_complete': profileComplete,
      };

  Map<String, dynamic> get user => {
        'id': 'u1',
        'name': fullName,
        'phone': '+60123456789',
        'email': null,
        'role': 'customer',
        'status': 'active',
        'customer_profile': profile,
      };

  static final aircond = {
    'id': 'c1',
    'name': 'Aircond',
    'slug': 'aircond',
    'description': 'Servicing, cleaning and repair of air conditioners.',
    'icon': 'aircond',
    'sort_order': 1,
    'services_count': 2,
  };

  static Map<String, dynamic> service(String id, String name) =>
      {'id': id, 'category_id': 'c1', 'name': name, 'slug': id, 'description': null, 'sort_order': 1};

  late final client = MockClient((r) async {
    requests.add('${r.method} ${r.url.path}');
    final body = r.body.isEmpty ? <String, dynamic>{} : jsonDecode(r.body) as Map<String, dynamic>;
    http.Response ok(Object b, [int s = 200]) => http.Response(jsonEncode(b), s);

    switch ('${r.method} ${r.url.path}') {
      case 'POST /api/v1/auth/otp/request':
        return ok({'message': 'Verification code sent.', 'expires_in': 300, 'resend_in': 60}, 202);
      case 'POST /api/v1/auth/otp/verify':
        if (body['code'] != '123456') {
          return ok({
            'message': 'The code is invalid or has expired.',
            'errors': {'code': ['The code is invalid or has expired.']},
          }, 422);
        }
        return ok({'token': '1|tok', 'token_type': 'Bearer', 'is_new': true, 'user': user}, 201);
      case 'PUT /api/v1/customer/profile':
        fullName = body['full_name'] as String?;
        profileComplete = true;
        return ok({'data': profile});
      case 'GET /api/v1/categories':
        return ok({'data': [aircond]});
      case 'GET /api/v1/categories/aircond':
        return ok({
          'data': {...aircond, 'services': [service('s1', 'General servicing'), service('s2', 'Chemical wash')]},
        });
      case 'GET /api/v1/services':
        final q = r.url.queryParameters['q'] ?? '';
        final all = [
          {...service('s1', 'General servicing'), 'category': aircond},
          {...service('s2', 'Chemical wash'), 'category': aircond},
        ];
        return ok({'data': all.where((s) => (s['name'] as String).toLowerCase().contains(q.toLowerCase())).toList()});
      case 'GET /api/v1/me':
        return ok({'data': user});
      case 'POST /api/v1/auth/logout':
        return http.Response('', 204);
    }
    return ok({'message': 'Not found'}, 404);
  });
}

/// Scrolls [finder] into view, then taps it.
Future<void> tapVisible(WidgetTester tester, Finder finder) async {
  await tester.ensureVisible(finder);
  await tester.pumpAndSettle();
  await tester.tap(finder);
  await tester.pumpAndSettle();
}

/// A typical phone screen (390 × 844 logical pixels).
void usePhoneScreen(WidgetTester tester) {
  tester.view.physicalSize = const Size(1170, 2532);
  tester.view.devicePixelRatio = 3;
  addTearDown(tester.view.reset);
}

Future<Session> pumpApp(WidgetTester tester, FakeApi fake, {String? savedToken}) async {
  usePhoneScreen(tester);
  final api = ApiClient(baseUrl: 'http://api.test/api/v1', httpClient: fake.client);
  final session = Session(api: api, tokens: MemoryTokenStore(savedToken), role: 'customer', deviceName: 'test');
  await tester.pumpWidget(CustomerApp(services: AppServices.live(api, session), googleFonts: false));
  await session.restore();
  await tester.pumpAndSettle();
  return session;
}

void main() {
  testWidgets('new customer signs up, completes profile and browses services', (tester) async {
    final fake = FakeApi();
    await pumpApp(tester, fake);

    // Welcome
    expect(find.text('Home services from verified suppliers.'), findsOneWidget);
    await tester.tap(find.text('Get started'));
    await tester.pumpAndSettle();

    // Phone: invalid, then valid
    await tester.enterText(find.byType(TextField), '03-1234 5678');
    await tester.tap(find.text('Send code'));
    await tester.pumpAndSettle();
    expect(find.textContaining('Enter a valid Malaysian mobile number'), findsOneWidget);

    await tester.enterText(find.byType(TextField), '012-345 6789');
    await tester.tap(find.text('Send code'));
    await tester.pumpAndSettle();

    // OTP: wrong code, then right code (auto-submits at 6 digits)
    expect(find.textContaining('+60 12-345 6789', findRichText: true), findsOneWidget, reason: 'shows the number the code went to');
    expect(find.text('Resend code in 60s'), findsOneWidget);
    await tester.enterText(find.byType(TextField), '000000');
    await tester.pumpAndSettle();
    expect(find.text('The code is invalid or has expired.'), findsOneWidget);

    await tester.enterText(find.byType(TextField), '123456');
    await tester.pumpAndSettle();

    // Profile setup (new account)
    expect(find.text('Welcome to NAKservis!'), findsOneWidget);
    await tapVisible(tester, find.text('Continue'));
    expect(find.text('Enter your full name.'), findsOneWidget);

    await tester.enterText(find.widgetWithText(TextFormField, 'Full name'), 'Aiman Ismail');
    await tapVisible(tester, find.text('English'));
    await tapVisible(tester, find.text('Continue'));

    // Home
    expect(find.text('Hi Aiman, what needs fixing today?'), findsOneWidget);
    expect(find.text('Aircond'), findsOneWidget);
    expect(fake.requests, contains('PUT /api/v1/customer/profile'));

    // Category → services → details
    await tester.tap(find.text('Aircond'));
    await tester.pumpAndSettle();
    expect(find.text('Chemical wash'), findsOneWidget);
    await tester.tap(find.text('Chemical wash'));
    await tester.pumpAndSettle();
    expect(find.text('Book this service — coming soon'), findsOneWidget);
  });

  testWidgets('returning customer lands on home and can search', (tester) async {
    final fake = FakeApi()
      ..profileComplete = true
      ..fullName = 'Aiman Ismail';
    await pumpApp(tester, fake, savedToken: 'saved');

    expect(find.text('Hi Aiman, what needs fixing today?'), findsOneWidget);

    await tester.enterText(find.byType(TextField), 'chemical');
    await tester.testTextInput.receiveAction(TextInputAction.search);
    await tester.pumpAndSettle();

    expect(find.text('Chemical wash'), findsOneWidget);
    expect(find.text('General servicing'), findsNothing);
  });

  testWidgets('signed-out customer sees the welcome screen when the API is unreachable at launch', (tester) async {
    final api = ApiClient(
      baseUrl: 'http://api.test/api/v1',
      httpClient: MockClient((_) async => throw http.ClientException('offline')),
    );
    final session = Session(api: api, tokens: MemoryTokenStore('saved'), role: 'customer', deviceName: 't');
    usePhoneScreen(tester);
    await tester.pumpWidget(CustomerApp(services: AppServices.live(api, session), googleFonts: false));
    await session.restore();
    await tester.pumpAndSettle();

    expect(find.textContaining("Can't reach NAKservis"), findsOneWidget);
    expect(find.text('Try again'), findsOneWidget);
  });
}
