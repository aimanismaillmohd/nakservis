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

/// `/customer/bookings` endpoints.
class BookingApi {
  BookingApi(this._api);

  final ApiClient _api;

  Future<List<Booking>> list() async {
    final list = unwrapData(await _api.get('/customer/bookings')) as List;
    return list.map((e) => Booking.fromJson(e as Map<String, dynamic>)).toList();
  }

  Future<Booking> get(String id) async =>
      Booking.fromJson(unwrapData(await _api.get('/customer/bookings/$id')) as Map<String, dynamic>);

  Future<Booking> create({
    required String serviceId,
    required String areaId,
    required String address,
    required String preferredDate,
    String? notes,
  }) async {
    final json = await _api.post('/customer/bookings', {
      'service_id': serviceId,
      'area_id': areaId,
      'address': address.trim(),
      'preferred_date': preferredDate,
      'notes': (notes == null || notes.trim().isEmpty) ? null : notes.trim(),
    });
    return Booking.fromJson(unwrapData(json) as Map<String, dynamic>);
  }

  /// Starts paying a quotation; returns the checkout page to open. The quotation is approved once paid.
  Future<String> payQuotation(String bookingId, String quotationId, PaymentMethod method) async {
    final json = await _api.post('/customer/bookings/$bookingId/quotations/$quotationId/pay', {'method': method.name});
    return (unwrapData(json) as Map<String, dynamic>)['checkout_url'] as String;
  }

  Future<Booking> declineQuotation(String bookingId, String quotationId, {String? reason}) async {
    final json = await _api.post('/customer/bookings/$bookingId/quotations/$quotationId/decline', {
      if (reason != null && reason.trim().isNotEmpty) 'reason': reason.trim(),
    });
    return Booking.fromJson(unwrapData(json) as Map<String, dynamic>);
  }

  Future<Booking> review(String bookingId, {required int rating, String? comment}) async {
    final json = await _api.post('/customer/bookings/$bookingId/review', {
      'rating': rating,
      if (comment != null && comment.trim().isNotEmpty) 'comment': comment.trim(),
    });
    return Booking.fromJson(unwrapData(json) as Map<String, dynamic>);
  }

  Future<Booking> cancel(String id, {String? reason}) async {
    final json = await _api.post('/customer/bookings/$id/cancel', {
      if (reason != null && reason.trim().isNotEmpty) 'reason': reason.trim(),
    });
    return Booking.fromJson(unwrapData(json) as Map<String, dynamic>);
  }
}
