import 'package:flutter/foundation.dart';

import '../api/api_client.dart';
import '../api/models.dart';
import 'token_store.dart';

enum SessionStatus {
  /// Checking a saved token at launch.
  restoring,

  /// A saved token exists but the API could not be reached to check it.
  unreachable,
  signedOut,
  signedIn,
}

/// Who is signed in on this device. One per app; [role] is `customer` or `supplier`.
class Session extends ChangeNotifier {
  Session({required this.api, required this.tokens, required this.role, required this.deviceName}) {
    api.onUnauthorized = _expire;
  }

  final ApiClient api;
  final TokenStore tokens;
  final String role;
  final String deviceName;

  SessionStatus _status = SessionStatus.restoring;
  SessionStatus get status => _status;

  AppUser? _user;
  AppUser? get user => _user;

  /// Set when the session ended without the user signing out (token revoked, account suspended).
  String? signedOutReason;

  /// Reads a saved token and checks it with `GET /me`.
  Future<void> restore() async {
    _set(SessionStatus.restoring);
    final token = await tokens.read();
    if (token == null) return _set(SessionStatus.signedOut);

    api.token = token;
    try {
      await refreshUser();
      if (_user?.role != role) {
        await _clear();
        return _set(SessionStatus.signedOut);
      }
      _set(SessionStatus.signedIn);
    } on ApiException catch (e) {
      if (e.isNetwork || e.statusCode >= 500) return _set(SessionStatus.unreachable);
      if (e.statusCode == 403) signedOutReason = e.message;
      await _clear();
      _set(SessionStatus.signedOut);
    }
  }

  /// Sends a login code by SMS. [phone] must already be in E.164 form.
  Future<OtpRequestResult> requestOtp(String phone) async {
    final json = await api.post('/auth/otp/request', {'phone': phone});
    return OtpRequestResult.fromJson(json as Map<String, dynamic>);
  }

  /// Checks the code; on success stores the token and signs in.
  /// Returns true when the account was just created.
  Future<bool> verifyOtp(String phone, String code) async {
    final json = await api.post('/auth/otp/verify', {
      'phone': phone,
      'code': code,
      'role': role,
      'device_name': deviceName,
    }) as Map<String, dynamic>;

    final token = json['token'] as String;
    api.token = token;
    await tokens.write(token);
    _user = AppUser.fromJson(json['user'] as Map<String, dynamic>);
    signedOutReason = null;
    _set(SessionStatus.signedIn);
    return json['is_new'] == true;
  }

  Future<void> refreshUser() async {
    _user = AppUser.fromJson(unwrapData(await api.get('/me')) as Map<String, dynamic>);
    notifyListeners();
  }

  /// Replace the cached user after a profile change.
  void updateUser(AppUser user) {
    _user = user;
    notifyListeners();
  }

  /// Revokes this device's token on the server (best effort) and forgets it.
  Future<void> signOut() async {
    try {
      if (api.token != null) await api.post('/auth/logout');
    } on ApiException {
      // Still sign out locally.
    }
    signedOutReason = null;
    await _clear();
    _set(SessionStatus.signedOut);
  }

  void _expire() {
    if (_status != SessionStatus.signedIn) return;
    signedOutReason = 'Your session has ended. Please sign in again.';
    _clear();
    _set(SessionStatus.signedOut);
  }

  Future<void> _clear() async {
    api.token = null;
    _user = null;
    await tokens.clear();
  }

  void _set(SessionStatus status) {
    _status = status;
    notifyListeners();
  }
}
