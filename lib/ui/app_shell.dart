import 'package:flutter/material.dart';
import 'package:liquid_glass_widgets/liquid_glass_widgets.dart';

import '../app_scope.dart';
import '../core/theme.dart';
import 'goals_page.dart';
import 'home_page.dart';
import 'records_page.dart';
import 'settings_page.dart';
import 'stats_page.dart';
import 'widgets/add_record_sheet.dart';
import 'widgets/welcome_sheet.dart';
import 'nav/dock_core.dart';

/// App 骨架：四个标签 + 右下角“记一笔”。
class AppShell extends StatefulWidget {
  const AppShell({super.key});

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
  }

  Future<void> _addRecord() async {
    await showAddRecordSheet(context);
  }

  Future<void> _openSettings() async {
    await Navigator.of(context).push(
      MaterialPageRoute<void>(builder: (_) => const SettingsPage()),
    );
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
                  const RecordsPage(),
                  const GoalsPage(),
                  const StatsPage(),
                ],
              ),
            ),
            // 设置按钮固定在所有主页面右上角，滚动或切换标签都不会消失。
            Positioned(
              top: 8,
              right: 16,
              child: IconButton(
                tooltip: '设置',
                onPressed: _openSettings,
                style: IconButton.styleFrom(
                  backgroundColor: AppColors.surface,
                  side: const BorderSide(color: AppColors.line),
                  minimumSize: const Size(42, 42),
                ),
                icon: const Icon(Icons.settings_outlined, size: 21),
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
          tabs: const [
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
          ],
          barHeight: 62,
          horizontalPadding: 8,
          verticalPadding: 6,
          labelFontSize: 11,
          iconSize: 23,
          spacing: 8,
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
