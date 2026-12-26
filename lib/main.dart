import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_localizations/flutter_localizations.dart';
import 'package:hive_flutter/hive_flutter.dart';
import 'package:liquid_glass_widgets/liquid_glass_widgets.dart';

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
        builder: (context, child) => GlassTheme(
          // 官方 GlassTabBar / GlassContainer / GlassModalSheet 的 iOS 27
          // 渲染参数。亮度跟随我们的浅色 Material Theme。
          // 保留 iOS 27 的造型与高光，只把逐像素的着色器档位降到
          // standard：观感基本一致，滚动/切页时的合成开销明显更低。
          // 之前默认的 premium 会在多个玻璃控件同时出现时持续吃 GPU，
          // 手机用一会儿就会发热、掉帧。
          data: GlassThemeData.ios27().copyWith(
            light: GlassThemeData.ios27().light.copyWith(
              quality: GlassQuality.standard,
            ),
            dark: GlassThemeData.ios27().dark.copyWith(
              quality: GlassQuality.standard,
            ),
          ),
          child: MediaQuery.withClampedTextScaling(
            minScaleFactor: 0.9,
            maxScaleFactor: 1.25,
            // GlassPage 给整套官方 Glass 控件提供统一的渲染层。
            // 不开启背景采样，靠柔光背景和多层色调得到通透感，
            // 也避免每帧额外抓一次全屏纹理。
            child: GlassPage(
              background: const GlassAmbientBackground(),
              enableBackgroundSampling: false,
              child: child ?? const SizedBox.shrink(),
            ),
          ),
        ),
        home: const AppShell(),
      ),
    );
  }
}
