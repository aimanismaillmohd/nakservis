import 'api_client.dart';
import 'models.dart';

/// Public service catalogue: `/categories` and `/services`.
class CatalogueApi {
  CatalogueApi(this._api);

  final ApiClient _api;

  Future<List<ServiceCategory>> categories() async {
    final list = unwrapData(await _api.get('/categories')) as List;
    return list.map((e) => ServiceCategory.fromJson(e as Map<String, dynamic>)).toList();
  }

  /// One category with its active services.
  Future<ServiceCategory> category(String slug) async {
    final json = unwrapData(await _api.get('/categories/${Uri.encodeComponent(slug)}'));
    return ServiceCategory.fromJson(json as Map<String, dynamic>);
  }

  /// Active services, optionally in one category and/or matching [query] by name.
  Future<List<Service>> services({String? category, String? query}) async {
    final list = unwrapData(await _api.get('/services', query: {
      if (category != null && category.isNotEmpty) 'category': category,
      if (query != null && query.trim().isNotEmpty) 'q': query.trim(),
    })) as List;
    return list.map((e) => Service.fromJson(e as Map<String, dynamic>)).toList();
  }

  /// Active areas, grouped by state in API order.
  Future<List<Area>> areas() async {
    final list = unwrapData(await _api.get('/areas')) as List;
    return list.map((e) => Area.fromJson(e as Map<String, dynamic>)).toList();
  }

  /// How to reach NAKservis! support. Fields are null until the owner sets them.
  Future<SupportInfo> support() async =>
      SupportInfo.fromJson(unwrapData(await _api.get('/support')) as Map<String, dynamic>);
}

/// Support contact shown on the Help screen.
class SupportInfo {
  const SupportInfo({this.phone, this.whatsappUrl, this.email, this.hours});

  factory SupportInfo.fromJson(Map<String, dynamic> json) => SupportInfo(
        phone: json['phone'] as String?,
        whatsappUrl: json['whatsapp_url'] as String?,
        email: json['email'] as String?,
        hours: json['hours'] as String?,
      );

  final String? phone;
  final String? whatsappUrl;
  final String? email;
  final String? hours;

  bool get isEmpty => phone == null && email == null;
}
