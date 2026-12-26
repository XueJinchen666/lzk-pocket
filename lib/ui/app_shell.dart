import 'package:flutter/material.dart';

import '../app_scope.dart';
import 'badges_page.dart';
import 'goals_page.dart';
import 'home_page.dart';
import 'records_page.dart';
import 'stats_page.dart';
import 'widgets/add_record_sheet.dart';
import 'widgets/badge_dialogs.dart';
import 'widgets/welcome_sheet.dart';
import 'nav/app_dock.dart';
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
    final store = AppScope.of(context);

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
      bottomNavigationBar: buildAppDock(
        style: dockStyleOf(store.settings.dockStyle),
        index: _index,
        onSelect: _goTab,
        onAdd: _addRecord,
      ),
    );
  }
}
