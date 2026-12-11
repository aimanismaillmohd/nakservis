import 'package:flutter/foundation.dart';
import 'package:nakservis_core/nakservis_core.dart';

/// `/supplier/*` endpoints.
class SupplierApi {
  SupplierApi(this._api);

  final ApiClient _api;

  Future<SupplierProfile> profile() async =>
      SupplierProfile.fromJson(unwrapData(await _api.get('/supplier/profile')) as Map<String, dynamic>);

  Future<SupplierProfile> updateProfile({
    required String businessName,
    required String businessType,
    String? ssmNumber,
    required String contactName,
    required String serviceArea,
    String? bio,
  }) async {
    final json = await _api.put('/supplier/profile', {
      'business_name': businessName,
      'business_type': businessType,
      'ssm_number': businessType == 'company' ? ssmNumber : null,
      'contact_name': contactName,
      'service_area': serviceArea,
      'bio': (bio == null || bio.trim().isEmpty) ? null : bio.trim(),
    });
    return SupplierProfile.fromJson(unwrapData(json) as Map<String, dynamic>);
  }

  /// Sends the profile for admin review. 422 lists `missing` fields.
  Future<SupplierProfile> submit() async =>
      SupplierProfile.fromJson(unwrapData(await _api.post('/supplier/profile/submit')) as Map<String, dynamic>);

  Future<List<Service>> services() async {
    final list = unwrapData(await _api.get('/supplier/services')) as List;
    return list.map((e) => Service.fromJson(e as Map<String, dynamic>)).toList();
  }

  /// Replaces the services offered.
  Future<List<Service>> updateServices(Iterable<String> serviceIds) async {
    final list = unwrapData(await _api.put('/supplier/services', {'service_ids': serviceIds.toList()})) as List;
    return list.map((e) => Service.fromJson(e as Map<String, dynamic>)).toList();
  }

  /// Replaces the weekly schedule.
  Future<List<AvailabilitySlot>> updateAvailability(List<AvailabilitySlot> slots) async {
    final list = unwrapData(await _api.put('/supplier/availability', {
      'slots': [for (final s in slots) s.toJson()],
    })) as List;
    return list.map((e) => AvailabilitySlot.fromJson(e as Map<String, dynamic>)).toList();
  }
}

/// The signed-in supplier's profile, shared by the dashboard and the edit screens.
class SupplierProfileStore extends ChangeNotifier {
  SupplierProfileStore(this._api);

  final SupplierApi _api;

  SupplierProfile? _profile;
  SupplierProfile? get profile => _profile;

  Object? _error;
  Object? get error => _error;

  bool _loading = false;
  bool get loading => _loading;

  Future<void> load() async {
    _loading = true;
    _error = null;
    notifyListeners();
    try {
      _profile = await _api.profile();
    } catch (e) {
      _error = e;
    } finally {
      _loading = false;
      notifyListeners();
    }
  }

  void set(SupplierProfile profile) {
    _profile = profile;
    _error = null;
    notifyListeners();
  }

  void clear() {
    _profile = null;
    _error = null;
    notifyListeners();
  }
}
