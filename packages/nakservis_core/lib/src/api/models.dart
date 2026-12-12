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

  /// Raw supplier profile, as the API sent it.
  final Map<String, dynamic>? supplierProfileJson;

  SupplierProfile? get supplierProfile =>
      supplierProfileJson == null ? null : SupplierProfile.fromJson(supplierProfileJson!);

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

/// Supplier verification: `draft → pending → approved / rejected`; admins can also suspend.
enum VerificationStatus {
  draft,
  pending,
  approved,
  rejected,
  suspended;

  static VerificationStatus parse(String? value) =>
      VerificationStatus.values.firstWhere((s) => s.name == value, orElse: () => VerificationStatus.draft);

  /// Business name, type and SSM number can change only before review or after a rejection.
  bool get allowsIdentityEdits => this == draft || this == rejected;

  bool get canSubmit => this == draft || this == rejected;
}

/// One weekly time slot. [dayOfWeek]: 0 = Sunday … 6 = Saturday. Times are `HH:MM`.
class AvailabilitySlot {
  const AvailabilitySlot({required this.dayOfWeek, required this.startTime, required this.endTime});

  factory AvailabilitySlot.fromJson(Map<String, dynamic> json) => AvailabilitySlot(
        dayOfWeek: (json['day_of_week'] as num).toInt(),
        startTime: json['start_time'] as String,
        endTime: json['end_time'] as String,
      );

  final int dayOfWeek;
  final String startTime;
  final String endTime;

  Map<String, dynamic> toJson() => {'day_of_week': dayOfWeek, 'start_time': startTime, 'end_time': endTime};

  @override
  bool operator ==(Object other) =>
      other is AvailabilitySlot &&
      other.dayOfWeek == dayOfWeek &&
      other.startTime == startTime &&
      other.endTime == endTime;

  @override
  int get hashCode => Object.hash(dayOfWeek, startTime, endTime);
}

class SupplierProfile {
  const SupplierProfile({
    required this.id,
    required this.verificationStatus,
    this.businessName,
    this.businessType,
    this.ssmNumber,
    this.contactName,
    this.serviceArea,
    this.bio,
    this.teamSize,
    this.payoutPercent,
    this.preferredLanguage = 'ms',
    this.submittedAt,
    this.verifiedAt,
    this.rejectionReason,
    this.ratingAverage,
    this.ratingCount = 0,
    this.bankAccount,
    this.services,
    this.availability,
    this.areas,
  });

  factory SupplierProfile.fromJson(Map<String, dynamic> json) => SupplierProfile(
        id: json['id'] as String,
        verificationStatus: VerificationStatus.parse(json['verification_status'] as String?),
        businessName: json['business_name'] as String?,
        businessType: json['business_type'] as String?,
        ssmNumber: json['ssm_number'] as String?,
        contactName: json['contact_name'] as String?,
        serviceArea: json['service_area'] as String?,
        bio: json['bio'] as String?,
        teamSize: json['team_size'] as int?,
        payoutPercent: json['payout_percent'] as num?,
        preferredLanguage: (json['preferred_language'] as String?) ?? 'ms',
        submittedAt: DateTime.tryParse(json['submitted_at'] as String? ?? ''),
        verifiedAt: DateTime.tryParse(json['verified_at'] as String? ?? ''),
        rejectionReason: json['rejection_reason'] as String?,
        services: (json['services'] as List?)?.map((e) => Service.fromJson(e as Map<String, dynamic>)).toList(),
        availability:
            (json['availability'] as List?)?.map((e) => AvailabilitySlot.fromJson(e as Map<String, dynamic>)).toList(),
        areas: (json['areas'] as List?)?.map((e) => Area.fromJson(e as Map<String, dynamic>)).toList(),
        ratingAverage: ((json['rating'] as Map<String, dynamic>?)?['average'] as num?)?.toDouble(),
        ratingCount: ((json['rating'] as Map<String, dynamic>?)?['count'] as int?) ?? 0,
        bankAccount: json['bank_account'] is Map<String, dynamic>
            ? BankAccount.fromJson(json['bank_account'] as Map<String, dynamic>)
            : null,
      );

  final String id;

  /// Average customer rating (1–5), null before the first review.
  final double? ratingAverage;
  final int ratingCount;

  /// Where NAKservis! pays this supplier. Required to submit for verification.
  final BankAccount? bankAccount;
  final VerificationStatus verificationStatus;
  final String? businessName;

  /// `individual` or `company`.
  final String? businessType;
  final String? ssmNumber;
  final String? contactName;
  final String? serviceArea;
  final String? bio;

  /// How many workers the business has for jobs, including the owner.
  final int? teamSize;

  /// The supplier's share of each payment, e.g. 75 (suppliers and admins only).
  final num? payoutPercent;

  /// App and notification language: `ms` or `en`.
  final String preferredLanguage;
  final DateTime? submittedAt;
  final DateTime? verifiedAt;
  final String? rejectionReason;

  /// Null when the API did not include them.
  final List<Service>? services;
  final List<AvailabilitySlot>? availability;
  final List<Area>? areas;

  /// Required business fields that are still empty, named as the API names them.
  List<String> get missingDetails => [
        if (_blank(businessName)) 'business_name',
        if (_blank(businessType)) 'business_type',
        if (businessType == 'company' && _blank(ssmNumber)) 'ssm_number',
        if (_blank(contactName)) 'contact_name',
        if (teamSize == null) 'team_size',
      ];

  static bool _blank(String? v) => v == null || v.trim().isEmpty;
}

/// A place customers book in and suppliers cover, e.g. Kuala Lumpur › Cheras.
class Area {
  const Area({
    required this.id,
    required this.state,
    required this.name,
    required this.slug,
    this.isOpen = true,
  });

  factory Area.fromJson(Map<String, dynamic> json) => Area(
        id: json['id'] as String,
        state: json['state'] as String,
        name: json['name'] as String,
        slug: json['slug'] as String,
        isOpen: json['is_open'] as bool? ?? true,
      );

  final String id;
  final String state;

  /// The district, e.g. "Petaling".
  final String name;
  final String slug;

  /// Customers can book here. A district that is not open shows as "Coming soon".
  final bool isOpen;

  /// "Petaling, Selangor"; just "Putrajaya" when the name is the state.
  String get label => name == state ? name : '$name, $state';
}

enum BookingStatus {
  /// Looking for a supplier.
  matching,

  /// A supplier accepted. Quotations are sent and answered in this state.
  accepted,

  /// The customer approved a quotation and the supplier started work.
  inProgress,
  completed,

  /// No supplier took the booking.
  noSupplier,
  cancelled;

  static BookingStatus parse(String? value) => switch (value) {
        'accepted' => accepted,
        'in_progress' => inProgress,
        'completed' => completed,
        'no_supplier' => noSupplier,
        'cancelled' => cancelled,
        _ => matching,
      };

  /// Customers can cancel until work starts.
  bool get canCancel => this == matching || this == accepted;

  /// Someone still has something to do.
  bool get isOpen => this == matching || this == accepted || this == inProgress;
}

enum QuotationStatus {
  pending,
  approved,
  declined,

  /// The supplier sent a newer one before it was answered.
  replaced,

  /// The booking was cancelled before it was answered.
  withdrawn;

  static QuotationStatus parse(String? value) =>
      QuotationStatus.values.firstWhere((s) => s.name == value, orElse: () => QuotationStatus.withdrawn);
}

/// One line of a quotation. Money is in sen (RM 1 = 100 sen).
class QuotationItem {
  const QuotationItem({required this.description, required this.quantity, required this.unitPriceSen});

  factory QuotationItem.fromJson(Map<String, dynamic> json) => QuotationItem(
        description: json['description'] as String,
        quantity: json['quantity'] as int,
        unitPriceSen: json['unit_price_sen'] as int,
      );

  final String description;
  final int quantity;
  final int unitPriceSen;

  int get amountSen => quantity * unitPriceSen;

  Map<String, dynamic> toJson() => {'description': description, 'quantity': quantity, 'unit_price_sen': unitPriceSen};
}

/// An itemised price from the booking's supplier.
class Quotation {
  const Quotation({
    required this.id,
    required this.status,
    required this.items,
    required this.totalSen,
    this.note,
    this.sentAt,
    this.declineReason,
  });

  factory Quotation.fromJson(Map<String, dynamic> json) => Quotation(
        id: json['id'] as String,
        status: QuotationStatus.parse(json['status'] as String?),
        items: [for (final i in json['items'] as List? ?? const []) QuotationItem.fromJson(i as Map<String, dynamic>)],
        totalSen: json['total_sen'] as int,
        note: json['note'] as String?,
        sentAt: DateTime.tryParse(json['sent_at'] as String? ?? '')?.toLocal(),
        declineReason: json['decline_reason'] as String?,
      );

  final String id;
  final QuotationStatus status;
  final List<QuotationItem> items;
  final int totalSen;
  final String? note;
  final DateTime? sentAt;
  final String? declineReason;
}

/// How customers pay in the app (ADR 0007). No cash.
enum PaymentMethod {
  fpx('FPX online banking', 'Pay from your bank account'),
  tng("Touch 'n Go eWallet", 'Pay with your eWallet');

  const PaymentMethod(this.label, this.hint);

  final String label;
  final String hint;

  static PaymentMethod? parse(String? value) => PaymentMethod.values.where((m) => m.name == value).firstOrNull;
}

enum PaymentStatus {
  pending,
  paid,
  failed,

  /// Money received but the job will not go ahead; NAKservis! will refund it.
  refundDue,
  refunded;

  static PaymentStatus parse(String? value) => switch (value) {
        'paid' => paid,
        'failed' => failed,
        'refund_due' => refundDue,
        'refunded' => refunded,
        _ => pending,
      };
}

/// The customer's payment that counts for a booking (or the latest attempt).
class BookingPayment {
  const BookingPayment({
    required this.id,
    required this.status,
    required this.amountSen,
    this.method,
    this.paidAt,
    this.failureReason,
    this.checkoutUrl,
  });

  factory BookingPayment.fromJson(Map<String, dynamic> json) => BookingPayment(
        id: json['id'] as String,
        status: PaymentStatus.parse(json['status'] as String?),
        amountSen: json['amount_sen'] as int,
        method: PaymentMethod.parse(json['method'] as String?),
        paidAt: DateTime.tryParse(json['paid_at'] as String? ?? '')?.toLocal(),
        failureReason: json['failure_reason'] as String?,
        checkoutUrl: json['checkout_url'] as String?,
      );

  final String id;
  final PaymentStatus status;
  final int amountSen;
  final PaymentMethod? method;
  final DateTime? paidAt;
  final String? failureReason;

  /// Only while pending, for the customer to reopen the checkout.
  final String? checkoutUrl;
}

/// What NAKservis! pays the supplier for a completed job. Shown to the supplier only.
class BookingPayout {
  const BookingPayout({
    required this.status,
    required this.grossSen,
    required this.commissionSen,
    required this.netSen,
    this.dueBy,
    this.paidAt,
    this.reference,
  });

  factory BookingPayout.fromJson(Map<String, dynamic> json) => BookingPayout(
        status: json['status'] as String,
        grossSen: json['gross_sen'] as int,
        commissionSen: json['commission_sen'] as int,
        netSen: json['net_sen'] as int,
        dueBy: json['due_by'] as String?,
        paidAt: DateTime.tryParse(json['paid_at'] as String? ?? '')?.toLocal(),
        reference: json['reference'] as String?,
      );

  /// `due` or `paid`.
  final String status;
  final int grossSen;
  final int commissionSen;
  final int netSen;

  /// `YYYY-MM-DD`.
  final String? dueBy;
  final DateTime? paidAt;
  final String? reference;

  bool get isPaid => status == 'paid';
}

/// Where a supplier is paid. Only the last 4 digits come back from the API.
class BankAccount {
  const BankAccount({required this.bankName, required this.accountHolder, required this.last4});

  factory BankAccount.fromJson(Map<String, dynamic> json) => BankAccount(
        bankName: json['bank_name'] as String,
        accountHolder: (json['account_holder'] as String?) ?? '',
        last4: (json['account_number_last4'] as String?) ?? '',
      );

  final String bankName;
  final String accountHolder;
  final String last4;
}

/// The customer's rating of a completed job.
class BookingReview {
  const BookingReview({required this.rating, this.comment});

  final int rating;
  final String? comment;
}

/// The other side of an accepted booking.
class BookingContact {
  const BookingContact({required this.name, this.phone, this.businessName});

  final String name;
  final String? phone;
  final String? businessName;
}

class Booking {
  const Booking({
    required this.id,
    required this.reference,
    required this.status,
    required this.preferredDate,
    this.service,
    this.area,
    this.address,
    this.notes,
    this.visitTime,
    this.supplier,
    this.customer,
    this.createdAt,
    this.cancelledBy,
    this.cancelReason,
    this.quotations = const [],
    this.review,
    this.finalAmountSen,
    this.payment,
    this.payout,
  });

  factory Booking.fromJson(Map<String, dynamic> json) {
    final s = json['supplier'] as Map<String, dynamic>?;
    final c = json['customer'] as Map<String, dynamic>?;
    final r = json['review'] as Map<String, dynamic>?;
    return Booking(
      id: json['id'] as String,
      reference: json['reference'] as String,
      status: BookingStatus.parse(json['status'] as String?),
      preferredDate: json['preferred_date'] as String,
      service: json['service'] is Map<String, dynamic> ? Service.fromJson(json['service'] as Map<String, dynamic>) : null,
      area: json['area'] is Map<String, dynamic> ? Area.fromJson(json['area'] as Map<String, dynamic>) : null,
      address: json['address'] as String?,
      notes: json['notes'] as String?,
      visitTime: json['visit_time'] as String?,
      supplier: s == null
          ? null
          : BookingContact(
              name: (s['contact_name'] as String?) ?? '',
              businessName: s['business_name'] as String?,
              phone: s['phone'] as String?,
            ),
      customer: c == null ? null : BookingContact(name: (c['name'] as String?) ?? '', phone: c['phone'] as String?),
      createdAt: DateTime.tryParse(json['created_at'] as String? ?? ''),
      cancelledBy: json['cancelled_by'] as String?,
      cancelReason: json['cancel_reason'] as String?,
      quotations: [
        for (final q in json['quotations'] as List? ?? const []) Quotation.fromJson(q as Map<String, dynamic>),
      ],
      review: r == null ? null : BookingReview(rating: r['rating'] as int, comment: r['comment'] as String?),
      finalAmountSen: json['final_amount_sen'] as int?,
      payment: json['payment'] is Map<String, dynamic>
          ? BookingPayment.fromJson(json['payment'] as Map<String, dynamic>)
          : null,
      payout: json['payout'] is Map<String, dynamic> ? BookingPayout.fromJson(json['payout'] as Map<String, dynamic>) : null,
    );
  }

  final String id;

  /// e.g. `NKS-7K3F9Q`.
  final String reference;
  final BookingStatus status;

  /// `YYYY-MM-DD`, a Malaysian calendar day.
  final String preferredDate;
  final Service? service;
  final Area? area;

  /// Hidden from suppliers until they accept.
  final String? address;
  final String? notes;

  /// `HH:MM`, proposed by the supplier when accepting.
  final String? visitTime;
  final BookingContact? supplier;
  final BookingContact? customer;
  final DateTime? createdAt;

  /// `customer` or `admin`.
  final String? cancelledBy;
  final String? cancelReason;

  /// Newest first.
  final List<Quotation> quotations;
  final BookingReview? review;

  /// The amount paid in the app, fixed when the job is completed.
  final int? finalAmountSen;

  /// The payment that counts (paid or being refunded), else the latest attempt.
  final BookingPayment? payment;

  /// Suppliers only, once the job is done.
  final BookingPayout? payout;

  bool get isPaid => payment?.status == PaymentStatus.paid;
  bool get isPaying => payment?.status == PaymentStatus.pending;

  Quotation? get pendingQuotation => quotations.where((q) => q.status == QuotationStatus.pending).firstOrNull;
  Quotation? get approvedQuotation => quotations.where((q) => q.status == QuotationStatus.approved).firstOrNull;
}

enum InvitationStatus {
  pending,
  accepted,
  declined,
  expired,
  withdrawn;

  static InvitationStatus parse(String? value) =>
      InvitationStatus.values.firstWhere((s) => s.name == value, orElse: () => InvitationStatus.pending);
}

/// A booking offered to one supplier.
class Invitation {
  const Invitation({required this.id, required this.status, required this.expiresAt, required this.booking});

  factory Invitation.fromJson(Map<String, dynamic> json) => Invitation(
        id: json['id'] as String,
        status: InvitationStatus.parse(json['status'] as String?),
        expiresAt: DateTime.parse(json['expires_at'] as String),
        booking: Booking.fromJson({
          ...(json['booking'] as Map<String, dynamic>),
          'status': 'matching',
        }),
      );

  final String id;
  final InvitationStatus status;
  final DateTime expiresAt;
  final Booking booking;
}

/// Areas grouped by state, keeping the API's order.
List<(String state, List<Area> areas)> groupAreasByState(Iterable<Area> areas) {
  final groups = <String, List<Area>>{};
  for (final a in areas) {
    groups.putIfAbsent(a.state, () => []).add(a);
  }
  return [for (final e in groups.entries) (e.key, e.value)];
}

/// Like [groupAreasByState], but states with an open district come first
/// (keeping their order otherwise).
List<(String state, List<Area> areas)> groupAreasOpenFirst(
    Iterable<Area> areas) {
  final groups = groupAreasByState(areas);
  return [
    ...groups.where((g) => g.$2.any((a) => a.isOpen)),
    ...groups.where((g) => !g.$2.any((a) => a.isOpen)),
  ];
}
