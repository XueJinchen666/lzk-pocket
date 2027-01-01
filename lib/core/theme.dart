import 'package:flutter/material.dart';

/// 全局调色板。浅色时是纯白底黑字；深色时自动切换为深灰底浅色字。
/// 颜色通过 getter 暴露，主题切换时由 PocketApp 触发整棵树重建。
abstract final class AppColors {
  static bool _dark = false;

  static void useDark(bool value) => _dark = value;

  static bool get isDark => _dark;

  static Color get bg =>
      _dark ? const Color(0xFF0E0F10) : const Color(0xFFFFFFFF);
  static Color get surface =>
      _dark ? const Color(0xFF1A1B1D) : const Color(0xFFFFFFFF);
  static Color get surfaceAlt =>
      _dark ? const Color(0xFF26282B) : const Color(0xFFF3F3F3);

  static Color get ink =>
      _dark ? const Color(0xFFF2F2F0) : const Color(0xFF111111);
  static Color get inkSoft =>
      _dark ? const Color(0xFFB9B9B6) : const Color(0xFF555555);
  static Color get hint =>
      _dark ? const Color(0xFF8F8F8C) : const Color(0xFF929292);
  static Color get line =>
      _dark ? const Color(0xFF2E3134) : const Color(0xFFE4E4E4);

  static Color get primary =>
      _dark ? const Color(0xFFF2F2F0) : const Color(0xFF111111);
  static Color get primaryDark =>
      _dark ? const Color(0xFFD8D8D5) : const Color(0xFF000000);
  static Color get primarySoft =>
      _dark ? const Color(0xFF2B2E31) : const Color(0xFFF0F0F0);

  static Color get green =>
      _dark ? const Color(0xFF7FCDB0) : const Color(0xFF3F8F6F);
  static Color get greenSoft =>
      _dark ? const Color(0xFF1D332B) : const Color(0xFFE6F2EC);
  static Color get red =>
      _dark ? const Color(0xFFF49B9B) : const Color(0xFFD06060);
  static Color get redSoft =>
      _dark ? const Color(0xFF382323) : const Color(0xFFFBEDEC);
  static Color get amber =>
      _dark ? const Color(0xFFF0BF7B) : const Color(0xFFD89A4A);
  static Color get amberSoft =>
      _dark ? const Color(0xFF3A2E1F) : const Color(0xFFFBF2E4);
  static Color get blue =>
      _dark ? const Color(0xFF8FB4E8) : const Color(0xFF5A82B8);
  static Color get blueSoft =>
      _dark ? const Color(0xFF1F2A3A) : const Color(0xFFEBF0F8);
  static Color get indigo =>
      _dark ? const Color(0xFF98A9E0) : const Color(0xFF5F76B0);
  static Color get indigoSoft =>
      _dark ? const Color(0xFF232A3B) : const Color(0xFFEAEEF7);
  static Color get purple =>
      _dark ? const Color(0xFFB6A5E2) : const Color(0xFF8573B5);
  static Color get purpleSoft =>
      _dark ? const Color(0xFF2C2639) : const Color(0xFFF0EDF7);
  static Color get orange =>
      _dark ? const Color(0xFFE8AE7A) : const Color(0xFFD08C54);
  static Color get orangeSoft =>
      _dark ? const Color(0xFF3A2C20) : const Color(0xFFFAF0E7);
  static Color get teal =>
      _dark ? const Color(0xFF84C9C5) : const Color(0xFF4C9C98);
  static Color get tealSoft =>
      _dark ? const Color(0xFF1C3231) : const Color(0xFFE7F3F2);
  static Color get pink =>
      _dark ? const Color(0xFFE3A6BC) : const Color(0xFFC77C96);
  static Color get pinkSoft =>
      _dark ? const Color(0xFF39262D) : const Color(0xFFF9EEF2);
  static Color get grey =>
      _dark ? const Color(0xFFA5ADA8) : const Color(0xFF8B9590);
  static Color get greySoft =>
      _dark ? const Color(0xFF2A2D2B) : const Color(0xFFF0F2F0);
}

/// 构建浅色 / 深色主题。
ThemeData buildAppTheme({
  int themeSeed = 0,
  String fontFamily = 'system',
  bool dark = false,
}) {
  AppColors.useDark(dark);
  final accent = themeSeed == 0 ? AppColors.primary : Color(themeSeed);
  final onAccent = themeSeed == 0
      ? (dark ? Colors.black : Colors.white)
      : ThemeData.estimateBrightnessForColor(accent) == Brightness.dark
      ? Colors.white
      : Colors.black;
  final scheme =
      ColorScheme.fromSeed(
        seedColor: accent,
        brightness: dark ? Brightness.dark : Brightness.light,
      ).copyWith(
        primary: accent,
        onPrimary: onAccent,
        secondary: accent,
        onSecondary: onAccent,
        surface: AppColors.surface,
        onSurface: AppColors.ink,
        error: AppColors.red,
        outline: AppColors.line,
        outlineVariant: AppColors.line,
      );

  final textTheme = TextTheme(
    displaySmall: TextStyle(
      fontSize: 32,
      fontWeight: FontWeight.w700,
      color: AppColors.ink,
      height: 1.15,
    ),
    headlineMedium: TextStyle(
      fontSize: 24,
      fontWeight: FontWeight.w700,
      color: AppColors.ink,
      height: 1.25,
    ),
    headlineSmall: TextStyle(
      fontSize: 20,
      fontWeight: FontWeight.w700,
      color: AppColors.ink,
      height: 1.3,
    ),
    titleLarge: TextStyle(
      fontSize: 18,
      fontWeight: FontWeight.w700,
      color: AppColors.ink,
      height: 1.3,
    ),
    titleMedium: TextStyle(
      fontSize: 16,
      fontWeight: FontWeight.w600,
      color: AppColors.ink,
      height: 1.35,
    ),
    titleSmall: TextStyle(
      fontSize: 14,
      fontWeight: FontWeight.w600,
      color: AppColors.ink,
      height: 1.35,
    ),
    bodyLarge: TextStyle(
      fontSize: 15,
      fontWeight: FontWeight.w400,
      color: AppColors.ink,
      height: 1.55,
    ),
    bodyMedium: TextStyle(
      fontSize: 14,
      fontWeight: FontWeight.w400,
      color: AppColors.inkSoft,
      height: 1.5,
    ),
    bodySmall: TextStyle(
      fontSize: 12.5,
      fontWeight: FontWeight.w400,
      color: AppColors.inkSoft,
      height: 1.45,
    ),
    labelLarge: TextStyle(
      fontSize: 15,
      fontWeight: FontWeight.w600,
      color: AppColors.ink,
    ),
    labelMedium: TextStyle(
      fontSize: 12.5,
      fontWeight: FontWeight.w500,
      color: AppColors.inkSoft,
    ),
  );

  return ThemeData(
    useMaterial3: true,
    brightness: dark ? Brightness.dark : Brightness.light,
    colorScheme: scheme,
    fontFamily: fontFamily == 'system' ? null : fontFamily,
    scaffoldBackgroundColor: AppColors.bg,
    textTheme: textTheme,
    visualDensity: VisualDensity.standard,
    splashFactory: InkRipple.splashFactory,
    appBarTheme: AppBarTheme(
      backgroundColor: AppColors.bg,
      surfaceTintColor: Colors.transparent,
      elevation: 0,
      scrolledUnderElevation: 0,
      centerTitle: true,
      iconTheme: IconThemeData(color: AppColors.ink, size: 24),
      titleTextStyle: TextStyle(
        fontSize: 18,
        fontWeight: FontWeight.w600,
        color: AppColors.ink,
      ),
    ),
    cardTheme: CardThemeData(
      color: AppColors.surface,
      surfaceTintColor: Colors.transparent,
      elevation: 0,
      margin: EdgeInsets.zero,
      shape: RoundedRectangleBorder(
        borderRadius: BorderRadius.circular(18),
        side: BorderSide(color: AppColors.line, width: 1),
      ),
    ),
    filledButtonTheme: FilledButtonThemeData(
      style: FilledButton.styleFrom(
        minimumSize: const Size.fromHeight(52),
        backgroundColor: accent,
        foregroundColor: onAccent,
        disabledBackgroundColor: AppColors.surfaceAlt,
        disabledForegroundColor: AppColors.hint,
        elevation: 0,
        padding: const EdgeInsets.symmetric(horizontal: 20, vertical: 14),
        textStyle: const TextStyle(fontSize: 16, fontWeight: FontWeight.w600),
        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(14)),
      ),
    ),
    outlinedButtonTheme: OutlinedButtonThemeData(
      style: OutlinedButton.styleFrom(
        minimumSize: const Size.fromHeight(50),
        foregroundColor: AppColors.ink,
        side: BorderSide(color: AppColors.line, width: 1),
        padding: const EdgeInsets.symmetric(horizontal: 20, vertical: 14),
        textStyle: const TextStyle(fontSize: 15, fontWeight: FontWeight.w500),
        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(14)),
      ),
    ),
    textButtonTheme: TextButtonThemeData(
      style: TextButton.styleFrom(
        foregroundColor: accent == AppColors.primary && dark
            ? AppColors.ink
            : accent,
        textStyle: const TextStyle(fontSize: 14, fontWeight: FontWeight.w600),
        padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 8),
        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(10)),
      ),
    ),
    inputDecorationTheme: InputDecorationTheme(
      filled: true,
      fillColor: AppColors.surface,
      hintStyle: TextStyle(color: AppColors.hint, fontSize: 14),
      prefixIconColor: AppColors.inkSoft,
      contentPadding: const EdgeInsets.symmetric(horizontal: 14, vertical: 15),
      border: OutlineInputBorder(
        borderRadius: BorderRadius.circular(14),
        borderSide: BorderSide(color: AppColors.line),
      ),
      enabledBorder: OutlineInputBorder(
        borderRadius: BorderRadius.circular(14),
        borderSide: BorderSide(color: AppColors.line),
      ),
      focusedBorder: OutlineInputBorder(
        borderRadius: BorderRadius.circular(14),
        borderSide: BorderSide(color: accent, width: 1.5),
      ),
    ),
    dialogTheme: DialogThemeData(
      backgroundColor: AppColors.surface,
      surfaceTintColor: Colors.transparent,
      elevation: 4,
      shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(20)),
      titleTextStyle: TextStyle(
        fontSize: 18,
        fontWeight: FontWeight.w600,
        color: AppColors.ink,
      ),
      contentTextStyle: TextStyle(
        fontSize: 14.5,
        color: AppColors.inkSoft,
        height: 1.6,
      ),
    ),
    bottomSheetTheme: BottomSheetThemeData(
      backgroundColor: AppColors.surface,
      surfaceTintColor: Colors.transparent,
      modalBackgroundColor: AppColors.surface,
      elevation: 0,
      modalElevation: 0,
      showDragHandle: false,
      shape: const RoundedRectangleBorder(
        borderRadius: BorderRadius.vertical(top: Radius.circular(24)),
      ),
    ),
    snackBarTheme: SnackBarThemeData(
      backgroundColor: AppColors.ink,
      contentTextStyle: TextStyle(
        color: AppColors.bg,
        fontSize: 13.5,
        height: 1.4,
      ),
      behavior: SnackBarBehavior.floating,
      insetPadding: const EdgeInsets.fromLTRB(16, 0, 16, 80),
      shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(12)),
      elevation: 0,
    ),
    dividerTheme: DividerThemeData(
      color: AppColors.line,
      thickness: 1,
      space: 1,
    ),
    iconTheme: IconThemeData(color: AppColors.ink),
    listTileTheme: ListTileThemeData(
      iconColor: AppColors.inkSoft,
      textColor: AppColors.ink,
      contentPadding: const EdgeInsets.symmetric(horizontal: 14, vertical: 2),
    ),
    progressIndicatorTheme: ProgressIndicatorThemeData(color: accent),
    switchTheme: SwitchThemeData(
      thumbColor: WidgetStateProperty.resolveWith(
        (states) => AppColors.surface,
      ),
      trackColor: WidgetStateProperty.resolveWith(
        (states) => states.contains(WidgetState.selected)
            ? accent
            : (dark ? const Color(0xFF4A4D50) : const Color(0xFFD9DED8)),
      ),
      trackOutlineColor: const WidgetStatePropertyAll(Colors.transparent),
    ),
  );
}
