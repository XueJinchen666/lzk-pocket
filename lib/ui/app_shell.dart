import 'package:flutter/material.dart';
import 'package:flutter/foundation.dart';
import 'package:liquid_glass_widgets/liquid_glass_widgets.dart';

import '../app_info.dart';
import '../app_scope.dart';
import '../core/theme.dart';
import '../services/app_notifications.dart';
import '../services/update_service.dart';
import 'goals_page.dart';
import 'home_page.dart';
import 'me_page.dart';
import 'records_page.dart';
import 'settings_page.dart';
import 'stats_page.dart';
import 'widgets/add_record_sheet.dart';
import 'widgets/welcome_sheet.dart';
import 'nav/dock_core.dart';

/// App 骨架：五个标签 + 右下角“记一笔”，右上角固定设置按钮。
class AppShell extends StatefulWidget {
  AppShell({super.key});

  @override
  State<AppShell> createState() => _AppShellState();
}

class _AppShellState extends State<AppShell> {
  int _index = 0;
  bool _started = false;
  static final ValueNotifier<Brightness> _light = ValueNotifier(
    Brightness.light,
  );

  @override
  void initState() {
    super.initState();
    WidgetsBinding.instance.addPostFrameCallback((_) => _start());
  }

  Future<void> _start() async {
    if (_started || !mounted) return;
    _started = true;
    final store = AppScope.of(context);
    if (!store.settings.hasSeenWelcome) {
      await showWelcomeSheet(context);
      if (!mounted) return;
      await store.markWelcomeSeen();
    }
    // 每次打开 App 在后台安静地查一次更新，不阻塞任何操作。
    if (!kIsWeb) {
      Future<void>.delayed(Duration(seconds: 2), _autoCheckUpdate);
    }
  }

  Future<void> _autoCheckUpdate() async {
    if (!mounted) return;
    final store = AppScope.of(context);
    if (!store.settings.autoCheckUpdate) return;
    try {
      final custom = store.settings.updateUrl.trim();
      final repo = custom.isEmpty ? AppInfo.defaultUpdateUrl : custom;
      final info = await UpdateService.check(repo);
      if (!mounted || info == null || !info.isNewerThanCurrent) return;
      // 检查期间用户可能刚把开关关掉。
      if (!AppScope.of(context).settings.autoCheckUpdate) return;
      final messenger = ScaffoldMessenger.of(context);
      messenger.hideCurrentSnackBar();
      messenger.showSnackBar(
        SnackBar(
          content: Text('发现新版本 ${info.version}'),
          duration: Duration(seconds: 8),
          action: SnackBarAction(
            label: '查看',
            textColor: Colors.white,
            onPressed: () {
              if (mounted) showUpdateDialog(context);
            },
          ),
        ),
      );
    } catch (_) {
      // 后台检查失败不打扰用户，设置页里仍然可以手动检查。
    }
  }

  Future<void> _addRecord() async {
    final record = await showAddRecordSheet(context);
    if (record == null || !mounted) return;
    await AppNotifications.notifyRecord(AppScope.of(context), record);
  }

  Future<void> _openSettings() async {
    await Navigator.of(context)
        .push(MaterialPageRoute<void>(builder: (_) => SettingsPage()));
  }

  void _goTab(int index) {
    if (_index == index) return;
    setState(() => _index = index);
  }

  @override
  Widget build(BuildContext context) {
    AppScope.of(context);
    return Scaffold(
      backgroundColor: AppColors.bg,
      extendBody: true,
      body: SafeArea(
        bottom: false,
        child: Stack(
          children: [
            Positioned.fill(
              child: IndexedStack(
                index: _index,
                children: [
                  HomePage(onGoTab: _goTab, onAddRecord: _addRecord),
                  RecordsPage(),
                  GoalsPage(),
                  StatsPage(),
                  MePage(),
                ],
              ),
            ),
            // 设置按钮固定在所有主页面右上角，滚动或切换标签都不会消失。
            Positioned(
              top: 8,
              right: 16,
              child: Semantics(
                button: true,
                label: '设置',
                child: GlassButton.custom(
                  onTap: _openSettings,
                  width: 44,
                  height: 44,
                  excludeFromSemantics: true,
                  shape: LiquidRoundedSuperellipse(borderRadius: 22),
                  style: GlassButtonStyle.filled,
                  surfaceStyle: GlassSurfaceStyle.glass,
                  interactionScale: 0.94,
                  stretch: 0.45,
                  child: Icon(
                    Icons.settings_outlined,
                    size: 21,
                    color: AppColors.ink,
                  ),
                ),
              ),
            ),
          ],
        ),
      ),
      // 底栏沿用 v1.8 的官方 GlassTabBar 效果：可拖拽、带弹性回弹。
      bottomNavigationBar: NavWithAdd(
        height: 86,
        onAdd: _addRecord,
        nav: GlassTabBar.bottom(
          selectedIndex: _index,
          onTabSelected: _goTab,
          tabs: [
            GlassTab(
              icon: Icon(Icons.home_outlined),
              activeIcon: Icon(Icons.home_rounded),
              label: '首页',
            ),
            GlassTab(
              icon: Icon(Icons.receipt_long_outlined),
              activeIcon: Icon(Icons.receipt_long_rounded),
              label: '流水',
            ),
            GlassTab(
              icon: Icon(Icons.savings_outlined),
              activeIcon: Icon(Icons.savings_rounded),
              label: '存钱',
            ),
            GlassTab(
              icon: Icon(Icons.pie_chart_outline_rounded),
              activeIcon: Icon(Icons.pie_chart_rounded),
              label: '统计',
            ),
            GlassTab(
              icon: Icon(Icons.person_outline_rounded),
              activeIcon: Icon(Icons.person_rounded),
              label: '我的',
            ),
          ],
          barHeight: 62,
          horizontalPadding: 6,
          verticalPadding: 6,
          labelFontSize: 10.5,
          iconSize: 22,
          spacing: 4,
          brightnessOverride: _light,
          selectedIconColor: AppColors.ink,
          unselectedIconColor: AppColors.inkSoft,
          selectedLabelColor: AppColors.ink,
          unselectedLabelColor: AppColors.inkSoft,
          pressScale: 1.06,
          quality: GlassQuality.standard,
        ),
      ),
    );
  }
}
