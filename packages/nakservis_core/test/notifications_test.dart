import 'dart:convert';

import 'package:flutter_test/flutter_test.dart';
import 'package:http/http.dart' as http;
import 'package:http/testing.dart';
import 'package:material_ui/material_ui.dart';
import 'package:nakservis_core/nakservis_core.dart';

void main() {
  setUpAll(() => debugForceLanguage = 'en');

  test('formatAgo', () {
    final now = DateTime(2026, 12, 12, 10);
    expect(formatAgo(now.subtract(const Duration(seconds: 20)), now: now), 'just now');
    expect(formatAgo(now.subtract(const Duration(minutes: 5)), now: now), '5 min ago');
    expect(formatAgo(now.subtract(const Duration(hours: 3)), now: now), '3 h ago');
    expect(formatAgo(now.subtract(const Duration(hours: 30)), now: now), 'yesterday');
  });

  testWidgets('bell shows the unread count; the inbox opens a notice and marks it read', (tester) async {
    final requests = <String>[];
    var unread = 2;
    final items = [
      {
        'id': 'n2',
        'kind': 'quotation',
        'title': 'Quotation received: RM 200.00',
        'body': 'For NKS-AB12CD. Pay in the app to confirm the job.',
        'booking_id': 'b1',
        'read_at': null,
        'created_at': DateTime.now().toUtc().subtract(const Duration(minutes: 5)).toIso8601String(),
      },
      {
        'id': 'n1',
        'kind': 'accepted',
        'title': 'Ahmad Cool took your booking',
        'body': 'Visit on Sat 12 Dec at 10:00.',
        'booking_id': 'b1',
        'read_at': null,
        'created_at': DateTime.now().toUtc().subtract(const Duration(hours: 1)).toIso8601String(),
      },
    ];
    final api = NotificationsApi(ApiClient(
      baseUrl: 'http://api.test/api/v1/',
      httpClient: MockClient((r) async {
        final key = '${r.method} ${r.url.path.replaceFirst('/api/v1', '')}';
        requests.add(key);
        http.Response ok(Object body) =>
            http.Response(jsonEncode(body), 200, headers: {'content-type': 'application/json'});
        switch (key) {
          case 'GET /notifications/unread-count':
            return ok({
              'data': {'unread_count': unread},
            });
          case 'GET /notifications':
            return ok({
              'data': items,
              'meta': {'unread_count': unread},
            });
          case 'POST /notifications/n2/read':
            unread = 1;
            items[0] = {...items[0], 'read_at': DateTime.now().toUtc().toIso8601String()};
            return ok({'data': items[0]});
          case 'POST /notifications/read-all':
            unread = 0;
            return ok({
              'data': {'unread_count': 0},
            });
        }
        return http.Response('{"message":"Not found"}', 404);
      }),
    ));
    final opened = <String?>[];

    await tester.pumpWidget(MaterialApp(
      theme: nakTheme(googleFonts: false),
      home: Scaffold(
        appBar: AppBar(actions: [
          NotificationBell(
            api: api,
            onOpen: (context, n) async => opened.add(n.bookingId),
          ),
        ]),
      ),
    ));
    await tester.pumpAndSettle();
    expect(find.byTooltip('Notifications, 2 unread'), findsOneWidget);
    expect(find.text('2'), findsOneWidget);

    await tester.tap(find.byTooltip('Notifications, 2 unread'));
    await tester.pumpAndSettle();
    expect(find.text('Quotation received: RM 200.00'), findsOneWidget);
    expect(find.text('5 min ago'), findsOneWidget);
    expect(find.text('1 h ago'), findsOneWidget);

    await tester.tap(find.text('Quotation received: RM 200.00'));
    await tester.pumpAndSettle();
    expect(opened, ['b1']);
    expect(requests, contains('POST /notifications/n2/read'));

    await tester.tap(find.text('Mark all read'));
    await tester.pumpAndSettle();
    expect(requests, contains('POST /notifications/read-all'));
    expect(find.text('Mark all read'), findsNothing);

    await tester.pageBack();
    await tester.pumpAndSettle();
    expect(find.byTooltip('Notifications'), findsOneWidget, reason: 'no unread left');
  });
}
