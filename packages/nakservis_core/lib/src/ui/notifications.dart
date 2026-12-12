import 'dart:async';

import 'package:material_ui/material_ui.dart';

import '../api/api_client.dart';
import '../api/notifications_api.dart';
import '../format.dart';
import 'theme.dart';
import 'widgets.dart';
import '../i18n.dart';

/// What to do when a notification is tapped, e.g. open its booking.
typedef OpenNotification = Future<void> Function(BuildContext context, AppNotification notification);

/// Bell with the unread count. Checks every [checkEvery] while it is on screen.
class NotificationBell extends StatefulWidget {
  const NotificationBell({super.key, required this.api, required this.onOpen, this.color});

  final NotificationsApi api;
  final OpenNotification onOpen;
  final Color? color;

  static const checkEvery = Duration(seconds: 30);

  @override
  State<NotificationBell> createState() => _NotificationBellState();
}

class _NotificationBellState extends State<NotificationBell> {
  int _unread = 0;
  Timer? _timer;

  @override
  void initState() {
    super.initState();
    _check();
    _timer = Timer.periodic(NotificationBell.checkEvery, (_) => _check());
  }

  @override
  void dispose() {
    _timer?.cancel();
    super.dispose();
  }

  Future<void> _check() async {
    try {
      final n = await widget.api.unreadCount();
      if (mounted && n != _unread) setState(() => _unread = n);
    } catch (_) {
      // Offline or signed out: keep the last count; the next check tries again.
    }
  }

  Future<void> _openInbox() async {
    await Navigator.of(context).push(
      MaterialPageRoute<void>(builder: (_) => NotificationsScreen(api: widget.api, onOpen: widget.onOpen)),
    );
    _check();
  }

  @override
  Widget build(BuildContext context) {
    final label = _unread == 0 ? tr('Notifications') : tr('Notifications, {0} unread', [_unread]);
    return IconButton(
      tooltip: label,
      onPressed: _openInbox,
      icon: Badge(
        isLabelVisible: _unread > 0,
        label: Text(_unread > 99 ? '99+' : '$_unread'),
        child: Icon(_unread > 0 ? Icons.notifications : Icons.notifications_none, color: widget.color),
      ),
    );
  }
}

/// The inbox: newest first; unread ones are highlighted until tapped.
class NotificationsScreen extends StatefulWidget {
  const NotificationsScreen({super.key, required this.api, required this.onOpen});

  final NotificationsApi api;
  final OpenNotification onOpen;

  @override
  State<NotificationsScreen> createState() => _NotificationsScreenState();
}

class _NotificationsScreenState extends State<NotificationsScreen> {
  List<AppNotification>? _items;
  int _unread = 0;
  String? _error;

  @override
  void initState() {
    super.initState();
    _load();
  }

  Future<void> _load() async {
    try {
      final r = await widget.api.list();
      if (!mounted) return;
      setState(() {
        _items = r.items;
        _unread = r.unread;
        _error = null;
      });
    } on ApiException catch (e) {
      if (mounted) setState(() => _error = e.message);
    }
  }

  Future<void> _markAll() async {
    try {
      await widget.api.markAllRead();
    } on ApiException catch (e) {
      if (mounted) setState(() => _error = e.message);
    }
    await _load();
  }

  Future<void> _tap(AppNotification n) async {
    if (!n.isRead) {
      widget.api.markRead(n.id).then((_) => _load(), onError: (_) {});
    }
    await widget.onOpen(context, n);
    if (mounted) _load();
  }

  @override
  Widget build(BuildContext context) {
    final items = _items;
    return Scaffold(
      appBar: AppBar(
        title: Text(tr('Notifications')),
        actions: [
          if (_unread > 0) TextButton(onPressed: _markAll, child: Text(tr('Mark all read'))),
        ],
      ),
      body: items == null
          ? (_error != null
              ? LoadError(message: _error!, onRetry: _load)
              : const Center(child: CircularProgressIndicator()))
          : RefreshIndicator(
              onRefresh: _load,
              child: items.isEmpty
                  ? ListView(
                      children: [
                        SizedBox(height: 120),
                        Icon(Icons.notifications_none, size: 48, color: NakColors.muted),
                        SizedBox(height: 12),
                        Center(
                          child: Text(tr('No notifications yet'), style: TextStyle(fontWeight: FontWeight.w700)),
                        ),
                        SizedBox(height: 4),
                        Center(
                          child: Text(
                            tr('News about your bookings will appear here.'),
                            style: TextStyle(color: NakColors.muted),
                          ),
                        ),
                      ],
                    )
                  : ListView.separated(
                      itemCount: items.length,
                      separatorBuilder: (_, _) => const Divider(height: 1),
                      itemBuilder: (context, i) => _NotificationTile(notification: items[i], onTap: () => _tap(items[i])),
                    ),
            ),
    );
  }
}

class _NotificationTile extends StatelessWidget {
  const _NotificationTile({required this.notification, required this.onTap});

  final AppNotification notification;
  final VoidCallback onTap;

  static IconData _icon(String kind) => switch (kind) {
        'invitation' => Icons.mark_email_unread_outlined,
        'accepted' => Icons.handshake_outlined,
        'quotation' => Icons.request_quote_outlined,
        'paid' || 'payout_paid' || 'refunded' => Icons.payments_outlined,
        'started' => Icons.build_outlined,
        'completed' => Icons.task_alt,
        'reviewed' => Icons.star_outline,
        'verified' => Icons.verified_outlined,
        'cancelled' || 'no_supplier' || 'not_verified' => Icons.info_outline,
        _ => Icons.notifications_none,
      };

  @override
  Widget build(BuildContext context) {
    final n = notification;
    return Material(
      color: n.isRead ? Colors.transparent : NakColors.primaryTint,
      child: ListTile(
        onTap: onTap,
        leading: Icon(_icon(n.kind), color: NakColors.primary),
        title: Text(n.title, style: TextStyle(fontWeight: n.isRead ? FontWeight.w600 : FontWeight.w800)),
        subtitle: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            const SizedBox(height: 2),
            Text(n.body, style: const TextStyle(color: NakColors.body, height: 1.4)),
            const SizedBox(height: 4),
            Text(formatAgo(n.createdAt), style: const TextStyle(color: NakColors.muted, fontSize: 12)),
          ],
        ),
        isThreeLine: true,
      ),
    );
  }
}
