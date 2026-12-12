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
  final requestLanguages = <String?>[];
  bool profileComplete = false;
  String? fullName;
  Map<String, dynamic>? booking;
  Map<String, dynamic>? lastBookingBody;
  Map<String, dynamic>? lastReviewBody;
  Map<String, dynamic>? lastPayBody;
  List<Map<String, dynamic>> notifications = [];

  static const muar = {'id': 'a0', 'state': 'Johor', 'name': 'Muar', 'slug': 'johor-muar', 'is_open': false};
  static const kl = {'id': 'a1', 'state': 'Kuala Lumpur', 'name': 'Kuala Lumpur', 'slug': 'kuala-lumpur', 'is_open': true};
  static const petaling = {'id': 'a2', 'state': 'Selangor', 'name': 'Petaling', 'slug': 'selangor-petaling', 'is_open': true};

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
    requestLanguages.add(r.headers['Accept-Language']);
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
      case 'GET /api/v1/areas':
        return ok({'data': [muar, kl, petaling]});
      case 'GET /api/v1/customer/bookings':
        return ok({'data': [?booking]});
      case 'POST /api/v1/customer/bookings':
        lastBookingBody = body;
        booking = {
          'id': 'b1',
          'reference': 'NKS-7K3F9Q',
          'status': 'matching',
          'service': {...service('s2', 'Chemical wash'), 'category': aircond},
          'area': petaling,
          'address': body['address'],
          'preferred_date': body['preferred_date'],
          'notes': body['notes'],
          'visit_time': null,
        };
        return ok({'data': booking}, 201);
      case 'GET /api/v1/notifications/unread-count':
        return ok({
          'data': {'unread_count': notifications.where((n) => n['read_at'] == null).length},
        });
      case 'GET /api/v1/notifications':
        return ok({
          'data': notifications,
          'meta': {'unread_count': notifications.where((n) => n['read_at'] == null).length},
        });
      case 'POST /api/v1/notifications/n1/read':
        notifications = [
          for (final n in notifications) n['id'] == 'n1' ? {...n, 'read_at': '2026-12-12T02:00:00Z'} : n,
        ];
        return ok({'data': notifications.first});
      case 'GET /api/v1/customer/bookings/b1':
        return ok({'data': booking});
      case 'POST /api/v1/customer/bookings/b1/quotations/q1/pay':
        lastPayBody = body;
        const url = 'https://pay.example.test/checkout/p1';
        booking = {
          ...booking!,
          'payment': {'id': 'p1', 'status': 'pending', 'method': body['method'], 'amount_sen': 32050, 'checkout_url': url},
        };
        return ok({
          'data': {'payment_id': 'p1', 'status': 'pending', 'amount_sen': 32050, 'method': body['method'], 'checkout_url': url},
        }, 201);
      case 'POST /api/v1/customer/bookings/b1/review':
        lastReviewBody = body;
        booking = {...booking!, 'review': body};
        return ok({'data': booking}, 201);
      case 'POST /api/v1/customer/bookings/b1/cancel':
        booking = {...booking!, 'status': 'cancelled', 'cancelled_by': 'customer'};
        return ok({'data': booking});
      case 'GET /api/v1/me':
        return ok({'data': user});
      case 'POST /api/v1/auth/logout':
        return http.Response('', 204);
    }
    return ok({'message': 'Not found'}, 404);
  });
}

/// Scrolls the current list back to the top, then pulls down to refresh.
Future<void> pullToRefresh(WidgetTester tester) async {
  final list = find.byType(Scrollable).first;
  await tester.fling(list, const Offset(0, 3000), 5000);
  await tester.pumpAndSettle();
  await tester.fling(list, const Offset(0, 400), 1000);
  await tester.pumpAndSettle();
}

/// Scrolls [finder] into view, then taps it.
Future<void> tapVisible(WidgetTester tester, Finder finder) async {
  if (finder.evaluate().isEmpty) {
    // Not built yet: further down a lazy list.
    await tester.scrollUntilVisible(finder, 300, scrollable: find.byType(Scrollable).first);
  }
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
  setUp(() {
    debugForceLanguage = 'en'; // most tests read English text
    setAppLanguage('ms');
  });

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
    expect(find.text('Book this service'), findsOneWidget);
  });

  testWidgets('customer books a service, sees it confirmed, then cancels', (tester) async {
    final fake = FakeApi()
      ..profileComplete = true
      ..fullName = 'Aiman Ismail';
    await pumpApp(tester, fake, savedToken: 'saved');

    await tapVisible(tester, find.text('Aircond'));
    await tapVisible(tester, find.text('Chemical wash'));
    await tapVisible(tester, find.text('Book this service'));
    expect(find.text('Aircond · Chemical wash'), findsOneWidget);

    // Nothing filled in yet
    await tapVisible(tester, find.text('Submit booking'));
    expect(find.text('Choose your area.'), findsOneWidget);
    expect(find.text('Enter the address.'), findsOneWidget);
    expect(find.text('Choose a date.'), findsOneWidget);

    // Area: a district that is not open says "coming soon" and cannot be picked
    await tapVisible(tester, find.text('Choose your area'));
    expect(find.text('Coming soon'), findsOneWidget);
    expect(
      tester.getTopLeft(find.text('Selangor')).dy < tester.getTopLeft(find.text('Johor')).dy,
      isTrue,
      reason: 'states with open districts are listed first',
    );
    await tapVisible(tester, find.text('Muar'));
    expect(find.text('Coming soon to Muar'), findsOneWidget);
    await tapVisible(tester, find.text('OK'));
    expect(find.text('Your area'), findsOneWidget, reason: 'still choosing');

    // Search, then pick an open district
    await tester.enterText(find.byType(TextField), 'pet');
    await tester.pumpAndSettle();
    expect(find.text('Muar'), findsNothing);
    await tapVisible(tester, find.text('Petaling'));
    expect(find.text('Petaling, Selangor'), findsOneWidget);

    await tester.enterText(find.widgetWithText(TextFormField, 'Service address'), 'No. 12, Jalan Melati 3');

    // Date: the picker opens on tomorrow, the earliest allowed day
    await tapVisible(tester, find.text('Choose a date'));
    await tapVisible(tester, find.text('OK'));
    final tomorrow = toYmd(DateUtils.dateOnly(DateTime.now()).add(const Duration(days: 1)));
    expect(find.text(formatDay(tomorrow)), findsOneWidget);

    await tester.enterText(find.widgetWithText(TextFormField, 'Describe the problem (optional)'), 'Drips water.');
    await tapVisible(tester, find.text('Submit booking'));

    expect(fake.lastBookingBody, {
      'service_id': 's2',
      'area_id': 'a2',
      'address': 'No. 12, Jalan Melati 3',
      'preferred_date': tomorrow,
      'notes': 'Drips water.',
    });
    expect(find.text('Finding a verified supplier'), findsOneWidget);
    expect(find.text('NKS-7K3F9Q'), findsOneWidget);

    // A supplier accepts; pull to refresh
    fake.booking = {
      ...fake.booking!,
      'status': 'accepted',
      'visit_time': '10:30',
      'supplier': {'id': 'p1', 'business_name': 'Ahmad Cool Services', 'contact_name': 'Ahmad Zaki', 'phone': '+60198887766'},
    };
    await tester.fling(find.text('Finding a verified supplier'), const Offset(0, 400), 1000);
    await tester.pumpAndSettle();
    expect(find.text('Booking confirmed'), findsOneWidget);
    expect(find.text('10:30 am'), findsOneWidget);
    expect(find.text('+60 19-888 7766'), findsOneWidget);

    // Cancel
    await tapVisible(tester, find.text('Cancel booking'));
    await tapVisible(tester, find.widgetWithText(TextButton, 'Cancel booking'));
    expect(find.text('Booking cancelled'), findsOneWidget);
    expect(find.text('Cancel booking'), findsNothing);
  });

  testWidgets('customer pays for a quotation in the app, then rates the supplier', (tester) async {
    final opened = <Uri>[];
    openExternalUrl = (url) async {
      opened.add(url);
      return true;
    };
    final fake = FakeApi()
      ..profileComplete = true
      ..fullName = 'Aiman Ismail'
      ..booking = {
        'id': 'b1',
        'reference': 'NKS-7K3F9Q',
        'status': 'accepted',
        'service': {...FakeApi.service('s2', 'Chemical wash'), 'category': FakeApi.aircond},
        'area': FakeApi.petaling,
        'address': 'No. 12, Jalan Melati 3',
        'preferred_date': '2026-12-12',
        'visit_time': '10:30',
        'supplier': {'id': 'p1', 'business_name': 'Ahmad Cool Services', 'contact_name': 'Ahmad Zaki', 'phone': '+60198887766'},
        'quotations': [
          {
            'id': 'q1',
            'status': 'pending',
            'total_sen': 32050,
            'note': 'Includes transport.',
            'items': [
              {'description': 'Chemical wash (1.0 hp)', 'quantity': 2, 'unit_price_sen': 12000, 'amount_sen': 24000},
              {'description': 'Gas top-up', 'quantity': 1, 'unit_price_sen': 8050, 'amount_sen': 8050},
            ],
          },
        ],
      };
    await pumpApp(tester, fake, savedToken: 'saved');

    // Open bookings show on Home
    await tapVisible(tester, find.textContaining('NKS-7K3F9Q'));
    expect(find.text('Needs your answer'), findsOneWidget);
    expect(find.text('2 × RM 120.00'), findsOneWidget);
    expect(find.text('RM 320.50'), findsOneWidget);
    expect(find.text('Note: Includes transport.'), findsOneWidget);

    // Pay: choose Touch 'n Go; the checkout page opens outside the app
    await tapVisible(tester, find.widgetWithText(FilledButton, 'Pay RM 320.50'));
    expect(find.text('FPX online banking'), findsOneWidget);
    expect(find.text('Cash'), findsNothing);
    await tapVisible(tester, find.text("Touch 'n Go eWallet"));
    expect(fake.lastPayBody, {'method': 'tng'});
    expect(opened.single.toString(), 'https://pay.example.test/checkout/p1');
    expect(find.text('Payment in progress'), findsOneWidget);
    expect(find.text('Open payment page again'), findsOneWidget);

    // The eWallet confirms; the screen checks again within 5 seconds
    final q = (fake.booking!['quotations'] as List).first as Map<String, dynamic>;
    fake.booking = {
      ...fake.booking!,
      'quotations': [
        {...q, 'status': 'approved'},
      ],
      'payment': {'id': 'p1', 'status': 'paid', 'method': 'tng', 'amount_sen': 32050, 'paid_at': '2026-12-10T03:00:00Z'},
    };
    await tester.pump(const Duration(seconds: 5));
    await tester.pumpAndSettle();
    expect(find.text('Paid'), findsOneWidget);
    expect(find.text('Paid RM 320.50'), findsOneWidget);
    expect(find.textContaining("by Touch 'n Go eWallet"), findsOneWidget);
    await tester.scrollUntilVisible(find.textContaining('can no longer be cancelled in the app'), 300,
        scrollable: find.byType(Scrollable).first);
    expect(find.text('Cancel booking'), findsNothing);

    // The supplier finishes; pull to refresh
    fake.booking = {...fake.booking!, 'status': 'completed', 'final_amount_sen': 32050};
    await pullToRefresh(tester);
    expect(find.text('Job done'), findsOneWidget);
    await tester.scrollUntilVisible(find.textContaining('no cash is needed'), 300,
        scrollable: find.byType(Scrollable).first);
    expect(find.text('RM 320.50'), findsWidgets);
    await tester.scrollUntilVisible(find.text('Choose a rating'), 300, scrollable: find.byType(Scrollable).first);
    expect(find.text('Cancel booking'), findsNothing);

    // Rate
    expect(find.text('Choose a rating'), findsOneWidget);
    await tapVisible(tester, find.byTooltip('4 stars'));
    await tester.enterText(find.widgetWithText(TextField, 'Comment (optional)'), 'Neat and on time.');
    await tapVisible(tester, find.text('Submit rating'));
    expect(fake.lastReviewBody, {'rating': 4, 'comment': 'Neat and on time.'});
    expect(find.text('Your rating'), findsOneWidget);
    expect(find.byWidgetPredicate((w) => w is Semantics && w.properties.label == '4 out of 5 stars'), findsOneWidget);
  });

  testWidgets('a notification opens its booking', (tester) async {
    final fake = FakeApi()
      ..profileComplete = true
      ..fullName = 'Aiman Ismail'
      ..booking = {
        'id': 'b1',
        'reference': 'NKS-7K3F9Q',
        'status': 'matching',
        'service': {...FakeApi.service('s2', 'Chemical wash'), 'category': FakeApi.aircond},
        'area': FakeApi.petaling,
        'address': 'No. 12, Jalan Melati 3',
        'preferred_date': '2026-12-14',
        'notes': null,
        'visit_time': null,
      }
      ..notifications = [
        {
          'id': 'n1',
          'kind': 'quotation',
          'title': 'Quotation received: RM 320.50',
          'body': "For NKS-7K3F9Q. Pay in the app by FPX or Touch 'n Go to confirm the job.",
          'booking_id': 'b1',
          'read_at': null,
          'created_at': DateTime.now().toUtc().toIso8601String(),
        },
      ];
    await pumpApp(tester, fake, savedToken: 'saved');

    await tester.tap(find.byTooltip('Notifications, 1 unread'));
    await tester.pumpAndSettle();
    await tester.tap(find.text('Quotation received: RM 320.50'));
    await tester.pumpAndSettle();
    expect(fake.requests, contains('POST /api/v1/notifications/n1/read'));
    expect(find.text('NKS-7K3F9Q'), findsWidgets, reason: 'the booking is open');

    await tester.pageBack();
    await tester.pumpAndSettle();
    await tester.pageBack();
    await tester.pumpAndSettle();
    expect(find.byTooltip('Notifications'), findsOneWidget, reason: 'read now');
  });

  testWidgets('no supplier: try another date with the address and note filled in', (tester) async {
    final fake = FakeApi()
      ..profileComplete = true
      ..fullName = 'Aiman Ismail'
      ..booking = {
        'id': 'b1',
        'reference': 'NKS-7K3F9Q',
        'status': 'no_supplier',
        'service': {...FakeApi.service('s2', 'Chemical wash'), 'category': FakeApi.aircond},
        'area': FakeApi.petaling,
        'address': 'No. 12, Jalan Melati 3',
        'preferred_date': '2026-12-14',
        'notes': 'Unit on the 3rd floor',
        'visit_time': null,
      }
      ..notifications = [
        {
          'id': 'n1',
          'kind': 'no_supplier',
          'title': 'No supplier available',
          'body': 'Sorry, no supplier could take NKS-7K3F9Q for Mon 14 Dec. Please try another date.',
          'booking_id': 'b1',
          'read_at': null,
          'created_at': DateTime.now().toUtc().toIso8601String(),
        },
      ];
    await pumpApp(tester, fake, savedToken: 'saved');

    await tester.tap(find.byTooltip('Notifications, 1 unread'));
    await tester.pumpAndSettle();
    await tester.tap(find.text('No supplier available'));
    await tester.pumpAndSettle();
    await tapVisible(tester, find.text('Try another date'));

    expect(find.text('Aircond · Chemical wash'), findsOneWidget);
    expect(find.widgetWithText(TextFormField, 'No. 12, Jalan Melati 3'), findsOneWidget);
    expect(find.widgetWithText(TextFormField, 'Unit on the 3rd floor'), findsOneWidget);
    expect(find.text('Petaling, Selangor'), findsOneWidget, reason: 'open district kept');
    expect(find.text('Choose a date'), findsWidgets, reason: 'the date is chosen again');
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

  group('Bahasa Melayu', () {
    setUp(() => debugForceLanguage = null);

    testWidgets('a customer who chose Bahasa Melayu sees the app in Malay', (tester) async {
      final fake = FakeApi()
        ..profileComplete = true
        ..fullName = 'Aiman Ismail';
      await pumpApp(tester, fake, savedToken: 'saved');

      expect(find.text('Hai Aiman, apa yang perlu dibaiki hari ini?'), findsOneWidget);
      expect(find.text('Perkhidmatan'), findsOneWidget);
      expect(fake.requestLanguages.last, 'ms', reason: 'the API answers in Malay too');
    });

    testWidgets('the welcome screen switches between Malay and English', (tester) async {
      final fake = FakeApi();
      await pumpApp(tester, fake);

      expect(find.text('Perkhidmatan rumah daripada penyedia yang disahkan.'), findsOneWidget);
      await tester.tap(find.text('English'));
      await tester.pumpAndSettle();
      expect(find.text('Home services from verified suppliers.'), findsOneWidget);
      expect(find.text('Bahasa Melayu'), findsOneWidget);
    });
  });
}
