import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_localizations/flutter_localizations.dart';
import 'package:hive_flutter/hive_flutter.dart';

import 'app_scope.dart';
import 'core/theme.dart';
import 'data/store.dart';
import 'ui/app_shell.dart';
import 'ui/widgets/liquid_glass.dart';

Future<void> main() async {
  WidgetsFlutterBinding.ensureInitialized();

  // Hive 的数据目录由 hive_flutter 处理：Android 上是应用私有目录。
  await Hive.initFlutter();
  final store = await AppStore.open();

  // 只有 Web 预览构建会加 --dart-define=DEMO_SEED=true，正式 APK 不会带演示数据。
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
  // 只保留状态栏：隐藏安卓底部的手势导航横条（那根看起来像“白线”的东西）。
  // 用户从屏幕底部往上划仍然能返回桌面 / 切应用，这是系统的全面屏手势。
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
      child: MaterialApp(
        title: '小金库',
        debugShowCheckedModeBanner: false,
        theme: buildAppTheme(),
        themeMode: ThemeMode.light,
        scrollBehavior: const LiquidScrollBehavior(),
        locale: const Locale('zh', 'CN'),
        supportedLocales: const [Locale('zh', 'CN')],
        localizationsDelegates: const [
          GlobalMaterialLocalizations.delegate,
          GlobalWidgetsLocalizations.delegate,
          GlobalCupertinoLocalizations.delegate,
        ],
        builder: (context, child) => MediaQuery.withClampedTextScaling(
          minScaleFactor: 0.9,
          maxScaleFactor: 1.25,
          child: Stack(
            fit: StackFit.expand,
            children: [
              // 所有页面共用这一层柔光背景，玻璃才能“透”出后面的颜色。
              const GlassAmbientBackground(),
              child ?? const SizedBox.shrink(),
            ],
          ),
        ),
        home: const AppShell(),
      ),
    );
  }
}
