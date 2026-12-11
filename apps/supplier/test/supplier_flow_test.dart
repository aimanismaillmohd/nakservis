import 'dart:convert';

import 'package:flutter_test/flutter_test.dart';
import 'package:http/http.dart' as http;
import 'package:http/testing.dart';
import 'package:material_ui/material_ui.dart';
import 'package:nakservis_core/nakservis_core.dart';
import 'package:nakservis_supplier/app.dart';
import 'package:nakservis_supplier/screens/availability_screen.dart';

/// In-memory stand-in for the supplier API, following docs/api/v1.md.
class FakeApi {
  final requests = <String>[];
  Map<String, dynamic> profile = {
    'id': 'p1',
    'business_name': null,
    'business_type': null,
    'ssm_number': null,
    'contact_name': null,
    'service_area': null,
    'bio': null,
    'verification_status': 'draft',
    'submitted_at': null,
    'verified_at': null,
    'rejection_reason': null,
  };
  Set<String> serviceIds = {};
  List<Map<String, dynamic>> slots = [];
  Map<String, dynamic>? lastAvailabilityBody;
  String? verifiedRole;

  static const aircond = {'id': 'c1', 'name': 'Aircond', 'slug': 'aircond', 'sort_order': 1};
  static const plumbing = {'id': 'c2', 'name': 'Plumbing', 'slug': 'plumbing', 'sort_order': 2};
  static final catalogue = [
    {'id': 's1', 'category_id': 'c1', 'name': 'General servicing', 'slug': 's1', 'category': aircond},
    {'id': 's2', 'category_id': 'c1', 'name': 'Chemical wash', 'slug': 's2', 'category': aircond},
    {'id': 's3', 'category_id': 'c2', 'name': 'Leak repair', 'slug': 's3', 'category': plumbing},
  ];

  List<Map<String, dynamic>> get myServices => catalogue.where((s) => serviceIds.contains(s['id'])).toList();
  Map<String, dynamic> get fullProfile => {...profile, 'services': myServices, 'availability': slots};
  Map<String, dynamic> get user => {
        'id': 'u1',
        'name': profile['contact_name'],
        'phone': '+60198887766',
        'email': null,
        'role': 'supplier',
        'status': 'active',
        'supplier_profile': profile,
      };

  late final client = MockClient(_handle);

  Future<http.Response> _handle(http.Request r) async {
    final key = '${r.method} ${r.url.path.replaceFirst('/api/v1', '')}';
    requests.add(key);
    final body = r.body.isEmpty ? <String, dynamic>{} : jsonDecode(r.body) as Map<String, dynamic>;
    http.Response ok(Object b, [int s = 200]) => http.Response(jsonEncode(b), s);

    switch (key) {
      case 'POST /auth/otp/request':
        return ok({'message': 'Verification code sent.', 'expires_in': 300, 'resend_in': 60}, 202);
      case 'POST /auth/otp/verify':
        verifiedRole = body['role'] as String?;
        return ok({'token': '1|tok', 'token_type': 'Bearer', 'is_new': true, 'user': user}, 201);
      case 'GET /me':
        return ok({'data': user});
      case 'GET /supplier/profile':
        return ok({'data': fullProfile});
      case 'PUT /supplier/profile':
        profile = {...profile, ...body};
        return ok({'data': fullProfile});
      case 'GET /services':
        return ok({'data': catalogue});
      case 'GET /supplier/services':
        return ok({'data': myServices});
      case 'PUT /supplier/services':
        serviceIds = {...(body['service_ids'] as List).cast<String>()};
        return ok({'data': myServices});
      case 'PUT /supplier/availability':
        lastAvailabilityBody = body;
        slots = (body['slots'] as List).cast<Map<String, dynamic>>();
        return ok({'data': slots});
      case 'POST /supplier/profile/submit':
        profile = {...profile, 'verification_status': 'pending', 'submitted_at': '2026-12-11T04:00:00+00:00'};
        return ok({'data': fullProfile});
      case 'POST /auth/logout':
        return http.Response('', 204);
    }
    return ok({'message': 'Not found'}, 404);
  }
}

void usePhoneScreen(WidgetTester tester) {
  tester.view.physicalSize = const Size(1170, 2532);
  tester.view.devicePixelRatio = 3;
  addTearDown(tester.view.reset);
}

Future<void> tapVisible(WidgetTester tester, Finder finder) async {
  await tester.ensureVisible(finder);
  await tester.pumpAndSettle();
  await tester.tap(finder);
  await tester.pumpAndSettle();
}

Future<void> pumpApp(WidgetTester tester, FakeApi fake, {String? savedToken}) async {
  usePhoneScreen(tester);
  final api = ApiClient(baseUrl: 'http://api.test/api/v1', httpClient: fake.client);
  final session = Session(api: api, tokens: MemoryTokenStore(savedToken), role: 'supplier', deviceName: 'test');
  await tester.pumpWidget(SupplierApp(services: AppServices.live(api, session), googleFonts: false));
  await session.restore();
  await tester.pumpAndSettle();
}

Finder submitButton() => find.widgetWithText(FilledButton, 'Submit for verification');

void main() {
  testWidgets('new supplier sets up the business and submits for verification', (tester) async {
    final fake = FakeApi();
    await pumpApp(tester, fake);

    // Sign up
    expect(find.text('Get jobs from customers near you.'), findsOneWidget);
    await tapVisible(tester, find.text('Get started'));
    await tester.enterText(find.byType(TextField), '019-888 7766');
    await tapVisible(tester, find.text('Send code'));
    await tester.enterText(find.byType(TextField), '123456');
    await tester.pumpAndSettle();

    expect(fake.verifiedRole, 'supplier');

    // Dashboard: draft, cannot submit yet
    expect(find.text('Not yet submitted'), findsOneWidget);
    expect(tester.widget<FilledButton>(submitButton()).onPressed, isNull);

    // Business details: company needs SSM number
    await tapVisible(tester, find.text('Business details'));
    await tapVisible(tester, find.text('Company'));
    await tapVisible(tester, find.text('Save'));
    expect(find.text('Enter your business name.'), findsOneWidget);
    expect(find.text('Enter your SSM registration number.'), findsOneWidget);

    await tester.enterText(find.widgetWithText(TextFormField, 'Business name'), 'Ahmad Cool Services');
    await tester.enterText(find.widgetWithText(TextFormField, 'SSM registration number'), '202401012345');
    await tester.enterText(find.widgetWithText(TextFormField, 'Contact person'), 'Ahmad Zaki');
    await tester.enterText(find.widgetWithText(TextFormField, 'Service area'), 'Kuala Lumpur, Ampang');
    await tapVisible(tester, find.text('Save'));
    expect(fake.profile['business_type'], 'company');
    expect(fake.profile['ssm_number'], '202401012345');
    expect(find.text('Ahmad Zaki'), findsOneWidget, reason: 'header shows the contact name');

    // Services
    await tapVisible(tester, find.text('Services you offer'));
    await tapVisible(tester, find.text('Aircond'));
    await tapVisible(tester, find.text('Chemical wash'));
    await tapVisible(tester, find.text('Save 1 service'));
    expect(fake.serviceIds, {'s2'});
    expect(find.text('1 service selected'), findsOneWidget);

    // Working hours: Monday 09:00–18:00, copied to Tue–Fri
    await tapVisible(tester, find.text('Weekly working hours (optional)'));
    await tapVisible(tester, find.byTooltip('Add hours on Monday'));
    await tapVisible(tester, find.text("Copy Monday's hours to Tue–Fri"));
    await tapVisible(tester, find.text('Save hours'));
    final sent = (fake.lastAvailabilityBody!['slots'] as List).cast<Map<String, dynamic>>();
    expect(sent.map((s) => s['day_of_week']), [1, 2, 3, 4, 5]);
    expect(sent.first, {'day_of_week': 1, 'start_time': '09:00', 'end_time': '18:00'});
    expect(find.text('Mon, Tue, Wed, Thu, Fri'), findsOneWidget);

    // Submit
    await tapVisible(tester, submitButton());
    await tapVisible(tester, find.text('Submit'));
    expect(fake.requests, contains('POST /supplier/profile/submit'));
    expect(find.text('Under review'), findsOneWidget);
    expect(submitButton(), findsNothing);

    // Identity fields are now locked
    await tapVisible(tester, find.text('Business details'));
    expect(find.textContaining('locked while your profile is under review'), findsOneWidget);
    expect(tester.widget<TextField>(find.widgetWithText(TextField, 'Business name')).enabled, isFalse);
  });

  testWidgets('rejected supplier sees the reason and can submit again', (tester) async {
    final fake = FakeApi()
      ..profile.addAll({
        'business_name': 'Ahmad Cool Services',
        'business_type': 'individual',
        'contact_name': 'Ahmad Zaki',
        'service_area': 'Kuala Lumpur',
        'verification_status': 'rejected',
        'rejection_reason': 'Business name does not match your IC.',
      })
      ..serviceIds = {'s1'};
    await pumpApp(tester, fake, savedToken: 'saved');

    expect(find.text('Not approved'), findsOneWidget);
    expect(find.textContaining('Business name does not match your IC.'), findsOneWidget);
    expect(tester.widget<FilledButton>(find.widgetWithText(FilledButton, 'Submit again')).onPressed, isNotNull);
  });

  group('dayProblem', () {
    TimeRange r(int h1, int h2) => TimeRange(TimeOfDay(hour: h1, minute: 0), TimeOfDay(hour: h2, minute: 0));

    test('allows touching ranges', () => expect(dayProblem([r(9, 12), r(12, 15)]), isNull));
    test('rejects overlaps', () => expect(dayProblem([r(9, 13), r(12, 15)]), 'These hours overlap.'));
    test('rejects end before start', () => expect(dayProblem([r(15, 9)]), 'End time must be after start time.'));
  });
}
