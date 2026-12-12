import 'package:material_ui/material_ui.dart';
import 'package:nakservis_core/nakservis_core.dart';

import 'screens/dashboard_screen.dart';
import 'screens/welcome_screen.dart';
import 'supplier_api.dart';

/// Everything the screens need from outside.
class AppServices {
  AppServices({required this.session, required this.catalogue, required this.supplier, required this.notifications})
    : profile = SupplierProfileStore(supplier);

  factory AppServices.live(ApiClient api, Session session) => AppServices(
    session: session,
    catalogue: CatalogueApi(api),
    supplier: SupplierApi(api),
    notifications: NotificationsApi(api),
  );

  final Session session;
  final CatalogueApi catalogue;
  final SupplierApi supplier;
  final NotificationsApi notifications;
  final SupplierProfileStore profile;

  static AppServices of(BuildContext context) => context.getInheritedWidgetOfExactType<_AppServicesScope>()!.services;
}

class _AppServicesScope extends InheritedWidget {
  const _AppServicesScope({required this.services, required super.child});

  final AppServices services;

  @override
  bool updateShouldNotify(_AppServicesScope old) => services != old.services;
}

class SupplierApp extends StatelessWidget {
  const SupplierApp({super.key, required this.services, this.googleFonts = true});

  final AppServices services;
  final bool googleFonts;

  @override
  Widget build(BuildContext context) {
    return _AppServicesScope(
      services: services,
      child: SessionScope(
        session: services.session,
        child: MaterialApp(
          title: 'NAKservis! Partner',
          debugShowCheckedModeBanner: false,
          theme: nakTheme(googleFonts: googleFonts),
          home: const RootGate(),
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
      SessionStatus.restoring => const Scaffold(body: Center(child: CircularProgressIndicator())),
      SessionStatus.unreachable => Scaffold(
        body: LoadError(message: "Can't reach NAKservis. Check your internet connection.", onRetry: session.restore),
      ),
      SessionStatus.signedOut => const WelcomeScreen(),
      // Keyed by user so a new sign-in starts with a fresh dashboard.
      SessionStatus.signedIn => DashboardScreen(key: ValueKey(session.user?.id)),
    };
  }
}
