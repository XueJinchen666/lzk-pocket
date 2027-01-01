import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_localizations/flutter_localizations.dart';
import 'package:hive_flutter/hive_flutter.dart';
import 'package:liquid_glass_widgets/liquid_glass_widgets.dart';

import 'app_scope.dart';
import 'core/theme.dart';
import 'data/store.dart';
import 'ui/app_shell.dart';
import 'ui/lock_page.dart';

Future<void> main() async {
  WidgetsFlutterBinding.ensureInitialized();
  await Hive.initFlutter();
  final store = await AppStore.open();

  // 只有 Web 预览构建会设置 DEMO_SEED；正式 APK 不包含演示数据。
  if (const bool.fromEnvironment('DEMO_SEED')) {
    await store.seedDemoIfEmpty();
  }

  SystemChrome.setSystemUIOverlayStyle(
    const SystemUiOverlayStyle(
      statusBarColor: Colors.transparent,
      statusBarIconBrightness: Brightness.dark,
      statusBarBrightness: Brightness.light,
      systemNavigationBarColor: AppColors.bg,
      systemNavigationBarDividerColor: Colors.transparent,
      systemNavigationBarIconBrightness: Brightness.dark,
      systemNavigationBarContrastEnforced: false,
    ),
  );
  // 隐藏底部手势导航条，只保留状态栏；底部上划返回手势仍然可用。
  await SystemChrome.setEnabledSystemUIMode(
    SystemUiMode.manual,
    overlays: [SystemUiOverlay.top],
  );

  runApp(PocketApp(store: store));
}

class PocketApp extends StatelessWidget {
  const PocketApp({super.key, required this.store});

  final AppStore store;

  @override
  Widget build(BuildContext context) {
    return AppScope(
      store: store,
      child: ListenableBuilder(
        listenable: store,
        builder: (context, _) {
          final settings = store.settings;
          final font = settings.enableFont
              ? settings.fontScale.clamp(0.85, 1.35).toDouble()
              : null;
          return MaterialApp(
            title: '小金库',
            debugShowCheckedModeBanner: false,
            theme: buildAppTheme(
              themeSeed: settings.enableTheme ? settings.themeSeed : 0,
              fontFamily: settings.enableFont ? settings.fontFamily : 'system',
            ),
            themeMode: ThemeMode.light,
            locale: const Locale('zh', 'CN'),
            supportedLocales: const [Locale('zh', 'CN')],
            localizationsDelegates: const [
              GlobalMaterialLocalizations.delegate,
              GlobalWidgetsLocalizations.delegate,
              GlobalCupertinoLocalizations.delegate,
            ],
            builder: (context, child) => GlassTheme(
              data: GlassThemeData.ios27().copyWith(
                light: GlassThemeData.ios27().light.copyWith(
                  quality: GlassQuality.standard,
                ),
                dark: GlassThemeData.ios27().dark.copyWith(
                  quality: GlassQuality.standard,
                ),
              ),
              child: MediaQuery.withClampedTextScaling(
                minScaleFactor: font ?? 0.9,
                maxScaleFactor: font ?? 1.25,
                child: GlassPage(
                  enableBackgroundSampling: false,
                  child: child ?? const SizedBox.shrink(),
                ),
              ),
            ),
            home: const AppLockGate(child: AppShell()),
          );
        },
      ),
    );
  }
}
