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

ThemeData buildAppTheme() {
  const colorScheme = ColorScheme.light(
    primary: AppColors.primaryAccent,
    onPrimary: Colors.white,
    secondary: AppColors.primaryAccent,
    onSecondary: Colors.white,
    surface: AppColors.cardBackground,
    onSurface: AppColors.titleText,
    surfaceContainerHighest: AppColors.pageBackground,
    onSurfaceVariant: AppColors.subtitleText,
    outline: AppColors.cardBorder,
    outlineVariant: AppColors.cardBorder,
    error: AppColors.error,
    onError: Colors.white,
  );

  const subtitleStyle = TextStyle(
    color: AppColors.subtitleText,
    fontWeight: FontWeight.w600,
  );

  return ThemeData(
    useMaterial3: true,
    colorScheme: colorScheme,
    scaffoldBackgroundColor: AppColors.pageBackground,
    fontFamily: 'Roboto',

    textTheme: const TextTheme(
      titleLarge: TextStyle(
          fontSize: 22, height: 1.3, color: AppColors.titleText, fontWeight: FontWeight.w900),
      titleMedium: TextStyle(
          fontSize: 18, height: 1.3, color: AppColors.titleText, fontWeight: FontWeight.w900),
      titleSmall: TextStyle(
          fontSize: 15, color: AppColors.titleText, fontWeight: FontWeight.w700),
      bodyLarge: TextStyle(fontSize: 15, color: AppColors.titleText, fontWeight: FontWeight.w700),
      bodyMedium: TextStyle(fontSize: 14, color: AppColors.subtitleText, fontWeight: FontWeight.w500),
      labelLarge: subtitleStyle,
      labelMedium: TextStyle(fontSize: 12, color: AppColors.subtitleText, fontWeight: FontWeight.w600),
      labelSmall: TextStyle(fontSize: 11, color: AppColors.subtitleText, fontWeight: FontWeight.w600),
    ),

    appBarTheme: const AppBarTheme(
      backgroundColor: AppColors.cardBackground,
      foregroundColor: AppColors.titleText,
      surfaceTintColor: Colors.transparent,
      elevation: 0,
      scrolledUnderElevation: 0,
      centerTitle: true,
      titleTextStyle: TextStyle(
        color: AppColors.titleText,
        fontSize: 18,
        fontWeight: FontWeight.w900,
      ),
      shape: Border(bottom: BorderSide(color: AppColors.cardBorder)),
    ),

    cardTheme: CardThemeData(
      elevation: 0,
      color: AppColors.cardBackground,
      surfaceTintColor: Colors.transparent,
      shape: RoundedRectangleBorder(
        borderRadius: BorderRadius.circular(cardRadius),
        side: const BorderSide(color: AppColors.cardBorder),
      ),
      margin: EdgeInsets.zero,
    ),

    filledButtonTheme: FilledButtonThemeData(
      style: FilledButton.styleFrom(
        backgroundColor: AppColors.primaryAccent,
        foregroundColor: Colors.white,
        disabledBackgroundColor: AppColors.primaryAccent.withValues(alpha: 0.4),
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
        foregroundColor: AppColors.primaryAccent,
        minimumSize: const Size(0, 52),
        padding: const EdgeInsets.symmetric(horizontal: spacingLg),
        shape: RoundedRectangleBorder(
          borderRadius: BorderRadius.circular(controlRadius),
        ),
        side: const BorderSide(color: AppColors.cardBorder, width: 1.5),
        textStyle: const TextStyle(fontSize: 15, fontWeight: FontWeight.w800),
      ),
    ),

    textButtonTheme: TextButtonThemeData(
      style: TextButton.styleFrom(
        foregroundColor: AppColors.primaryAccent,
        minimumSize: const Size(0, 44),
        shape: RoundedRectangleBorder(
          borderRadius: BorderRadius.circular(controlRadius),
        ),
        textStyle: const TextStyle(fontWeight: FontWeight.w700),
      ),
    ),

    inputDecorationTheme: InputDecorationTheme(
      filled: true,
      fillColor: AppColors.pageBackground,
      contentPadding: const EdgeInsets.symmetric(
        horizontal: spacingMd,
        vertical: spacingMd,
      ),
      hintStyle: const TextStyle(color: AppColors.subtitleText, fontWeight: FontWeight.w500),
      labelStyle: const TextStyle(color: AppColors.subtitleText, fontWeight: FontWeight.w600),
      helperStyle: const TextStyle(color: AppColors.subtitleText, fontSize: 12),
      border: OutlineInputBorder(
        borderRadius: BorderRadius.circular(controlRadius),
        borderSide: const BorderSide(color: AppColors.cardBorder),
      ),
      enabledBorder: OutlineInputBorder(
        borderRadius: BorderRadius.circular(controlRadius),
        borderSide: const BorderSide(color: AppColors.cardBorder),
      ),
      focusedBorder: OutlineInputBorder(
        borderRadius: BorderRadius.circular(controlRadius),
        borderSide: const BorderSide(color: AppColors.primaryAccent, width: 2),
      ),
      errorBorder: OutlineInputBorder(
        borderRadius: BorderRadius.circular(controlRadius),
        borderSide: const BorderSide(color: AppColors.error, width: 1.5),
      ),
    ),

    chipTheme: ChipThemeData(
      shape: RoundedRectangleBorder(
        borderRadius: BorderRadius.circular(controlRadius),
        side: const BorderSide(color: AppColors.cardBorder),
      ),
      labelStyle: const TextStyle(color: AppColors.titleText, fontWeight: FontWeight.w700),
      secondaryLabelStyle: const TextStyle(color: Colors.white, fontWeight: FontWeight.w700),
      backgroundColor: AppColors.cardBackground,
      selectedColor: AppColors.primaryAccent,
      checkmarkColor: Colors.white,
      padding: const EdgeInsets.symmetric(horizontal: spacingMd, vertical: 10),
    ),

    segmentedButtonTheme: SegmentedButtonThemeData(
      style: ButtonStyle(
        minimumSize: const WidgetStatePropertyAll(Size(0, 48)),
        shape: WidgetStatePropertyAll(RoundedRectangleBorder(
          borderRadius: BorderRadius.circular(controlRadius),
        )),
        side: const WidgetStatePropertyAll(BorderSide(color: AppColors.cardBorder)),
        backgroundColor: WidgetStateProperty.resolveWith((states) =>
            states.contains(WidgetState.selected)
                ? AppColors.primaryAccent
                : AppColors.cardBackground),
        foregroundColor: WidgetStateProperty.resolveWith((states) =>
            states.contains(WidgetState.selected) ? Colors.white : AppColors.titleText),
      ),
    ),

    navigationBarTheme: NavigationBarThemeData(
      backgroundColor: AppColors.cardBackground,
      surfaceTintColor: Colors.transparent,
      elevation: 0,
      height: 68,
      indicatorColor: AppColors.primaryAccent.withValues(alpha: 0.12),
      iconTheme: WidgetStateProperty.resolveWith((states) => IconThemeData(
            color: states.contains(WidgetState.selected)
                ? AppColors.primaryAccent
                : AppColors.subtitleText,
          )),
      labelTextStyle: WidgetStateProperty.resolveWith((states) {
        final selected = states.contains(WidgetState.selected);
        return TextStyle(
          fontSize: 12,
          fontWeight: selected ? FontWeight.w800 : FontWeight.w600,
          color: selected ? AppColors.primaryAccent : AppColors.subtitleText,
        );
      }),
    ),

    dividerTheme: const DividerThemeData(
      color: AppColors.cardBorder,
      space: 1,
    ),

    listTileTheme: ListTileThemeData(
      shape: RoundedRectangleBorder(
        borderRadius: BorderRadius.circular(controlRadius),
      ),
      titleTextStyle: const TextStyle(
        color: AppColors.titleText,
        fontWeight: FontWeight.w800,
        fontSize: 15,
      ),
      subtitleTextStyle: const TextStyle(
        color: AppColors.subtitleText,
        fontWeight: FontWeight.w600,
        fontSize: 12,
      ),
      contentPadding: const EdgeInsets.symmetric(
        horizontal: spacingMd,
        vertical: spacingXs,
      ),
    ),

    bottomSheetTheme: const BottomSheetThemeData(
      backgroundColor: AppColors.cardBackground,
      surfaceTintColor: Colors.transparent,
      shape: RoundedRectangleBorder(
        borderRadius: BorderRadius.vertical(top: Radius.circular(sheetRadius)),
      ),
    ),
  );
}
