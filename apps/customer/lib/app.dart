import 'package:material_ui/material_ui.dart';
import 'package:nakservis_core/nakservis_core.dart';

import 'customer_api.dart';
import 'i18n_ms.dart';
import 'screens/home_screen.dart';
import 'screens/profile_screen.dart';
import 'screens/welcome_screen.dart';

/// Everything the screens need from outside: the session and the API wrappers.
class AppServices {
  AppServices({
    required this.session,
    required this.catalogue,
    required this.customer,
    required this.bookings,
    required this.notifications,
  });

  factory AppServices.live(ApiClient api, Session session) => AppServices(
        session: session,
        catalogue: CatalogueApi(api),
        customer: CustomerApi(api),
        bookings: BookingApi(api),
        notifications: NotificationsApi(api),
      );

  final Session session;
  final CatalogueApi catalogue;
  final CustomerApi customer;
  final BookingApi bookings;
  final NotificationsApi notifications;

  static AppServices of(BuildContext context) =>
      context.getInheritedWidgetOfExactType<_AppServicesScope>()!.services;
}

class _AppServicesScope extends InheritedWidget {
  const _AppServicesScope({required this.services, required super.child});

  final AppServices services;

  @override
  bool updateShouldNotify(_AppServicesScope old) => services != old.services;
}

class CustomerApp extends StatefulWidget {
  const CustomerApp({super.key, required this.services, this.googleFonts = true});

  final AppServices services;
  final bool googleFonts;

  @override
  State<CustomerApp> createState() => _CustomerAppState();
}

class _CustomerAppState extends State<CustomerApp> {
  AppServices get services => widget.services;

  @override
  void initState() {
    super.initState();
    registerTranslations(msCustomer);
    services.session.addListener(_followProfileLanguage);
    _followProfileLanguage();
  }

  @override
  void dispose() {
    services.session.removeListener(_followProfileLanguage);
    super.dispose();
  }

  /// Signed in: the language chosen in the profile. Signed out: whatever was last used (Bahasa Melayu at first).
  void _followProfileLanguage() {
    final profile = services.session.user?.customerProfile;
    // A new customer's profile is not saved yet: keep the language they picked on the welcome screen.
    if (profile != null && profile.isComplete) setAppLanguage(profile.preferredLanguage);
  }

  @override
  Widget build(BuildContext context) {
    return _AppServicesScope(
      services: services,
      child: SessionScope(
        session: services.session,
        child: LanguageBuilder(
          builder: (context, _) => MaterialApp(
          title: 'NAKservis!',
          debugShowCheckedModeBanner: false,
          theme: nakTheme(googleFonts: widget.googleFonts),
          home: const RootGate(),
        ),
        ),
      ),
    );
  }
}

/// Picks the first screen from the sign-in state.
class RootGate extends StatelessWidget {
  const RootGate({super.key});

  @override
  Widget build(BuildContext context) {
    final session = SessionScope.of(context);
    return switch (session.status) {
      SessionStatus.restoring => const _Splash(),
      SessionStatus.unreachable => Scaffold(
          body: LoadError(
            message: tr("Can't reach NAKservis. Check your internet connection."),
            onRetry: session.restore,
          ),
        ),
      SessionStatus.signedOut => const WelcomeScreen(),
      SessionStatus.signedIn => (session.user?.customerProfile?.isComplete ?? false)
          ? const HomeScreen()
          : const ProfileScreen(setup: true),
    };
  }
}

class _Splash extends StatelessWidget {
  const _Splash();

  @override
  Widget build(BuildContext context) {
    return const Scaffold(
      body: Center(
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [NakLogo(size: 34), SizedBox(height: 24), CircularProgressIndicator()],
        ),
      ),
    );
  }
}
