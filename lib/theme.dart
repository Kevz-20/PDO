import 'package:flutter/material.dart';

/// Design tokens shared with EMPOWER (the main inventory app in this
/// product family) so the PDO app reads as the same product, not an
/// unrelated companion tool. Hex values are the source of truth — do
/// not derive these from a Material seed color, since that would drift
/// from EMPOWER's exact palette.
abstract final class AppColors {
  static const pageBackground = Color(0xFFF0F4FF);
  static const cardBackground = Color(0xFFFFFFFF);
  static const cardBorder = Color(0xFFCDD5EE);

  static const titleText = Color(0xFF1B3A7A);
  static const subtitleText = Color(0xFF5B6D96);

  static const primaryAccent = Color(0xFF2D5BE3);

  static const heroGradientStart = Color(0xFF1A3584);
  static const heroGradientEnd = Color(0xFF4B8AF0);

  static const success = Color(0xFF1D9E75);
  static const warningBackground = Color(0xFFFFF3E0);
  static const warningBorder = Color(0xFFFFB74D);
  static const warningText = Color(0xFFE65100);
  static const error = Color(0xFFD84040);

  static const cardShadow = Color(0x14000000); // ~8% opacity black
}

const spacingXs = 4.0;
const spacingSm = 8.0;
const spacingMd = 16.0;
const spacingLg = 24.0;
const spacingXl = 32.0;

const cardRadius = 20.0;
const controlRadius = 14.0;
const sheetRadius = 24.0;

const List<BoxShadow> cardShadow = [
  BoxShadow(color: AppColors.cardShadow, blurRadius: 20, offset: Offset(0, 6)),
];

BoxDecoration appCardDecoration({double radius = cardRadius}) => BoxDecoration(
      color: AppColors.cardBackground,
      borderRadius: BorderRadius.circular(radius),
      border: Border.all(color: AppColors.cardBorder),
      boxShadow: cardShadow,
    );

/// The tokens every screen actually paints with. Material's [ColorScheme]
/// doesn't have slots for "sunken input surface" or "success accent that
/// still reads on a filled button", so those live here instead, resolved
/// per-screen via `Theme.of(context).extension<AppPalette>()!`. Registered
/// on both [buildLightTheme] and [buildDarkTheme] so switching [ThemeMode]
/// repaints every screen that reads from it.
@immutable
class AppPalette extends ThemeExtension<AppPalette> {
  const AppPalette({
    required this.scaffold,
    required this.panel,
    required this.surfaceSunken,
    required this.border,
    required this.textPrimary,
    required this.textMuted,
    required this.accent,
    required this.onAccent,
    required this.accentGreen,
    required this.onAccentGreen,
    required this.accentAmber,
    required this.onAccentAmber,
    required this.danger,
  });

  final Color scaffold;
  final Color panel;
  final Color surfaceSunken;
  final Color border;
  final Color textPrimary;
  final Color textMuted;
  final Color accent;
  final Color onAccent;
  final Color accentGreen;
  final Color onAccentGreen;
  final Color accentAmber;
  final Color onAccentAmber;
  final Color danger;

  static const dark = AppPalette(
    scaffold: Color(0xFF0a0e16),
    panel: Color(0xFF131a29),
    surfaceSunken: Color(0xFF0d1220),
    border: Color(0xFF232e46),
    textPrimary: Color(0xFFEAEDF5),
    textMuted: Color(0xFF8a93ac),
    accent: Color(0xFF4fe0c8),
    onAccent: Color(0xFF0a0e16),
    accentGreen: Color(0xFF4fd88a),
    onAccentGreen: Color(0xFF0a0e16),
    accentAmber: Color(0xFFf5a93f),
    onAccentAmber: Color(0xFF0a0e16),
    danger: Color(0xFFff6b6b),
  );

  static const light = AppPalette(
    scaffold: Color(0xFFF4F6FB),
    panel: Color(0xFFFFFFFF),
    surfaceSunken: Color(0xFFEEF1F9),
    border: Color(0xFFDCE1F0),
    textPrimary: Color(0xFF1A2138),
    textMuted: Color(0xFF6B7490),
    accent: Color(0xFF0BAF95),
    onAccent: Color(0xFFFFFFFF),
    accentGreen: Color(0xFF12915E),
    onAccentGreen: Color(0xFFFFFFFF),
    accentAmber: Color(0xFFB5720C),
    onAccentAmber: Color(0xFFFFFFFF),
    danger: Color(0xFFD6373B),
  );

  @override
  AppPalette copyWith({
    Color? scaffold,
    Color? panel,
    Color? surfaceSunken,
    Color? border,
    Color? textPrimary,
    Color? textMuted,
    Color? accent,
    Color? onAccent,
    Color? accentGreen,
    Color? onAccentGreen,
    Color? accentAmber,
    Color? onAccentAmber,
    Color? danger,
  }) {
    return AppPalette(
      scaffold: scaffold ?? this.scaffold,
      panel: panel ?? this.panel,
      surfaceSunken: surfaceSunken ?? this.surfaceSunken,
      border: border ?? this.border,
      textPrimary: textPrimary ?? this.textPrimary,
      textMuted: textMuted ?? this.textMuted,
      accent: accent ?? this.accent,
      onAccent: onAccent ?? this.onAccent,
      accentGreen: accentGreen ?? this.accentGreen,
      onAccentGreen: onAccentGreen ?? this.onAccentGreen,
      accentAmber: accentAmber ?? this.accentAmber,
      onAccentAmber: onAccentAmber ?? this.onAccentAmber,
      danger: danger ?? this.danger,
    );
  }

  @override
  AppPalette lerp(ThemeExtension<AppPalette>? other, double t) {
    if (other is! AppPalette) return this;
    return AppPalette(
      scaffold: Color.lerp(scaffold, other.scaffold, t)!,
      panel: Color.lerp(panel, other.panel, t)!,
      surfaceSunken: Color.lerp(surfaceSunken, other.surfaceSunken, t)!,
      border: Color.lerp(border, other.border, t)!,
      textPrimary: Color.lerp(textPrimary, other.textPrimary, t)!,
      textMuted: Color.lerp(textMuted, other.textMuted, t)!,
      accent: Color.lerp(accent, other.accent, t)!,
      onAccent: Color.lerp(onAccent, other.onAccent, t)!,
      accentGreen: Color.lerp(accentGreen, other.accentGreen, t)!,
      onAccentGreen: Color.lerp(onAccentGreen, other.onAccentGreen, t)!,
      accentAmber: Color.lerp(accentAmber, other.accentAmber, t)!,
      onAccentAmber: Color.lerp(onAccentAmber, other.onAccentAmber, t)!,
      danger: Color.lerp(danger, other.danger, t)!,
    );
  }
}

/// Convenience accessor: `context.palette.accent` instead of the full
/// `Theme.of(context).extension<AppPalette>()!` each time.
extension AppPaletteContext on BuildContext {
  AppPalette get palette => Theme.of(this).extension<AppPalette>()!;
}

ThemeData buildDarkTheme() => _buildTheme(AppPalette.dark);

ThemeData buildLightTheme() => _buildTheme(AppPalette.light);

ThemeData _buildTheme(AppPalette palette) {
  final brightness = palette == AppPalette.dark ? Brightness.dark : Brightness.light;

  final colorScheme = ColorScheme(
    brightness: brightness,
    primary: palette.accent,
    onPrimary: palette.onAccent,
    secondary: palette.accent,
    onSecondary: palette.onAccent,
    surface: palette.panel,
    onSurface: palette.textPrimary,
    surfaceContainerHighest: palette.scaffold,
    onSurfaceVariant: palette.textMuted,
    outline: palette.border,
    outlineVariant: palette.border,
    error: palette.danger,
    onError: palette.onAccent,
  );

  final subtitleStyle = TextStyle(
    color: palette.textMuted,
    fontWeight: FontWeight.w600,
  );

  return ThemeData(
    useMaterial3: true,
    brightness: brightness,
    colorScheme: colorScheme,
    scaffoldBackgroundColor: palette.scaffold,
    fontFamily: 'Roboto',
    extensions: [palette],

    textTheme: TextTheme(
      titleLarge: TextStyle(
          fontSize: 22, height: 1.3, color: palette.textPrimary, fontWeight: FontWeight.w900),
      titleMedium: TextStyle(
          fontSize: 18, height: 1.3, color: palette.textPrimary, fontWeight: FontWeight.w900),
      titleSmall: TextStyle(
          fontSize: 15, color: palette.textPrimary, fontWeight: FontWeight.w700),
      bodyLarge: TextStyle(fontSize: 15, color: palette.textPrimary, fontWeight: FontWeight.w700),
      bodyMedium: TextStyle(fontSize: 14, color: palette.textMuted, fontWeight: FontWeight.w500),
      labelLarge: subtitleStyle,
      labelMedium: TextStyle(fontSize: 12, color: palette.textMuted, fontWeight: FontWeight.w600),
      labelSmall: TextStyle(fontSize: 11, color: palette.textMuted, fontWeight: FontWeight.w600),
    ),

    appBarTheme: AppBarTheme(
      backgroundColor: palette.scaffold,
      foregroundColor: palette.textPrimary,
      surfaceTintColor: Colors.transparent,
      elevation: 0,
      scrolledUnderElevation: 0,
      centerTitle: true,
      titleTextStyle: TextStyle(
        color: palette.textPrimary,
        fontSize: 18,
        fontWeight: FontWeight.w600,
      ),
      iconTheme: IconThemeData(color: palette.textPrimary),
    ),

    cardTheme: CardThemeData(
      elevation: 0,
      color: palette.panel,
      surfaceTintColor: Colors.transparent,
      shape: RoundedRectangleBorder(
        borderRadius: BorderRadius.circular(cardRadius),
        side: BorderSide(color: palette.border),
      ),
      margin: EdgeInsets.zero,
    ),

    filledButtonTheme: FilledButtonThemeData(
      style: FilledButton.styleFrom(
        backgroundColor: palette.accent,
        foregroundColor: palette.onAccent,
        disabledBackgroundColor: palette.accent.withValues(alpha: 0.4),
        elevation: 0,
        minimumSize: const Size(0, 52),
        padding: const EdgeInsets.symmetric(horizontal: spacingLg),
        shape: RoundedRectangleBorder(
          borderRadius: BorderRadius.circular(controlRadius),
        ),
        textStyle: const TextStyle(fontSize: 15, fontWeight: FontWeight.w800),
      ),
    ),

    outlinedButtonTheme: OutlinedButtonThemeData(
      style: OutlinedButton.styleFrom(
        foregroundColor: palette.accent,
        minimumSize: const Size(0, 52),
        padding: const EdgeInsets.symmetric(horizontal: spacingLg),
        shape: RoundedRectangleBorder(
          borderRadius: BorderRadius.circular(controlRadius),
        ),
        side: BorderSide(color: palette.border, width: 1.5),
        textStyle: const TextStyle(fontSize: 15, fontWeight: FontWeight.w800),
      ),
    ),

    textButtonTheme: TextButtonThemeData(
      style: TextButton.styleFrom(
        foregroundColor: palette.accent,
        minimumSize: const Size(0, 44),
        shape: RoundedRectangleBorder(
          borderRadius: BorderRadius.circular(controlRadius),
        ),
        textStyle: const TextStyle(fontWeight: FontWeight.w700),
      ),
    ),

    inputDecorationTheme: InputDecorationTheme(
      filled: true,
      fillColor: palette.surfaceSunken,
      contentPadding: const EdgeInsets.symmetric(
        horizontal: spacingMd,
        vertical: spacingMd,
      ),
      hintStyle: TextStyle(color: palette.textMuted, fontWeight: FontWeight.w500),
      labelStyle: TextStyle(color: palette.textMuted, fontWeight: FontWeight.w600),
      helperStyle: TextStyle(color: palette.textMuted, fontSize: 12),
      border: OutlineInputBorder(
        borderRadius: BorderRadius.circular(controlRadius),
        borderSide: BorderSide(color: palette.border),
      ),
      enabledBorder: OutlineInputBorder(
        borderRadius: BorderRadius.circular(controlRadius),
        borderSide: BorderSide(color: palette.border),
      ),
      focusedBorder: OutlineInputBorder(
        borderRadius: BorderRadius.circular(controlRadius),
        borderSide: BorderSide(color: palette.accent, width: 2),
      ),
      errorBorder: OutlineInputBorder(
        borderRadius: BorderRadius.circular(controlRadius),
        borderSide: BorderSide(color: palette.danger, width: 1.5),
      ),
    ),

    chipTheme: ChipThemeData(
      shape: RoundedRectangleBorder(
        borderRadius: BorderRadius.circular(controlRadius),
        side: BorderSide(color: palette.border),
      ),
      labelStyle: TextStyle(color: palette.textPrimary, fontWeight: FontWeight.w700),
      secondaryLabelStyle: TextStyle(color: palette.onAccent, fontWeight: FontWeight.w700),
      backgroundColor: palette.panel,
      selectedColor: palette.accent,
      checkmarkColor: palette.onAccent,
      padding: const EdgeInsets.symmetric(horizontal: spacingMd, vertical: 10),
    ),

    segmentedButtonTheme: SegmentedButtonThemeData(
      style: ButtonStyle(
        minimumSize: const WidgetStatePropertyAll(Size(0, 48)),
        shape: WidgetStatePropertyAll(RoundedRectangleBorder(
          borderRadius: BorderRadius.circular(controlRadius),
        )),
        side: WidgetStatePropertyAll(BorderSide(color: palette.border)),
        backgroundColor: WidgetStateProperty.resolveWith((states) =>
            states.contains(WidgetState.selected) ? palette.accent : palette.panel),
        foregroundColor: WidgetStateProperty.resolveWith((states) =>
            states.contains(WidgetState.selected) ? palette.onAccent : palette.textPrimary),
      ),
    ),

    navigationBarTheme: NavigationBarThemeData(
      backgroundColor: palette.panel,
      surfaceTintColor: Colors.transparent,
      elevation: 0,
      height: 68,
      indicatorColor: palette.accent.withValues(alpha: 0.15),
      iconTheme: WidgetStateProperty.resolveWith((states) => IconThemeData(
            color: states.contains(WidgetState.selected) ? palette.accent : palette.textMuted,
          )),
      labelTextStyle: WidgetStateProperty.resolveWith((states) {
        final selected = states.contains(WidgetState.selected);
        return TextStyle(
          fontSize: 12,
          fontWeight: selected ? FontWeight.w800 : FontWeight.w600,
          color: selected ? palette.accent : palette.textMuted,
        );
      }),
    ),

    dividerTheme: DividerThemeData(
      color: palette.border,
      space: 1,
    ),

    listTileTheme: ListTileThemeData(
      shape: RoundedRectangleBorder(
        borderRadius: BorderRadius.circular(controlRadius),
      ),
      titleTextStyle: TextStyle(
        color: palette.textPrimary,
        fontWeight: FontWeight.w800,
        fontSize: 15,
      ),
      subtitleTextStyle: TextStyle(
        color: palette.textMuted,
        fontWeight: FontWeight.w600,
        fontSize: 12,
      ),
      contentPadding: const EdgeInsets.symmetric(
        horizontal: spacingMd,
        vertical: spacingXs,
      ),
    ),

    switchTheme: SwitchThemeData(
      thumbColor: WidgetStateProperty.resolveWith((states) =>
          states.contains(WidgetState.selected) ? palette.accent : palette.textMuted),
      trackColor: WidgetStateProperty.resolveWith((states) =>
          states.contains(WidgetState.selected)
              ? palette.accent.withValues(alpha: 0.4)
              : palette.border),
    ),

    bottomSheetTheme: BottomSheetThemeData(
      backgroundColor: palette.panel,
      surfaceTintColor: Colors.transparent,
      shape: const RoundedRectangleBorder(
        borderRadius: BorderRadius.vertical(top: Radius.circular(sheetRadius)),
      ),
    ),
  );
}
