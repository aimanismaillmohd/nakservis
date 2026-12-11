import 'package:nakservis_core/nakservis_core.dart';

/// `/customer/*` endpoints.
class CustomerApi {
  CustomerApi(this._api);

  final ApiClient _api;

  Future<CustomerProfile> profile() async =>
      CustomerProfile.fromJson(unwrapData(await _api.get('/customer/profile')) as Map<String, dynamic>);

  Future<CustomerProfile> updateProfile({
    required String fullName,
    String? email,
    required String preferredLanguage,
  }) async {
    final json = await _api.put('/customer/profile', {
      'full_name': fullName,
      'email': (email == null || email.trim().isEmpty) ? null : email.trim(),
      'preferred_language': preferredLanguage,
    });
    return CustomerProfile.fromJson(unwrapData(json) as Map<String, dynamic>);
  }
}
