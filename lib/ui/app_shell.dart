import 'package:flutter/material.dart';
import 'package:liquid_glass_widgets/liquid_glass_widgets.dart';

import '../app_scope.dart';
import '../core/theme.dart';
import 'badges_page.dart';
import 'goals_page.dart';
import 'home_page.dart';
import 'records_page.dart';
import 'stats_page.dart';
import 'widgets/add_record_sheet.dart';
import 'widgets/badge_dialogs.dart';
import 'widgets/welcome_sheet.dart';
import 'nav/dock_core.dart';

/// App 的骨架：底部五个标签 + 全局“记一笔”按钮。
///
/// 页面用 IndexedStack 保活，来回切标签不会丢掉滚动位置。
class AppShell extends StatefulWidget {
  const AppShell({super.key});

  @override
  State<AppShell> createState() => _AppShellState();
}

class _AppShellState extends State<AppShell> {
  int _index = 0;
  bool _started = false;
  static final ValueNotifier<Brightness> _light =
      ValueNotifier<Brightness>(Brightness.light);

  @override
  void initState() {
    super.initState();
    WidgetsBinding.instance.addPostFrameCallback((_) => _start());
  }

  Future<void> _start() async {
    if (_started || !mounted) return;
    _started = true;
    final store = AppScope.of(context);

    final firstLaunch = !store.settings.hasSeenWelcome;
    if (firstLaunch) {
      await showWelcomeSheet(context);
      if (!mounted) return;
      await store.markWelcomeSeen();
    }
  }

  Future<void> _addRecord() async {
    final added = await showAddRecordSheet(context);
    if (!mounted || added != true) return;
    await showPendingBadges(context);
  }

  void _goTab(int index) {
    if (_index == index) return;
    setState(() => _index = index);
  }

  @override
  Widget build(BuildContext context) {
    // 依赖 AppScope：余额、预算、勋章变化时 Tab 骨架也会跟着刷新。
    AppScope.of(context);

    return Scaffold(
      backgroundColor: Colors.transparent,
      extendBody: true,
      body: IndexedStack(
        index: _index,
        children: [
          HomePage(onGoTab: _goTab, onAddRecord: _addRecord),
          const RecordsPage(),
          const GoalsPage(),
          const StatsPage(),
          const BadgesPage(),
        ],
      ),
      // 底栏改用 liquid_glass_widgets 的官方 GlassTabBar：
      // 它带可拖拽、带液态镜片与弹簧回弹的指示器，是 A 方案的核心。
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
            GlassTab(
              icon: Icon(Icons.emoji_events_outlined),
              activeIcon: Icon(Icons.emoji_events_rounded),
              label: '勋章',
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
          // 原厂节奏走完整一段要 410–660ms，手指已经到下一格但镜片还在追。
          // 把拉伸、回弹和拖尾都缩短，保留 Q 弹但不再拖泥带水。
          indicatorJelly: const IndicatorJellyPhysics(
            travelStretchDuration: Duration(milliseconds: 250),
            travelStretchHold: Duration(milliseconds: 55),
            travelStretchRelaxDuration: Duration(milliseconds: 220),
            travelFlattenDuration: Duration(milliseconds: 230),
            travelFlattenHold: Duration(milliseconds: 140),
            trailingDuration: Duration(milliseconds: 380),
            dragTrailingDuration: Duration(milliseconds: 120),
          ),
        ),
      ),
    );
  }
}
