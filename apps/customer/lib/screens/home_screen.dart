import 'package:material_ui/material_ui.dart';
import 'package:nakservis_core/nakservis_core.dart';

import '../app.dart';
import '../category_icons.dart';
import 'account_screen.dart';
import 'booking_detail_screen.dart';
import 'bookings_screen.dart';
import 'category_screen.dart';
import 'services_screen.dart';

class HomeScreen extends StatefulWidget {
  const HomeScreen({super.key});

  @override
  State<HomeScreen> createState() => _HomeScreenState();
}

class _HomeScreenState extends State<HomeScreen> {
  late Future<List<ServiceCategory>> _categories;
  List<Booking> _active = const [];

  @override
  void initState() {
    super.initState();
    _categories = AppServices.of(context).catalogue.categories();
    _loadBookings();
  }

  /// Open bookings for the card at the top; failures just hide the card.
  Future<void> _loadBookings() async {
    try {
      final all = await AppServices.of(context).bookings.list();
      if (!mounted) return;
      // Still in progress, or done and waiting for the customer's rating.
      setState(() => _active = all
          .where((b) =>
              b.status.isOpen ||
              (b.status == BookingStatus.completed && b.review == null) ||
              // Recently unmatched, so the customer can try another date from Home.
              (b.status == BookingStatus.noSupplier &&
                  (b.createdAt?.isAfter(DateTime.now().subtract(const Duration(days: 3))) ?? false)))
          .toList());
    } on ApiException {
      // Not essential on the home screen.
    }
  }

  Future<void> _reload() async {
    final next = AppServices.of(context).catalogue.categories();
    setState(() {
      _categories = next;
    });
    await Future.wait([next.then((_) {}, onError: (_) {}), _loadBookings()]);
  }

  Future<void> _open(Widget screen) async {
    await Navigator.of(context).push(MaterialPageRoute<void>(builder: (_) => screen));
    _loadBookings();
  }

  void _search(String query) {
    if (query.trim().isEmpty) return;
    Navigator.of(context).push(MaterialPageRoute<void>(builder: (_) => ServicesScreen(initialQuery: query.trim())));
  }

  /// A notice about a booking opens that booking.
  Future<void> _openNotification(BuildContext context, AppNotification n) async {
    final id = n.bookingId;
    if (id == null) return;
    final navigator = Navigator.of(context);
    final messenger = ScaffoldMessenger.of(context);
    try {
      final booking = await AppServices.of(context).bookings.get(id);
      await navigator.push(MaterialPageRoute<void>(builder: (_) => BookingDetailScreen(initial: booking)));
      if (mounted) _loadBookings();
    } on ApiException catch (e) {
      messenger.showSnackBar(SnackBar(content: Text(e.message)));
    }
  }

  @override
  Widget build(BuildContext context) {
    final text = Theme.of(context).textTheme;
    final user = SessionScope.of(context).user;
    final firstName = (user?.customerProfile?.fullName ?? user?.name ?? '').trim().split(RegExp(r'\s+')).first;

    return Scaffold(
      body: SafeArea(
        child: RefreshIndicator(
          onRefresh: _reload,
          child: ListView(
            padding: const EdgeInsets.fromLTRB(20, 16, 20, 32),
            children: [
              Row(
                children: [
                  Expanded(
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        const NakLogo(),
                        const SizedBox(height: 2),
                        Text(
                          firstName.isEmpty ? tr('What needs fixing today?') : tr('Hi {0}, what needs fixing today?', [firstName]),
                          style: text.bodyMedium?.copyWith(color: NakColors.muted),
                        ),
                      ],
                    ),
                  ),
                  NotificationBell(api: AppServices.of(context).notifications, onOpen: _openNotification),
                  _AvatarButton(
                    name: user?.customerProfile?.fullName ?? user?.name,
                    onPressed: () => _open(const AccountScreen()),
                  ),
                ],
              ),
              const SizedBox(height: 18),
              TextField(
                textInputAction: TextInputAction.search,
                onSubmitted: _search,
                decoration: InputDecoration(
                  hintText: tr('Search services, e.g. chemical wash'),
                  prefixIcon: Icon(Icons.search),
                ),
              ),
              if (_active.isNotEmpty) ...[
                const SizedBox(height: 24),
                Row(
                  children: [
                    Expanded(
                      child: Text(tr('Your bookings'), style: text.titleMedium?.copyWith(fontWeight: FontWeight.w700)),
                    ),
                    TextButton(onPressed: () => _open(const BookingsScreen()), child: Text(tr('See all'))),
                  ],
                ),
                const SizedBox(height: 4),
                for (final b in _active.take(3))
                  BookingTile(booking: b, onTap: () => _open(BookingDetailScreen(initial: b))),
              ],
              const SizedBox(height: 24),
              Row(
                children: [
                  Expanded(child: Text(tr('Services'), style: text.titleMedium?.copyWith(fontWeight: FontWeight.w700))),
                  TextButton(
                    onPressed: () => Navigator.of(context).push(
                      MaterialPageRoute<void>(builder: (_) => const ServicesScreen()),
                    ),
                    child: Text(tr('See all')),
                  ),
                ],
              ),
              const SizedBox(height: 8),
              FutureBuilder<List<ServiceCategory>>(
                future: _categories,
                builder: (context, snap) {
                  if (snap.hasError) {
                    final e = snap.error;
                    return SizedBox(
                      height: 220,
                      child: LoadError(
                        message: e is ApiException ? e.message : tr('Could not load services.'),
                        onRetry: _reload,
                      ),
                    );
                  }
                  if (!snap.hasData) {
                    return const SizedBox(height: 220, child: Center(child: CircularProgressIndicator()));
                  }
                  final categories = snap.data!;
                  if (categories.isEmpty) {
                    return Padding(
                      padding: EdgeInsets.symmetric(vertical: 32),
                      child: Text(tr('No services are available yet. Please check back soon.'), textAlign: TextAlign.center),
                    );
                  }
                  return GridView.count(
                    crossAxisCount: 3,
                    shrinkWrap: true,
                    physics: const NeverScrollableScrollPhysics(),
                    mainAxisSpacing: 10,
                    crossAxisSpacing: 10,
                    childAspectRatio: 0.95,
                    children: [for (final c in categories) _CategoryTile(category: c)],
                  );
                },
              ),
              const SizedBox(height: 24),
              const _HowItWorks(),
            ],
          ),
        ),
      ),
    );
  }
}

class _AvatarButton extends StatelessWidget {
  const _AvatarButton({required this.name, required this.onPressed});

  final String? name;
  final VoidCallback onPressed;

  @override
  Widget build(BuildContext context) {
    final parts = (name ?? '').trim().split(RegExp(r'\s+')).where((p) => p.isNotEmpty).toList();
    final initials = parts.take(2).map((p) => p[0].toUpperCase()).join();
    return Tooltip(
      message: tr('Account'),
      child: Semantics(
        button: true,
        label: tr('Account'),
        excludeSemantics: true,
        child: InkWell(
          onTap: onPressed,
          customBorder: const CircleBorder(),
          child: CircleAvatar(
            radius: 22,
            backgroundColor: NakColors.navy,
            foregroundColor: Colors.white,
            child: initials.isEmpty
                ? const Icon(Icons.person_outline)
                : Text(initials, style: const TextStyle(fontWeight: FontWeight.w700)),
          ),
        ),
      ),
    );
  }
}

class _CategoryTile extends StatelessWidget {
  const _CategoryTile({required this.category});

  final ServiceCategory category;

  @override
  Widget build(BuildContext context) {
    return Card(
      clipBehavior: Clip.antiAlias,
      child: InkWell(
        onTap: () => Navigator.of(context).push(
          MaterialPageRoute<void>(builder: (_) => CategoryScreen(category: category)),
        ),
        child: Padding(
          padding: const EdgeInsets.symmetric(horizontal: 6, vertical: 12),
          child: Column(
            mainAxisAlignment: MainAxisAlignment.center,
            children: [
              Container(
                width: 44,
                height: 44,
                decoration: BoxDecoration(color: NakColors.primaryTint, borderRadius: BorderRadius.circular(12)),
                child: Icon(categoryIcon(category.icon), color: NakColors.primary),
              ),
              const SizedBox(height: 8),
              Text(
                category.name,
                textAlign: TextAlign.center,
                maxLines: 2,
                overflow: TextOverflow.ellipsis,
                style: const TextStyle(fontSize: 13, fontWeight: FontWeight.w600),
              ),
            ],
          ),
        ),
      ),
    );
  }
}

class _HowItWorks extends StatelessWidget {
  const _HowItWorks();

  static List<(String, String)> get _steps => [
        (tr('Book'), tr('Tell us what you need and when.')),
        (tr('Get a quotation'), tr('A verified supplier sends a clear price.')),
        (tr('Pay in the app'), tr("FPX or Touch 'n Go, no cash. The supplier is paid only after the job is done.")),
      ];

  @override
  Widget build(BuildContext context) {
    return Card(
      child: Padding(
        padding: const EdgeInsets.all(16),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Text(tr('How NAKservis! works'), style: TextStyle(fontSize: 15, fontWeight: FontWeight.w700)),
            const SizedBox(height: 12),
            for (final (i, (title, body)) in _steps.indexed)
              Padding(
                padding: const EdgeInsets.only(bottom: 10),
                child: Row(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Container(
                      width: 26,
                      height: 26,
                      alignment: Alignment.center,
                      decoration: const BoxDecoration(color: NakColors.amberTint, shape: BoxShape.circle),
                      child: Text(
                        '${i + 1}',
                        style: const TextStyle(color: NakColors.amberText, fontSize: 13, fontWeight: FontWeight.w700),
                      ),
                    ),
                    const SizedBox(width: 12),
                    Expanded(
                      child: Text.rich(
                        TextSpan(children: [
                          TextSpan(text: '$title ', style: const TextStyle(fontWeight: FontWeight.w700, color: NakColors.navy)),
                          TextSpan(text: body),
                        ]),
                        style: const TextStyle(fontSize: 13, height: 1.45, color: NakColors.body),
                      ),
                    ),
                  ],
                ),
              ),
          ],
        ),
      ),
    );
  }
}
