import 'dart:convert';

import 'package:flutter_test/flutter_test.dart';
import 'package:http/http.dart' as http;
import 'package:http/testing.dart';
import 'package:nakservis_core/nakservis_core.dart';

http.Response json(Object body, [int status = 200]) =>
    http.Response(jsonEncode(body), status, headers: {'content-type': 'application/json'});

Map<String, dynamic> userJson({String role = 'customer', bool complete = false}) => {
      'id': 'u1',
      'name': complete ? 'Aiman Ismail' : null,
      'phone': '+60123456789',
      'email': null,
      'role': role,
      'status': 'active',
      if (role == 'customer')
        'customer_profile': {
          'full_name': complete ? 'Aiman Ismail' : null,
          'email': null,
          'preferred_language': 'ms',
          'is_complete': complete,
        },
    };

void main() {
  group('normalizeMalaysianMobile (mirrors the API)', () {
    test('accepts common ways of writing a number', () {
      expect(normalizeMalaysianMobile('012-345 6789'), '+60123456789');
      expect(normalizeMalaysianMobile('60123456789'), '+60123456789');
      expect(normalizeMalaysianMobile('+60 12-345 6789'), '+60123456789');
      expect(normalizeMalaysianMobile('011-1234 5678'), '+601112345678');
    });

    test('rejects landlines and wrong lengths', () {
      expect(normalizeMalaysianMobile('03-1234 5678'), isNull);
      expect(normalizeMalaysianMobile('012-345 678'), isNull);
      expect(normalizeMalaysianMobile('011-123 4567'), isNull);
      expect(normalizeMalaysianMobile(''), isNull);
      expect(normalizeMalaysianMobile(null), isNull);
    });

    test('formats for display', () {
      expect(formatMalaysianMobile('+60123456789'), '+60 12-345 6789');
      expect(formatMalaysianMobile('+601112345678'), '+60 11-1234 5678');
    });
  });

  group('ApiClient', () {
    test('sends JSON with the bearer token and unwraps data', () async {
      late http.Request seen;
      final api = ApiClient(
        baseUrl: 'http://api.test/api/v1/',
        httpClient: MockClient((r) async {
          seen = r;
          return json({'data': {'ok': true}});
        }),
      )..token = 'abc';

      final result = unwrapData(await api.put('/customer/profile', {'full_name': 'A'}));

      expect(result, {'ok': true});
      expect(seen.url.toString(), 'http://api.test/api/v1/customer/profile');
      expect(seen.headers['Authorization'], 'Bearer abc');
      expect(seen.headers['Accept'], 'application/json');
      expect(jsonDecode(seen.body), {'full_name': 'A'});
    });

    test('turns 422 into field errors', () async {
      final api = ApiClient(
        baseUrl: 'http://api.test',
        httpClient: MockClient((_) async => json({
              'message': 'The code is invalid or has expired.',
              'errors': {'code': ['The code is invalid or has expired.']},
            }, 422)),
      );

      await expectLater(
        api.post('/auth/otp/verify', {}),
        throwsA(isA<ApiException>()
            .having((e) => e.statusCode, 'status', 422)
            .having((e) => e.fieldError('code'), 'code error', 'The code is invalid or has expired.')),
      );
    });

    test('reads retry_after on 429', () async {
      final api = ApiClient(
        baseUrl: 'http://api.test',
        httpClient: MockClient((_) async => json({'message': 'Wait', 'retry_after': 42}, 429)),
      );
      await expectLater(api.post('/auth/otp/request', {}),
          throwsA(isA<ApiException>().having((e) => e.retryAfter, 'retryAfter', 42)));
    });

    test('reports a network failure as status 0', () async {
      final api = ApiClient(
        baseUrl: 'http://api.test',
        httpClient: MockClient((_) async => throw http.ClientException('offline')),
      );
      await expectLater(api.get('/categories'), throwsA(isA<ApiException>().having((e) => e.isNetwork, 'network', true)));
    });
  });

  group('Session', () {
    test('verifyOtp stores the token and signs in with the app role', () async {
      Map<String, dynamic>? sent;
      final api = ApiClient(
        baseUrl: 'http://api.test',
        httpClient: MockClient((r) async {
          sent = jsonDecode(r.body) as Map<String, dynamic>;
          return json({'token': '1|tok', 'token_type': 'Bearer', 'is_new': true, 'user': userJson()}, 201);
        }),
      );
      final tokens = MemoryTokenStore();
      final session = Session(api: api, tokens: tokens, role: 'customer', deviceName: 'test');

      final isNew = await session.verifyOtp('+60123456789', '123456');

      expect(isNew, isTrue);
      expect(sent, {'phone': '+60123456789', 'code': '123456', 'role': 'customer', 'device_name': 'test'});
      expect(tokens.token, '1|tok');
      expect(api.token, '1|tok');
      expect(session.status, SessionStatus.signedIn);
      expect(session.user?.customerProfile?.isComplete, isFalse);
    });

    test('restore with a valid saved token signs in', () async {
      final api = ApiClient(
        baseUrl: 'http://api.test',
        httpClient: MockClient((_) async => json({'data': userJson(complete: true)})),
      );
      final session = Session(api: api, tokens: MemoryTokenStore('saved'), role: 'customer', deviceName: 't');

      await session.restore();

      expect(session.status, SessionStatus.signedIn);
      expect(session.user?.name, 'Aiman Ismail');
    });

    test('restore with a revoked token signs out and forgets it', () async {
      final api = ApiClient(
        baseUrl: 'http://api.test',
        httpClient: MockClient((_) async => json({'message': 'Unauthenticated.'}, 401)),
      );
      final tokens = MemoryTokenStore('old');
      final session = Session(api: api, tokens: tokens, role: 'customer', deviceName: 't');

      await session.restore();

      expect(session.status, SessionStatus.signedOut);
      expect(tokens.token, isNull);
    });

    test('restore while offline keeps the token and reports unreachable', () async {
      final api = ApiClient(
        baseUrl: 'http://api.test',
        httpClient: MockClient((_) async => throw http.ClientException('offline')),
      );
      final tokens = MemoryTokenStore('saved');
      final session = Session(api: api, tokens: tokens, role: 'customer', deviceName: 't');

      await session.restore();

      expect(session.status, SessionStatus.unreachable);
      expect(tokens.token, 'saved');
    });

    test('restore refuses a token for another role', () async {
      final api = ApiClient(
        baseUrl: 'http://api.test',
        httpClient: MockClient((_) async => json({'data': userJson(role: 'supplier')})),
      );
      final tokens = MemoryTokenStore('saved');
      final session = Session(api: api, tokens: tokens, role: 'customer', deviceName: 't');

      await session.restore();

      expect(session.status, SessionStatus.signedOut);
      expect(tokens.token, isNull);
    });

    test('a 401 on a later call ends the session', () async {
      var calls = 0;
      final api = ApiClient(
        baseUrl: 'http://api.test',
        httpClient: MockClient((_) async => ++calls == 1
            ? json({'data': userJson(complete: true)})
            : json({'message': 'Unauthenticated.'}, 401)),
      );
      final session = Session(api: api, tokens: MemoryTokenStore('saved'), role: 'customer', deviceName: 't');
      await session.restore();

      await expectLater(api.get('/customer/profile'), throwsA(isA<ApiException>()));

      expect(session.status, SessionStatus.signedOut);
      expect(session.signedOutReason, isNotNull);
    });

    test('signOut revokes on the server and clears locally even if that fails', () async {
      final paths = <String>[];
      final api = ApiClient(
        baseUrl: 'http://api.test',
        httpClient: MockClient((r) async {
          paths.add(r.url.path);
          return r.url.path == '/me' ? json({'data': userJson(complete: true)}) : json({'message': 'boom'}, 500);
        }),
      );
      final tokens = MemoryTokenStore('saved');
      final session = Session(api: api, tokens: tokens, role: 'customer', deviceName: 't');
      await session.restore();

      await session.signOut();

      expect(paths, ['/me', '/auth/logout']);
      expect(session.status, SessionStatus.signedOut);
      expect(tokens.token, isNull);
    });
  });

  group('SupplierProfile', () {
    Map<String, dynamic> base() => {
          'id': 'p1',
          'business_name': 'Ahmad Cool Services',
          'business_type': 'company',
          'ssm_number': null,
          'contact_name': 'Ahmad',
          'service_area': ' ',
          'verification_status': 'pending',
          'availability': [
            {'day_of_week': 1, 'start_time': '09:00', 'end_time': '18:00'},
          ],
        };

    test('lists missing required details (company needs SSM)', () {
      expect(SupplierProfile.fromJson(base()).missingDetails, ['ssm_number', 'service_area']);
    });

    test('parses status rules and availability', () {
      final p = SupplierProfile.fromJson(base());
      expect(p.verificationStatus, VerificationStatus.pending);
      expect(p.verificationStatus.allowsIdentityEdits, isFalse);
      expect(p.verificationStatus.canSubmit, isFalse);
      expect(VerificationStatus.rejected.canSubmit, isTrue);
      expect(p.availability, [const AvailabilitySlot(dayOfWeek: 1, startTime: '09:00', endTime: '18:00')]);
      expect(p.services, isNull, reason: 'not included by the API here');
    });
  });
}
