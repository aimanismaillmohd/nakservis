import 'package:google_fonts/google_fonts.dart';
import 'package:material_ui/material_ui.dart';

/// NAKservis colours, shared with the admin dashboard and the prototype.
abstract final class NakColors {
  static const primary = Color(0xFF0B7A65);
  static const primaryDark = Color(0xFF075C4C);
  static const primaryTint = Color(0xFFE6F3F0);
  static const navy = Color(0xFF0F2A3D);
  static const background = Color(0xFFF5F7F8);
  static const surface = Color(0xFFFFFFFF);
  static const border = Color(0xFFE3E7EB);
  static const inputBorder = Color(0xFFCBD3DA);
  static const muted = Color(0xFF5B6B78);
  static const body = Color(0xFF3D4F5C);
  static const amberTint = Color(0xFFFDF1D8);
  static const amberText = Color(0xFF7A4F00);
  static const error = Color(0xFFB42318);
  static const errorTint = Color(0xFFFEF3F2);
}

/// [googleFonts] loads Plus Jakarta Sans; tests turn it off to stay offline.
ThemeData nakTheme({bool googleFonts = true}) {
  final scheme = ColorScheme.fromSeed(
    seedColor: NakColors.primary,
    primary: NakColors.primary,
    onPrimary: Colors.white,
    surface: NakColors.surface,
    onSurface: NakColors.navy,
    error: NakColors.error,
  );
  final base = ThemeData(useMaterial3: true, colorScheme: scheme);
  final text = (googleFonts ? GoogleFonts.plusJakartaSansTextTheme(base.textTheme) : base.textTheme)
      .apply(bodyColor: NakColors.navy, displayColor: NakColors.navy);

  final rounded = RoundedRectangleBorder(borderRadius: BorderRadius.circular(14));
  OutlineInputBorder field(Color c, [double w = 1]) =>
      OutlineInputBorder(borderRadius: BorderRadius.circular(12), borderSide: BorderSide(color: c, width: w));

  return base.copyWith(
    scaffoldBackgroundColor: NakColors.background,
    textTheme: text,
    appBarTheme: AppBarTheme(
      backgroundColor: NakColors.surface,
      foregroundColor: NakColors.navy,
      surfaceTintColor: Colors.transparent,
      elevation: 0,
      scrolledUnderElevation: 0,
      centerTitle: false,
      titleTextStyle: text.titleMedium?.copyWith(fontWeight: FontWeight.w700, fontSize: 17),
      shape: const Border(bottom: BorderSide(color: NakColors.border)),
    ),
    filledButtonTheme: FilledButtonThemeData(
      style: FilledButton.styleFrom(
        minimumSize: const Size.fromHeight(52),
        shape: rounded,
        textStyle: text.titleMedium?.copyWith(fontWeight: FontWeight.w700),
      ),
    ),
    outlinedButtonTheme: OutlinedButtonThemeData(
      style: OutlinedButton.styleFrom(
        minimumSize: const Size.fromHeight(48),
        shape: rounded,
        foregroundColor: NakColors.navy,
        side: const BorderSide(color: NakColors.inputBorder),
        textStyle: text.titleSmall?.copyWith(fontWeight: FontWeight.w600),
      ),
    ),
    inputDecorationTheme: InputDecorationTheme(
      filled: true,
      fillColor: NakColors.surface,
      contentPadding: const EdgeInsets.symmetric(horizontal: 14, vertical: 14),
      border: field(NakColors.inputBorder),
      enabledBorder: field(NakColors.inputBorder),
      focusedBorder: field(NakColors.primary, 2),
      errorBorder: field(NakColors.error),
      focusedErrorBorder: field(NakColors.error, 2),
      hintStyle: const TextStyle(color: NakColors.muted),
    ),
    cardTheme: CardThemeData(
      color: NakColors.surface,
      elevation: 0,
      margin: EdgeInsets.zero,
      shape: RoundedRectangleBorder(
        borderRadius: BorderRadius.circular(16),
        side: const BorderSide(color: NakColors.border),
      ),
    ),
    dividerTheme: const DividerThemeData(color: NakColors.border, space: 1),
    snackBarTheme: const SnackBarThemeData(behavior: SnackBarBehavior.floating),
  );
}
