import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_localizations/flutter_localizations.dart';
import 'package:hive_flutter/hive_flutter.dart';
import 'package:liquid_glass_widgets/liquid_glass_widgets.dart';

import 'app_scope.dart';
import 'core/format.dart';
import 'core/theme.dart';
import 'data/store.dart';
import 'services/app_notifications.dart';
import 'services/desktop_widget.dart';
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
  // 到期的一次性周期记账在这里落地。
  await store.processRecurring();

  await SystemChrome.setEnabledSystemUIMode(
    SystemUiMode.manual,
    overlays: [SystemUiOverlay.top],
  );

  runApp(PocketApp(store: store));
}

class PocketApp extends StatefulWidget {
  const PocketApp({super.key, required this.store});

  final AppStore store;

  @override
  State<PocketApp> createState() => _PocketAppState();
}

class _PocketAppState extends State<PocketApp> with WidgetsBindingObserver {
  String _notifySignature = '';

  @override
  void initState() {
    super.initState();
    WidgetsBinding.instance.addObserver(this);
    widget.store.addListener(_syncNotifications);
    widget.store.addListener(_syncDesktopWidget);
    WidgetsBinding.instance.addPostFrameCallback((_) {
      _syncNotifications();
      _syncDesktopWidget();
    });
  }

  /// 每日汇总、开关、时间任一变化时才和原生同步，避免无意义地跨通道调用。
  void _syncNotifications() {
    final settings = widget.store.settings;
    final signature =
        '${settings.dailyNotifyEnabled}|${settings.recordNotifyEnabled}|'
        '${settings.dailyNotifyMinutes}|${settings.privacyMode}|'
        '${widget.store.dailyTotals}';
    if (signature == _notifySignature) return;
    _notifySignature = signature;
    AppNotifications.sync(widget.store);
  }

  void _syncDesktopWidget() {
    DesktopWidgetService.sync(widget.store);
  }

  @override
  void didChangeAppLifecycleState(AppLifecycleState state) {
    if (state == AppLifecycleState.resumed) {
      _syncDesktopWidget();
    }
  }

  @override
  void didChangePlatformBrightness() {
    if (mounted) setState(() {});
  }

  @override
  void dispose() {
    WidgetsBinding.instance.removeObserver(this);
    widget.store.removeListener(_syncNotifications);
    widget.store.removeListener(_syncDesktopWidget);
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return AppScope(
      store: widget.store,
      child: ListenableBuilder(
        listenable: widget.store,
        builder: (context, _) {
          final settings = widget.store.settings;
          final platformDark =
              WidgetsBinding.instance.platformDispatcher.platformBrightness ==
              Brightness.dark;
          final dark =
              settings.themeMode == 'dark' ||
              (settings.themeMode == 'system' && platformDark);
          final font = settings.fontScale.clamp(0.85, 1.35).toDouble();
          final seed = settings.themeSeed;
          final theme = buildAppTheme(
            themeSeed: seed,
            fontFamily: settings.fontFamily,
            dark: dark,
          );
          PrivacyMode.active = settings.privacyMode;
          SystemChrome.setSystemUIOverlayStyle(
            SystemUiOverlayStyle(
              statusBarColor: Colors.transparent,
              statusBarIconBrightness: dark
                  ? Brightness.light
                  : Brightness.dark,
              statusBarBrightness: dark ? Brightness.dark : Brightness.light,
              systemNavigationBarColor: AppColors.bg,
              systemNavigationBarDividerColor: Colors.transparent,
              systemNavigationBarIconBrightness: dark
                  ? Brightness.light
                  : Brightness.dark,
              systemNavigationBarContrastEnforced: false,
            ),
          );
          return MaterialApp(
            title: '小金库',
            debugShowCheckedModeBanner: false,
            theme: theme,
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
                minScaleFactor: font,
                maxScaleFactor: font,
                child: GlassPage(
                  enableBackgroundSampling: false,
                  child: child ?? const SizedBox.shrink(),
                ),
              ),
            ),
            home: AppLockGate(child: AppShell()),
          );
        },
      ),
    );
  }
}
