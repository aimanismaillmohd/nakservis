import 'package:flutter/foundation.dart';
import 'package:nakservis_core/nakservis_core.dart';

/// `/supplier/*` endpoints.
class SupplierApi {
  SupplierApi(this._api);

  final ApiClient _api;

  Future<SupplierProfile> profile() async =>
      SupplierProfile.fromJson(unwrapData(await _api.get('/supplier/profile')) as Map<String, dynamic>);

  /// Where NAKservis! pays you. Only the last 4 digits come back.
  Future<BankAccount> updateBankAccount({
    required String bankName,
    required String accountHolder,
    required String accountNumber,
  }) async {
    final json = await _api.put('/supplier/bank-account', {
      'bank_name': bankName.trim(),
      'account_holder': accountHolder.trim(),
      'account_number': accountNumber.replaceAll(RegExp(r'[\s-]'), ''),
    });
    return BankAccount.fromJson(unwrapData(json) as Map<String, dynamic>);
  }

  Future<SupplierProfile> updateProfile({
    required String businessName,
    required String businessType,
    String? ssmNumber,
    required String contactName,
    required String serviceArea,
    String? bio,
    required int teamSize,
  }) async {
    final json = await _api.put('/supplier/profile', {
      'business_name': businessName,
      'business_type': businessType,
      'ssm_number': businessType == 'company' ? ssmNumber : null,
      'contact_name': contactName,
      'service_area': serviceArea,
      'bio': (bio == null || bio.trim().isEmpty) ? null : bio.trim(),
      'team_size': teamSize,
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
    final list = unwrapData(
      await _api.put('/supplier/availability', {
        'slots': [for (final s in slots) s.toJson()],
      }),
    ) as List;
    return list.map((e) => AvailabilitySlot.fromJson(e as Map<String, dynamic>)).toList();
  }
}

extension SupplierBookingApi on SupplierApi {
  ApiClient get _client => _api;

  /// Replaces the areas covered.
  Future<List<Area>> updateAreas(Iterable<String> areaIds) async {
    final list = unwrapData(await _client.put('/supplier/areas', {'area_ids': areaIds.toList()})) as List;
    return list.map((e) => Area.fromJson(e as Map<String, dynamic>)).toList();
  }

  /// Open invitations, soonest to expire first.
  Future<List<Invitation>> invitations() async {
    final list = unwrapData(await _client.get('/supplier/invitations')) as List;
    return list.map((e) => Invitation.fromJson(e as Map<String, dynamic>)).toList();
  }

  Future<Invitation> invitation(String id) async =>
      Invitation.fromJson(unwrapData(await _client.get('/supplier/invitations/$id')) as Map<String, dynamic>);

  /// Accept and propose a visit time (`HH:MM`) on the booking's date. Returns the confirmed booking.
  Future<Booking> accept(String invitationId, String visitTime) async => Booking.fromJson(
    unwrapData(await _client.post('/supplier/invitations/$invitationId/accept', {'visit_time': visitTime}))
        as Map<String, dynamic>,
  );

  Future<void> decline(String invitationId, {String? reason}) async {
    await _client.post('/supplier/invitations/$invitationId/decline', {
      if (reason != null && reason.trim().isNotEmpty) 'reason': reason.trim(),
    });
  }

  /// Accepted bookings. Upcoming: today onwards, soonest first.
  /// `{items: [...], note}`; replaces a quotation the customer has not answered yet.
  Future<Booking> sendQuotation(String jobId, List<QuotationItem> items, {String? note}) async => Booking.fromJson(
    unwrapData(
      await _client.post('/supplier/jobs/$jobId/quotations', {
        'items': [for (final i in items) i.toJson()],
        if (note != null && note.trim().isNotEmpty) 'note': note.trim(),
      }),
    ) as Map<String, dynamic>,
  );

  Future<Booking> startJob(String jobId) async =>
      Booking.fromJson(unwrapData(await _client.post('/supplier/jobs/$jobId/start', {})) as Map<String, dynamic>);

  Future<Booking> completeJob(String jobId) async =>
      Booking.fromJson(unwrapData(await _client.post('/supplier/jobs/$jobId/complete', {})) as Map<String, dynamic>);

  /// Open jobs (accepted or in progress), or with [past] completed and cancelled ones.
  Future<List<Booking>> jobs({bool past = false}) async {
    final list = unwrapData(await _client.get('/supplier/jobs', query: {'scope': past ? 'past' : 'upcoming'})) as List;
    return list.map((e) => Booking.fromJson(e as Map<String, dynamic>)).toList();
  }

  Future<Booking> job(String id) async =>
      Booking.fromJson(unwrapData(await _client.get('/supplier/jobs/$id')) as Map<String, dynamic>);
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
