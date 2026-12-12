import 'api_client.dart';

/// One message in the user's in-app inbox (ADR 0009).
class AppNotification {
  const AppNotification({
    required this.id,
    required this.kind,
    required this.title,
    required this.body,
    required this.createdAt,
    this.bookingId,
    this.readAt,
  });

  factory AppNotification.fromJson(Map<String, dynamic> json) => AppNotification(
        id: json['id'] as String,
        kind: (json['kind'] as String?) ?? 'info',
        title: (json['title'] as String?) ?? '',
        body: (json['body'] as String?) ?? '',
        bookingId: json['booking_id'] as String?,
        readAt: DateTime.tryParse(json['read_at'] as String? ?? '')?.toLocal(),
        createdAt: DateTime.tryParse(json['created_at'] as String? ?? '')?.toLocal() ?? DateTime.now(),
      );

  final String id;

  /// What happened, e.g. `invitation`, `quotation`, `paid`, `payout_paid`, `cancelled`.
  final String kind;
  final String title;
  final String body;
  final String? bookingId;
  final DateTime? readAt;
  final DateTime createdAt;

  bool get isRead => readAt != null;
}

/// `/notifications`: the signed-in user's inbox.
class NotificationsApi {
  NotificationsApi(this._api);

  final ApiClient _api;

  /// Newest first, with the unread count.
  Future<({List<AppNotification> items, int unread})> list() async {
    final json = await _api.get('/notifications') as Map<String, dynamic>;
    final items = (json['data'] as List).map((e) => AppNotification.fromJson(e as Map<String, dynamic>)).toList();
    return (items: items, unread: ((json['meta'] as Map<String, dynamic>?)?['unread_count'] as int?) ?? 0);
  }

  Future<int> unreadCount() async =>
      ((unwrapData(await _api.get('/notifications/unread-count')) as Map<String, dynamic>)['unread_count'] as int?) ?? 0;

  Future<void> markRead(String id) => _api.post('/notifications/$id/read');

  Future<void> markAllRead() => _api.post('/notifications/read-all');
}
