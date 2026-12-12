import 'package:material_ui/material_ui.dart';
import 'package:nakservis_core/nakservis_core.dart';

import '../app.dart';
import 'booking_detail_screen.dart';

/// All of this customer's bookings, newest first.
class BookingsScreen extends StatefulWidget {
  const BookingsScreen({super.key});

  @override
  State<BookingsScreen> createState() => _BookingsScreenState();
}

class _BookingsScreenState extends State<BookingsScreen> {
  late Future<List<Booking>> _future;

  @override
  void initState() {
    super.initState();
    _future = AppServices.of(context).bookings.list();
  }

  Future<void> _reload() async {
    final next = AppServices.of(context).bookings.list();
    setState(() => _future = next);
    await next.then((_) {}, onError: (_) {});
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(title: Text(tr('My bookings'))),
      body: FutureBuilder<List<Booking>>(
        future: _future,
        builder: (context, snap) {
          if (snap.hasError) {
            final e = snap.error;
            return LoadError(message: e is ApiException ? e.message : tr('Could not load bookings.'), onRetry: _reload);
          }
          if (snap.connectionState != ConnectionState.done) return const Center(child: CircularProgressIndicator());
          final bookings = snap.data!;
          return RefreshIndicator(
            onRefresh: _reload,
            child: bookings.isEmpty
                ? ListView(children: [
                    Padding(
                      padding: EdgeInsets.all(32),
                      child: Text(
                        tr('No bookings yet. Choose a service on the home screen to book.'),
                        textAlign: TextAlign.center,
                        style: TextStyle(color: NakColors.body),
                      ),
                    ),
                  ])
                : ListView(
                    padding: const EdgeInsets.all(16),
                    children: [
                      for (final b in bookings)
                        BookingTile(
                          booking: b,
                          onTap: () async {
                            await Navigator.of(context).push(
                              MaterialPageRoute<void>(builder: (_) => BookingDetailScreen(initial: b)),
                            );
                            _reload();
                          },
                        ),
                    ],
                  ),
          );
        },
      ),
    );
  }
}

class BookingTile extends StatelessWidget {
  const BookingTile({super.key, required this.booking, required this.onTap});

  final Booking booking;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    final b = booking;
    final when = b.visitTime == null ? formatDay(b.preferredDate) : '${formatDay(b.preferredDate)}, ${formatTime(b.visitTime!)}';
    return Padding(
      padding: const EdgeInsets.only(bottom: 10),
      child: Card(
        clipBehavior: Clip.antiAlias,
        child: InkWell(
          onTap: onTap,
          child: Padding(
            padding: const EdgeInsets.all(14),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Row(
                  children: [
                    Expanded(
                      child: Text(
                        b.service?.name ?? b.reference,
                        style: const TextStyle(fontWeight: FontWeight.w700, fontSize: 15),
                      ),
                    ),
                    BookingStatusChip(b.status),
                  ],
                ),
                const SizedBox(height: 4),
                Text(when, style: const TextStyle(color: NakColors.body, fontSize: 13)),
                Text(
                  [b.reference, if (b.area != null) b.area!.label].join(' · '),
                  style: const TextStyle(color: NakColors.muted, fontSize: 12),
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }
}
