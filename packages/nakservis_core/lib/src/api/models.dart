/// Data shapes returned by the NAKservis API (see docs/api/v1.md).
library;

class CustomerProfile {
  const CustomerProfile({this.fullName, this.email, this.preferredLanguage = 'ms', this.isComplete = false});

  factory CustomerProfile.fromJson(Map<String, dynamic> json) => CustomerProfile(
        fullName: json['full_name'] as String?,
        email: json['email'] as String?,
        preferredLanguage: (json['preferred_language'] as String?) ?? 'ms',
        isComplete: json['is_complete'] == true,
      );

  final String? fullName;
  final String? email;

  /// `ms` (Bahasa Melayu) or `en` (English).
  final String preferredLanguage;
  final bool isComplete;
}

class AppUser {
  const AppUser({
    required this.id,
    required this.phone,
    required this.role,
    required this.status,
    this.name,
    this.email,
    this.customerProfile,
    this.supplierProfileJson,
  });

  factory AppUser.fromJson(Map<String, dynamic> json) => AppUser(
        id: json['id'] as String,
        phone: (json['phone'] as String?) ?? '',
        role: json['role'] as String,
        status: json['status'] as String,
        name: json['name'] as String?,
        email: json['email'] as String?,
        customerProfile: json['customer_profile'] is Map<String, dynamic>
            ? CustomerProfile.fromJson(json['customer_profile'] as Map<String, dynamic>)
            : null,
        supplierProfileJson: json['supplier_profile'] as Map<String, dynamic>?,
      );

  final String id;

  /// E.164, for example `+60123456789`.
  final String phone;

  /// `customer`, `supplier` or `admin`.
  final String role;

  /// `active` or `suspended`.
  final String status;
  final String? name;
  final String? email;
  final CustomerProfile? customerProfile;

  /// Raw supplier profile; the Supplier app parses it.
  final Map<String, dynamic>? supplierProfileJson;

  AppUser copyWith({String? name, CustomerProfile? customerProfile}) => AppUser(
        id: id,
        phone: phone,
        role: role,
        status: status,
        name: name ?? this.name,
        email: email,
        customerProfile: customerProfile ?? this.customerProfile,
        supplierProfileJson: supplierProfileJson,
      );
}

class ServiceCategory {
  const ServiceCategory({
    required this.id,
    required this.name,
    required this.slug,
    this.description,
    this.icon,
    this.servicesCount,
    this.services = const [],
  });

  factory ServiceCategory.fromJson(Map<String, dynamic> json) => ServiceCategory(
        id: json['id'] as String,
        name: json['name'] as String,
        slug: json['slug'] as String,
        description: json['description'] as String?,
        icon: json['icon'] as String?,
        servicesCount: (json['services_count'] as num?)?.toInt(),
        services: (json['services'] as List? ?? const [])
            .map((e) => Service.fromJson(e as Map<String, dynamic>))
            .toList(),
      );

  final String id;
  final String name;
  final String slug;
  final String? description;

  /// An icon key; the seeded catalogue uses the category slug.
  final String? icon;
  final int? servicesCount;
  final List<Service> services;
}

class Service {
  const Service({
    required this.id,
    required this.categoryId,
    required this.name,
    required this.slug,
    this.description,
    this.category,
  });

  factory Service.fromJson(Map<String, dynamic> json) => Service(
        id: json['id'] as String,
        categoryId: json['category_id'] as String,
        name: json['name'] as String,
        slug: json['slug'] as String,
        description: json['description'] as String?,
        category: json['category'] is Map<String, dynamic>
            ? ServiceCategory.fromJson(json['category'] as Map<String, dynamic>)
            : null,
      );

  final String id;
  final String categoryId;
  final String name;
  final String slug;
  final String? description;
  final ServiceCategory? category;
}

/// Answer to `POST /auth/otp/request`.
class OtpRequestResult {
  const OtpRequestResult({required this.expiresIn, required this.resendIn});

  factory OtpRequestResult.fromJson(Map<String, dynamic> json) => OtpRequestResult(
        expiresIn: (json['expires_in'] as num?)?.toInt() ?? 300,
        resendIn: (json['resend_in'] as num?)?.toInt() ?? 60,
      );

  /// Seconds the code stays valid.
  final int expiresIn;

  /// Seconds before another code can be requested.
  final int resendIn;
}
