import 'package:flutter/cupertino.dart';
import 'package:flutter/material.dart';

/// 小金库的配色：奶油底 + 深海军蓝 + 低饱和珊瑚红。
/// 没有高对比的刺眼颜色，也没有“金融 App”那种冷冰冰的蓝紫色。
abstract final class AppColors {
  static const bg = Color(0xFFF7F3EC);
  static const surface = Color(0xFFFFFDF8);
  static const surfaceAlt = Color(0xFFF1EBE0);

  static const navy = Color(0xFF0F1923);
  static const navy2 = Color(0xFF1B2B36);

  static const ink = Color(0xFF1F2A30);
  static const inkSoft = Color(0xFF5D696F);
  static const hint = Color(0xFF98A2A6);
  static const line = Color(0xFFEDE4D6);

  static const coral = Color(0xFFDF5A66);
  static const coralInk = Color(0xFFB84551);
  static const coralSoft = Color(0xFFFBE7E7);

  static const mint = Color(0xFF7CB3A0);
  static const mintInk = Color(0xFF3F7564);
  static const mintSoft = Color(0xFFE4F1EB);

  static const amber = Color(0xFFE0A45E);
  static const amberInk = Color(0xFF96621F);
  static const amberSoft = Color(0xFFFBF0DC);

  static const blue = Color(0xFF779FC2);
  static const blueInk = Color(0xFF416C8D);
  static const blueSoft = Color(0xFFE7F0F7);

  static const lavender = Color(0xFF9A8FC4);
  static const lavenderInk = Color(0xFF645990);
  static const lavenderSoft = Color(0xFFEFEBF8);

  static const pink = Color(0xFFD98CA0);
  static const pinkInk = Color(0xFFA45167);
  static const pinkSoft = Color(0xFFFBEBEF);

  static const grey = Color(0xFF8D989E);
  static const greySoft = Color(0xFFF0F1F0);
}

/// iOS 风格的回弹滚动：越界后像橡皮筋一样弹回来，而不是安卓的拉伸辉光。
class LiquidScrollBehavior extends MaterialScrollBehavior {
  const LiquidScrollBehavior();

  @override
  ScrollPhysics getScrollPhysics(BuildContext context) {
    return const BouncingScrollPhysics(parent: AlwaysScrollableScrollPhysics());
  }

  @override
  Widget buildOverscrollIndicator(
    BuildContext context,
    Widget child,
    ScrollableDetails details,
  ) {
    return child;
  }
}

ThemeData buildAppTheme() {
  final scheme =
      ColorScheme.fromSeed(
        seedColor: AppColors.coral,
        brightness: Brightness.light,
      ).copyWith(
        primary: AppColors.coral,
        onPrimary: Colors.white,
        secondary: AppColors.mint,
        onSecondary: AppColors.navy,
        surface: AppColors.surface,
        onSurface: AppColors.ink,
        error: AppColors.coralInk,
        onError: Colors.white,
        outline: AppColors.line,
        outlineVariant: AppColors.line,
      );

  const textTheme = TextTheme(
    displaySmall: TextStyle(
      fontSize: 36,
      fontWeight: FontWeight.w800,
      color: AppColors.ink,
      height: 1.1,
    ),
    headlineMedium: TextStyle(
      fontSize: 26,
      fontWeight: FontWeight.w800,
      color: AppColors.ink,
      height: 1.2,
    ),
    headlineSmall: TextStyle(
      fontSize: 22,
      fontWeight: FontWeight.w800,
      color: AppColors.ink,
      height: 1.25,
    ),
    titleLarge: TextStyle(
      fontSize: 19,
      fontWeight: FontWeight.w800,
      color: AppColors.ink,
      height: 1.3,
    ),
    titleMedium: TextStyle(
      fontSize: 16,
      fontWeight: FontWeight.w700,
      color: AppColors.ink,
      height: 1.35,
    ),
    titleSmall: TextStyle(
      fontSize: 14,
      fontWeight: FontWeight.w700,
      color: AppColors.ink,
      height: 1.35,
    ),
    bodyLarge: TextStyle(
      fontSize: 15,
      fontWeight: FontWeight.w500,
      color: AppColors.ink,
      height: 1.55,
    ),
    bodyMedium: TextStyle(
      fontSize: 13.5,
      fontWeight: FontWeight.w500,
      color: AppColors.inkSoft,
      height: 1.55,
    ),
    bodySmall: TextStyle(
      fontSize: 12,
      fontWeight: FontWeight.w500,
      color: AppColors.inkSoft,
      height: 1.45,
    ),
    labelLarge: TextStyle(
      fontSize: 15,
      fontWeight: FontWeight.w700,
      color: AppColors.ink,
    ),
    labelMedium: TextStyle(
      fontSize: 12,
      fontWeight: FontWeight.w600,
      color: AppColors.inkSoft,
    ),
  );

  return ThemeData(
    useMaterial3: true,
    colorScheme: scheme,
    // 页面本身透明，让 main.dart 里的 GlassAmbientBackground 透出来。
    scaffoldBackgroundColor: Colors.transparent,
    textTheme: textTheme,
    // 苹果的按钮没有水波纹，改用按压缩放和透明度反馈。
    splashFactory: NoSplash.splashFactory,
    splashColor: Colors.transparent,
    highlightColor: Colors.transparent,
    visualDensity: VisualDensity.standard,
    // 页面切换也改用从右侧滑入的 iOS 曲线，而不是安卓默认的原地缩放。
    pageTransitionsTheme: const PageTransitionsTheme(
      builders: {
        TargetPlatform.android: CupertinoPageTransitionsBuilder(),
        TargetPlatform.iOS: CupertinoPageTransitionsBuilder(),
        TargetPlatform.macOS: CupertinoPageTransitionsBuilder(),
        TargetPlatform.linux: CupertinoPageTransitionsBuilder(),
        TargetPlatform.windows: CupertinoPageTransitionsBuilder(),
        TargetPlatform.fuchsia: CupertinoPageTransitionsBuilder(),
      },
    ),
    appBarTheme: const AppBarTheme(
      backgroundColor: Colors.transparent,
      surfaceTintColor: Colors.transparent,
      elevation: 0,
      scrolledUnderElevation: 0,
      centerTitle: false,
      iconTheme: IconThemeData(color: AppColors.ink, size: 24),
      titleTextStyle: TextStyle(
        fontSize: 19,
        fontWeight: FontWeight.w800,
        color: AppColors.ink,
      ),
    ),
    navigationBarTheme: NavigationBarThemeData(
      height: 74,
      elevation: 0,
      backgroundColor: AppColors.surface,
      surfaceTintColor: Colors.transparent,
      indicatorColor: AppColors.mintSoft,
      labelBehavior: NavigationDestinationLabelBehavior.alwaysShow,
      labelTextStyle: WidgetStateProperty.resolveWith((states) {
        final selected = states.contains(WidgetState.selected);
        return TextStyle(
          fontSize: 11.5,
          fontWeight: selected ? FontWeight.w800 : FontWeight.w600,
          color: selected ? AppColors.navy : AppColors.inkSoft,
        );
      }),
      iconTheme: WidgetStateProperty.resolveWith((states) {
        final selected = states.contains(WidgetState.selected);
        return IconThemeData(
          size: 24,
          color: selected ? AppColors.navy : AppColors.inkSoft,
        );
      }),
    ),
    filledButtonTheme: FilledButtonThemeData(
      style: FilledButton.styleFrom(
        minimumSize: const Size.fromHeight(54),
        backgroundColor: AppColors.coral,
        foregroundColor: Colors.white,
        disabledBackgroundColor: AppColors.surfaceAlt,
        disabledForegroundColor: AppColors.hint,
        elevation: 0,
        padding: const EdgeInsets.symmetric(horizontal: 20, vertical: 14),
        textStyle: const TextStyle(fontSize: 16, fontWeight: FontWeight.w800),
        shape: RoundedSuperellipseBorder(
          borderRadius: BorderRadius.all(Radius.circular(25)),
        ),
      ),
    ),
    outlinedButtonTheme: OutlinedButtonThemeData(
      style: OutlinedButton.styleFrom(
        minimumSize: const Size.fromHeight(52),
        foregroundColor: AppColors.ink,
        side: const BorderSide(color: AppColors.line, width: 1.2),
        padding: const EdgeInsets.symmetric(horizontal: 20, vertical: 14),
        textStyle: const TextStyle(fontSize: 15, fontWeight: FontWeight.w700),
        shape: RoundedSuperellipseBorder(
          borderRadius: BorderRadius.all(Radius.circular(24)),
        ),
      ),
    ),
    textButtonTheme: TextButtonThemeData(
      style: TextButton.styleFrom(
        foregroundColor: AppColors.coralInk,
        textStyle: const TextStyle(fontSize: 14, fontWeight: FontWeight.w700),
        padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 8),
        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(12)),
      ),
    ),
    inputDecorationTheme: InputDecorationTheme(
      filled: true,
      fillColor: const Color(0xA6FFFDF8),
      hintStyle: const TextStyle(color: AppColors.hint, fontSize: 15),
      prefixIconColor: AppColors.inkSoft,
      contentPadding: const EdgeInsets.symmetric(horizontal: 18, vertical: 17),
      border: OutlineInputBorder(
        borderRadius: BorderRadius.circular(20),
        borderSide: BorderSide.none,
      ),
      enabledBorder: OutlineInputBorder(
        borderRadius: BorderRadius.circular(20),
        borderSide: BorderSide(color: Colors.white.withValues(alpha: 0.72)),
      ),
      focusedBorder: OutlineInputBorder(
        borderRadius: BorderRadius.circular(20),
        borderSide: const BorderSide(color: AppColors.mint, width: 1.6),
      ),
    ),
    dialogTheme: DialogThemeData(
      backgroundColor: const Color(0xEDFFFDF8),
      surfaceTintColor: Colors.transparent,
      elevation: 22,
      shadowColor: AppColors.navy.withValues(alpha: 0.18),
      shape: RoundedSuperellipseBorder(
        borderRadius: const BorderRadius.all(Radius.circular(32)),
        side: BorderSide(color: Colors.white.withValues(alpha: 0.78)),
      ),
      titleTextStyle: const TextStyle(
        fontSize: 20,
        fontWeight: FontWeight.w800,
        color: AppColors.ink,
      ),
      contentTextStyle: const TextStyle(
        fontSize: 14.5,
        fontWeight: FontWeight.w500,
        color: AppColors.inkSoft,
        height: 1.6,
      ),
    ),
    bottomSheetTheme: const BottomSheetThemeData(
      backgroundColor: Colors.transparent,
      surfaceTintColor: Colors.transparent,
      modalBackgroundColor: Colors.transparent,
      elevation: 0,
      modalElevation: 0,
      shape: RoundedRectangleBorder(
        borderRadius: BorderRadius.vertical(top: Radius.circular(38)),
      ),
      showDragHandle: false,
    ),
    snackBarTheme: SnackBarThemeData(
      backgroundColor: Color(0xED0F1923),
      contentTextStyle: const TextStyle(
        color: AppColors.surface,
        fontSize: 13.5,
        height: 1.4,
      ),
      behavior: SnackBarBehavior.floating,
      insetPadding: const EdgeInsets.fromLTRB(16, 0, 16, 16),
      shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(20)),
      elevation: 0,
    ),
    dividerTheme: const DividerThemeData(
      color: AppColors.line,
      thickness: 1,
      space: 1,
    ),
    iconTheme: const IconThemeData(color: AppColors.ink),
    listTileTheme: const ListTileThemeData(
      iconColor: AppColors.inkSoft,
      textColor: AppColors.ink,
      contentPadding: EdgeInsets.symmetric(horizontal: 18, vertical: 2),
    ),
    chipTheme: ChipThemeData(
      backgroundColor: AppColors.surfaceAlt,
      selectedColor: AppColors.mintSoft,
      side: BorderSide.none,
      shape: const StadiumBorder(),
      labelStyle: const TextStyle(
        fontSize: 13,
        fontWeight: FontWeight.w600,
        color: AppColors.ink,
      ),
      padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 6),
    ),
    progressIndicatorTheme: const ProgressIndicatorThemeData(
      color: AppColors.coral,
    ),
    switchTheme: SwitchThemeData(
      thumbColor: WidgetStateProperty.resolveWith((states) {
        return states.contains(WidgetState.selected)
            ? AppColors.surface
            : AppColors.surface;
      }),
      trackColor: WidgetStateProperty.resolveWith((states) {
        return states.contains(WidgetState.selected)
            ? AppColors.mint
            : AppColors.surfaceAlt;
      }),
      trackOutlineColor: const WidgetStatePropertyAll(AppColors.line),
    ),
  );
}
