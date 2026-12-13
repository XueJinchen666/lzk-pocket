import 'dart:async';

import 'package:flutter/material.dart';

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
  OverlayEntry? _tipEntry;
  Timer? _tipTimer;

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
    if (!mounted) return;
    if (!firstLaunch) _showStartupTip();
  }

  /// 每次冷启动随机一句。用顶部轻量浮层，5 秒后自己消失。
  void _showStartupTip() {
    final store = AppScope.of(context);
    if (!store.showTips) return;
    _hideTip();

    final entry = OverlayEntry(
      builder: (overlayContext) {
        final top = MediaQuery.of(overlayContext).padding.top + 10;
        return Positioned(
          top: top,
          left: 16,
          right: 16,
          child: Material(
            color: Colors.transparent,
            child: GestureDetector(
              onTap: _hideTip,
              child: Container(
                padding: const EdgeInsets.fromLTRB(14, 10, 8, 10),
                decoration: BoxDecoration(
                  color: AppColors.navy,
                  borderRadius: BorderRadius.circular(18),
                  boxShadow: const [
                    BoxShadow(
                      color: Color(0x26000000),
                      blurRadius: 18,
                      offset: Offset(0, 8),
                    ),
                  ],
                ),
                child: Row(
                  children: [
                    const Icon(
                      Icons.lightbulb_outline_rounded,
                      size: 19,
                      color: AppColors.amber,
                    ),
                    const SizedBox(width: 9),
                    Expanded(
                      child: Text(
                        store.openingTip,
                        style: const TextStyle(
                          fontSize: 12.5,
                          height: 1.45,
                          color: AppColors.surface,
                        ),
                      ),
                    ),
                    IconButton(
                      onPressed: _hideTip,
                      icon: const Icon(Icons.close_rounded, size: 17),
                      color: AppColors.surface.withValues(alpha: 0.72),
                      visualDensity: VisualDensity.compact,
                      tooltip: '关掉',
                    ),
                  ],
                ),
              ),
            ),
          ),
        );
      },
    );
    _tipEntry = entry;
    Overlay.of(context).insert(entry);
    _tipTimer = Timer(const Duration(seconds: 5), _hideTip);
  }

  void _hideTip() {
    _tipTimer?.cancel();
    _tipTimer = null;
    final entry = _tipEntry;
    _tipEntry = null;
    if (entry != null && entry.mounted) entry.remove();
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
  void dispose() {
    _hideTip();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    // 依赖 AppScope：余额、预算、勋章变化时 Tab 骨架也会跟着刷新。
    AppScope.of(context);

    return Scaffold(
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
      floatingActionButton: FloatingActionButton.extended(
        onPressed: _addRecord,
        backgroundColor: AppColors.coral,
        foregroundColor: Colors.white,
        elevation: 2,
        highlightElevation: 3,
        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(18)),
        icon: const Icon(Icons.add_rounded, size: 22),
        label: const Text(
          '记一笔',
          style: TextStyle(fontSize: 15, fontWeight: FontWeight.w800),
        ),
      ),
      floatingActionButtonLocation: FloatingActionButtonLocation.endFloat,
      bottomNavigationBar: NavigationBar(
        selectedIndex: _index,
        onDestinationSelected: _goTab,
        destinations: const [
          NavigationDestination(
            icon: Icon(Icons.home_outlined),
            selectedIcon: Icon(Icons.home_rounded),
            label: '首页',
          ),
          NavigationDestination(
            icon: Icon(Icons.receipt_long_outlined),
            selectedIcon: Icon(Icons.receipt_long_rounded),
            label: '流水',
          ),
          NavigationDestination(
            icon: Icon(Icons.savings_outlined),
            selectedIcon: Icon(Icons.savings_rounded),
            label: '存钱',
          ),
          NavigationDestination(
            icon: Icon(Icons.pie_chart_outline_rounded),
            selectedIcon: Icon(Icons.pie_chart_rounded),
            label: '统计',
          ),
          NavigationDestination(
            icon: Icon(Icons.emoji_events_outlined),
            selectedIcon: Icon(Icons.emoji_events_rounded),
            label: '勋章',
          ),
        ],
      ),
    );
  }
}
