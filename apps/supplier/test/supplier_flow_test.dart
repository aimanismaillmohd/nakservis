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
  Set<String> areaIds = {};
  List<Map<String, dynamic>> slots = [];
  List<Map<String, dynamic>> invitations = [];
  List<Map<String, dynamic>> jobs = [];
  Map<String, dynamic>? bank;
  Map<String, dynamic>? lastBankBody;
  Map<String, dynamic>? lastAcceptBody;
  Map<String, dynamic>? lastAvailabilityBody;
  String? verifiedRole;

  static const aircond = {'id': 'c1', 'name': 'Aircond', 'slug': 'aircond', 'sort_order': 1};
  static const plumbing = {'id': 'c2', 'name': 'Plumbing', 'slug': 'plumbing', 'sort_order': 2};
  static final catalogue = [
    {'id': 's1', 'category_id': 'c1', 'name': 'General servicing', 'slug': 's1', 'category': aircond},
    {'id': 's2', 'category_id': 'c1', 'name': 'Chemical wash', 'slug': 's2', 'category': aircond},
    {'id': 's3', 'category_id': 'c2', 'name': 'Leak repair', 'slug': 's3', 'category': plumbing},
  ];

  static final areas = [
    // Ordered by state like the API; Johor is not open yet.
    {'id': 'a0', 'state': 'Johor', 'name': 'Kluang', 'slug': 'johor-kluang', 'is_open': false},
    {'id': 'a4', 'state': 'Johor', 'name': 'Muar', 'slug': 'johor-muar', 'is_open': false},
    {'id': 'a3', 'state': 'Kuala Lumpur', 'name': 'Kuala Lumpur', 'slug': 'kuala-lumpur', 'is_open': true},
    {'id': 'a1', 'state': 'Selangor', 'name': 'Klang', 'slug': 'selangor-klang', 'is_open': true},
    {'id': 'a2', 'state': 'Selangor', 'name': 'Petaling', 'slug': 'selangor-petaling', 'is_open': true},
  ];

  List<Map<String, dynamic>> get myServices => catalogue.where((s) => serviceIds.contains(s['id'])).toList();
  List<Map<String, dynamic>> get myAreas => areas.where((a) => areaIds.contains(a['id'])).toList();
  Map<String, dynamic> get fullProfile => {
    ...profile,
    'services': myServices,
    'availability': slots,
    'areas': myAreas,
    'bank_account': bank,
  };
  Map<String, dynamic> get user => {
    'id': 'u1',
    'name': profile['contact_name'],
    'phone': '+60198887766',
    'email': null,
    'role': 'supplier',
    'status': 'active',
    'supplier_profile': profile,
  };

  Map<String, dynamic>? lastQuoteBody;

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
      case 'GET /areas':
        return ok({'data': areas});
      case 'GET /supplier/earnings':
        final done = jobs.where((j) => j['payout'] != null).toList();
        final due = done.fold<int>(0, (n, j) => n + ((j['payout'] as Map)['net_sen'] as int));
        return ok({
          'data': {
            'payout_percent': 75,
            'totals': {
              'jobs': done.length,
              'earned_sen': due,
              'customers_paid_sen': due,
              'commission_sen': 0,
              'paid_sen': 0,
              'due_sen': due,
            },
            'this_month': {
              'month': '2026-12',
              'jobs': done.length,
              'earned_sen': due,
              'customers_paid_sen': due,
              'commission_sen': 0,
            },
            'payouts': [
              for (final j in done)
                {
                  ...(j['payout'] as Map<String, dynamic>),
                  'id': 'po1',
                  'booking': {'id': j['id'], 'reference': j['reference'], 'service': (j['service'] as Map)['name']},
                },
            ],
          },
        });
      case 'PUT /supplier/bank-account':
        lastBankBody = body;
        final number = body['account_number'] as String;
        bank = {
          'bank_name': body['bank_name'],
          'account_holder': body['account_holder'],
          'account_number_last4': number.substring(number.length - 4),
        };
        return ok({'data': bank});
      case 'PUT /supplier/areas':
        areaIds = {...(body['area_ids'] as List).cast<String>()};
        return ok({'data': myAreas});
      case 'GET /supplier/invitations':
        return ok({'data': invitations});
      case 'GET /supplier/jobs':
        final past = r.url.queryParameters['scope'] == 'past';
        return ok({
          'data': jobs.where((j) => ['completed', 'cancelled'].contains(j['status']) == past).toList(),
        });
      case 'GET /supplier/jobs/b1':
        return ok({'data': jobs.first});
      case 'POST /supplier/jobs/b1/quotations':
        lastQuoteBody = body;
        final items = [
          for (final i in body['items'] as List)
            {...i as Map<String, dynamic>, 'amount_sen': (i['quantity'] as int) * (i['unit_price_sen'] as int)},
        ];
        jobs = [
          {
            ...jobs.first,
            'quotations': [
              {
                'id': 'q1',
                'status': 'pending',
                'items': items,
                'total_sen': items.fold<int>(0, (t, i) => t + (i['amount_sen'] as int)),
                'note': body['note'],
              },
            ],
          },
        ];
        return ok({'data': jobs.first});
      case 'POST /supplier/jobs/b1/start':
        jobs = [
          {...jobs.first, 'status': 'in_progress'},
        ];
        return ok({'data': jobs.first});
      case 'POST /supplier/jobs/b1/complete':
        final total = ((jobs.first['quotations'] as List).first as Map<String, dynamic>)['total_sen'];
        jobs = [
          {
            ...jobs.first,
            'status': 'completed',
            'final_amount_sen': total,
            'payout': {
              'status': 'due',
              'gross_sen': total,
              'commission_sen': 0,
              'net_sen': total,
              'due_by': '2026-12-15',
            },
          },
        ];
        return ok({'data': jobs.first});
      case 'POST /supplier/invitations/i1/accept':
        lastAcceptBody = body;
        final booking = (invitations.first['booking'] as Map<String, dynamic>);
        final job = {
          ...booking,
          'status': 'accepted',
          'visit_time': body['visit_time'],
          'address': 'No. 12, Jalan Melati 3, 53100 Kuala Lumpur',
          'customer': {'name': 'Siti Aminah', 'phone': '+60123456789'},
        };
        invitations = [];
        jobs = [job];
        return ok({'data': job});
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

/// Scrolls the current list back to the top, then pulls down to refresh.
Future<void> pullToRefresh(WidgetTester tester) async {
  final list = find.byType(Scrollable).first;
  await tester.fling(list, const Offset(0, 3000), 5000);
  await tester.pumpAndSettle();
  await tester.fling(list, const Offset(0, 400), 1000);
  await tester.pumpAndSettle();
}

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
  setUp(() {
    debugForceLanguage = 'en'; // most tests read English text
    setAppLanguage('ms');
  });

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
    await tester.scrollUntilVisible(submitButton(), 200);
    expect(tester.widget<FilledButton>(submitButton()).onPressed, isNull);
    await tester.scrollUntilVisible(find.text('Business details'), -200);

    // Business details: company needs SSM number
    await tapVisible(tester, find.text('Business details'));
    await tapVisible(tester, find.text('Company'));
    await tapVisible(tester, find.text('Save'));
    expect(find.text('Enter your business name.'), findsOneWidget);
    expect(find.text('Enter your SSM registration number.'), findsOneWidget);

    await tester.enterText(find.widgetWithText(TextFormField, 'Business name'), 'Ahmad Cool Services');
    await tester.enterText(find.widgetWithText(TextFormField, 'SSM registration number'), '202401012345');
    await tester.enterText(find.widgetWithText(TextFormField, 'Contact person'), 'Ahmad Zaki');
    await tester.enterText(find.widgetWithText(TextFormField, 'Team size (workers)'), '0');
    await tapVisible(tester, find.text('Save'));
    expect(find.text('Enter a number from 1 to 500.'), findsOneWidget);
    await tester.enterText(find.widgetWithText(TextFormField, 'Team size (workers)'), '4');
    await tapVisible(tester, find.text('Save'));
    expect(fake.profile['team_size'], 4);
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

    // Areas
    await tapVisible(tester, find.text('Areas you cover'));
    // States with open districts come first; Johor (coming soon) starts folded away.
    expect(find.text('Muar'), findsNothing);
    expect(find.text('0 of 2 selected · coming soon'), findsOneWidget);
    await tapVisible(tester, find.text('Select all').at(1)); // Kuala Lumpur, then Selangor
    await tapVisible(tester, find.text('Johor'));
    expect(find.text('Coming soon'), findsNWidgets(2));
    await tester.pump(const Duration(seconds: 5)); // let the "Services saved" message clear
    await tester.pumpAndSettle();
    await tapVisible(tester, find.text('Muar'));
    await tapVisible(tester, find.text('Save 3 areas'));
    expect(fake.areaIds, {'a1', 'a2', 'a4'});
    expect(find.text('3 areas: Muar, Klang, Petaling'), findsOneWidget);

    // Bank account for payouts (customers pay in the app): a prompt near the top opens it
    await tester.fling(find.byType(Scrollable).first, const Offset(0, 3000), 5000); // back to the top
    await tester.pumpAndSettle();
    expect(find.text('Add your bank account'), findsOneWidget);
    await tapVisible(tester, find.widgetWithText(FilledButton, 'Add bank account'));
    await tester.enterText(find.widgetWithText(TextFormField, 'Bank'), 'Test Bank');
    await tester.enterText(find.widgetWithText(TextFormField, 'Account number'), '1234 5678 90');
    await tapVisible(tester, find.text('Save bank account'));
    expect(fake.lastBankBody, {
      'bank_name': 'Test Bank',
      'account_holder': 'Ahmad Cool Services',
      'account_number': '1234567890',
    });
    expect(find.text('Test Bank ····7890'), findsOneWidget);
    expect(find.text('Add your bank account'), findsNothing);

    // Working hours: Monday 09:00–18:00, copied to Tue–Fri
    await tapVisible(tester, find.text('Weekly working hours (optional)'));
    await tapVisible(tester, find.byTooltip('Add hours on Monday'));
    await tapVisible(tester, find.text("Copy Monday's hours to Tue–Fri"));
    await tapVisible(tester, find.text('Save hours'));
    final sent = (fake.lastAvailabilityBody!['slots'] as List).cast<Map<String, dynamic>>();
    expect(sent.map((s) => s['day_of_week']), [1, 2, 3, 4, 5]);
    expect(sent.first, {'day_of_week': 1, 'start_time': '09:00', 'end_time': '18:00'});
    expect(find.text('Mon, Tue, Wed, Thu, Fri'), findsOneWidget);

    // Submit (after the "saved" message clears)
    await tester.pump(const Duration(seconds: 5));
    await tester.pumpAndSettle();
    await tester.scrollUntilVisible(submitButton(), 200);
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
        'team_size': 2,
        'verification_status': 'rejected',
        'rejection_reason': 'Business name does not match your IC.',
      })
      ..serviceIds = {'s1'}
      ..areaIds = {'a3'}
      ..bank = {'bank_name': 'Test Bank', 'account_holder': 'Ahmad', 'account_number_last4': '7890'};
    await pumpApp(tester, fake, savedToken: 'saved');

    expect(find.text('Not approved'), findsOneWidget);
    expect(find.textContaining('Business name does not match your IC.'), findsOneWidget);
    await tester.scrollUntilVisible(find.widgetWithText(FilledButton, 'Submit again'), 200);
    expect(tester.widget<FilledButton>(find.widgetWithText(FilledButton, 'Submit again')).onPressed, isNotNull);
  });

  testWidgets('verified supplier accepts an invitation with a visit time', (tester) async {
    final fake = FakeApi()
      ..profile.addAll({
        'business_name': 'Ahmad Cool Services',
        'business_type': 'individual',
        'contact_name': 'Ahmad Zaki',
        'team_size': 2,
        'payout_percent': 75,
        'verification_status': 'approved',
      })
      ..serviceIds = {'s2'}
      ..areaIds = {'a1'}
      ..bank = {'bank_name': 'Test Bank', 'account_holder': 'Ahmad', 'account_number_last4': '7890'}
      // Saturday 9am–6pm.
      ..slots = [
        {'day_of_week': 6, 'start_time': '09:00', 'end_time': '18:00'},
      ]
      ..invitations = [
        {
          'id': 'i1',
          'status': 'pending',
          'expires_at': DateTime.now().toUtc().add(const Duration(minutes: 95)).toIso8601String(),
          'booking': {
            'id': 'b1',
            'reference': 'NKS-7K3F9Q',
            'service': FakeApi.catalogue[1],
            'area': FakeApi.areas.firstWhere((a) => a['id'] == 'a1'),
            'preferred_date': '2026-12-12',
            'notes': 'Aircond drips water.',
          },
        },
      ];
    await pumpApp(tester, fake, savedToken: 'saved');

    expect(find.text('New invitations (1)'), findsOneWidget);
    expect(find.text('Aircond · Chemical wash'), findsOneWidget);
    expect(find.textContaining('min left'), findsOneWidget);

    await tapVisible(tester, find.text('Aircond · Chemical wash'));
    expect(find.text('Aircond drips water.'), findsOneWidget);
    expect(find.textContaining('Your hours that day: 9:00 am–6:00 pm'), findsOneWidget);
    expect(find.textContaining('Jalan Melati'), findsNothing, reason: 'no address before accepting');

    await tapVisible(tester, find.text('Accept and choose visit time'));
    // The time picker opens in text-entry mode at the start of the working day.
    await tapVisible(tester, find.text('OK'));

    expect(fake.lastAcceptBody, {'visit_time': '09:00'});
    expect(find.textContaining('Booking accepted'), findsOneWidget);
    expect(find.text('No. 12, Jalan Melati 3, 53100 Kuala Lumpur'), findsOneWidget);
    expect(find.text('Siti Aminah'), findsOneWidget);
    expect(find.text('+60 12-345 6789'), findsOneWidget);

    // Quotation: two items
    await tapVisible(tester, find.text('Write quotation'));
    expect(find.widgetWithText(TextFormField, 'Chemical wash'), findsOneWidget, reason: 'starts with the service');
    await tester.enterText(find.widgetWithText(TextFormField, 'Qty'), '2');
    await tester.enterText(find.widgetWithText(TextFormField, 'Price each (RM)'), '120');
    await tapVisible(tester, find.text('Add item'));
    await tester.enterText(find.widgetWithText(TextFormField, 'Description').last, 'Gas top-up');
    await tester.enterText(find.widgetWithText(TextFormField, 'Price each (RM)').last, '80.50');
    await tester.enterText(
      find.widgetWithText(TextFormField, 'Note for the customer (optional)'),
      'Includes transport.',
    );
    await tester.pumpAndSettle();
    expect(find.text('RM 320.50'), findsOneWidget);
    expect(
      find.text('You receive RM 240.37 (75%) after the job is done'),
      findsOneWidget,
      reason: 'same rounding as the API',
    );
    await tapVisible(tester, find.text('Send quotation'));
    await tapVisible(tester, find.widgetWithText(TextButton, 'Send'));
    expect(fake.lastQuoteBody, {
      'items': [
        {'description': 'Chemical wash', 'quantity': 2, 'unit_price_sen': 12000},
        {'description': 'Gas top-up', 'quantity': 1, 'unit_price_sen': 8050},
      ],
      'note': 'Includes transport.',
    });
    expect(find.text('Waiting for the customer to pay'), findsOneWidget);
    expect(find.text('Start job'), findsNothing, reason: 'not before the customer approves');

    // The customer approves; pull to refresh
    final job = fake.jobs.first;
    final q = (job['quotations'] as List).first as Map<String, dynamic>;
    fake.jobs = [
      {
        ...job,
        'quotations': [
          {...q, 'status': 'approved'},
        ],
        'payment': {'id': 'p1', 'status': 'paid', 'method': 'fpx', 'amount_sen': 32050},
      },
    ];
    await pullToRefresh(tester);
    expect(find.text('Paid by the customer: you can start'), findsOneWidget);

    await tester.pump(const Duration(seconds: 5)); // let the "Quotation sent" message clear
    await tester.fling(find.byType(Scrollable).first, const Offset(0, -3000), 5000); // to the bottom
    await tester.pumpAndSettle();
    await tapVisible(tester, find.widgetWithText(FilledButton, 'Start job'));
    await tapVisible(tester, find.widgetWithText(TextButton, 'Start job'));
    expect(find.text('Job in progress'), findsOneWidget);

    await tapVisible(tester, find.text('Mark job as done'));
    expect(find.textContaining('already paid RM 320.50 in the app'), findsOneWidget);
    await tapVisible(tester, find.text('Job is done'));
    await tester.scrollUntilVisible(
      find.textContaining('will transfer RM 320.50 to your bank by Tue, 15 Dec 2026'),
      300,
      scrollable: find.byType(Scrollable).first,
    );

    await tester.pageBack();
    await tester.pumpAndSettle();
    expect(find.textContaining('Your jobs'), findsOneWidget);
    expect(find.textContaining('No open jobs'), findsOneWidget);
    await tapVisible(tester, find.text('Past jobs'));
    expect(find.textContaining('RM 320.50 to be paid'), findsOneWidget);

    // Earnings: due now, nothing paid yet
    await tester.pageBack();
    await tester.pumpAndSettle();
    await tapVisible(tester, find.text('Earnings'));
    expect(find.text('Paid to your bank'), findsOneWidget);
    expect(find.text('RM 0.00'), findsOneWidget);
    expect(find.text('Payouts (1)'), findsOneWidget);
    expect(find.text('Chemical wash · NKS-7K3F9Q'), findsOneWidget);
    expect(find.textContaining('Due by Tue, 15 Dec 2026'), findsOneWidget);
    expect(find.textContaining('You receive 75% of what each customer pays'), findsOneWidget);
  });

  group('dayProblem', () {
    TimeRange r(int h1, int h2) => TimeRange(TimeOfDay(hour: h1, minute: 0), TimeOfDay(hour: h2, minute: 0));

    test('allows touching ranges', () => expect(dayProblem([r(9, 12), r(12, 15)]), isNull));
    test('rejects overlaps', () => expect(dayProblem([r(9, 13), r(12, 15)]), 'These hours overlap.'));
    test('rejects end before start', () => expect(dayProblem([r(15, 9)]), 'End time must be after start time.'));
  });

  testWidgets('verified supplier whose areas are all coming soon is told why no invitations arrive', (tester) async {
    final fake = FakeApi()
      ..profile.addAll({
        'business_name': 'Johor Cool',
        'business_type': 'individual',
        'contact_name': 'Faiz',
        'team_size': 2,
        'payout_percent': 75,
        'verification_status': 'approved',
      })
      ..serviceIds = {'s2'}
      ..areaIds = {'a0'};
    await pumpApp(tester, fake, savedToken: 'saved');

    expect(find.textContaining('None of your areas are open for bookings yet'), findsOneWidget);
  });

  group('Bahasa Melayu', () {
    setUp(() => debugForceLanguage = null);

    testWidgets('a verified supplier sees the app in Malay and can switch to English', (tester) async {
      final fake = FakeApi()
        ..profile.addAll({
          'business_name': 'Johor Cool',
          'business_type': 'individual',
          'contact_name': 'Faiz',
          'team_size': 2,
          'payout_percent': 75,
          'preferred_language': 'ms',
          'verification_status': 'approved',
        })
        ..serviceIds = {'s2'}
        ..areaIds = {'a1'}
        ..bank = {'bank_name': 'Test Bank', 'account_holder': 'Faiz', 'account_number_last4': '7890'};
      await pumpApp(tester, fake, savedToken: 'saved');

      expect(find.text('Rakan yang disahkan'), findsOneWidget);
      expect(find.text('Jemputan baharu'), findsOneWidget);

      await tester.tap(find.byTooltip('Menu'));
      await tester.pumpAndSettle();
      await tester.tap(find.text('English'));
      await tester.pumpAndSettle();
      expect(fake.profile['preferred_language'], 'en', reason: 'saved, so notifications follow');
      expect(find.text('Verified partner'), findsOneWidget);
      expect(find.text('New invitations'), findsOneWidget);
    });

    testWidgets('the welcome screen starts in Malay', (tester) async {
      await pumpApp(tester, FakeApi());
      expect(find.text('Dapatkan kerja daripada pelanggan berhampiran anda.'), findsOneWidget);
      await tester.tap(find.text('English'));
      await tester.pumpAndSettle();
      expect(find.text('Get jobs from customers near you.'), findsOneWidget);
    });
  });
}
