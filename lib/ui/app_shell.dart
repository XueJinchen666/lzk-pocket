import 'dart:async';

import 'package:flutter/material.dart';
import 'package:flutter/services.dart';

import '../app_scope.dart';
import '../core/theme.dart';
import 'badges_page.dart';
import 'goals_page.dart';
import 'home_page.dart';
import 'records_page.dart';
import 'stats_page.dart';
import 'widgets/add_record_sheet.dart';
import 'widgets/badge_dialogs.dart';
import 'widgets/liquid_glass.dart';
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
              child: LiquidGlass(
                padding: const EdgeInsets.fromLTRB(14, 10, 8, 10),
                borderRadius: BorderRadius.circular(22),
                tint: AppColors.navy,
                opacity: 0.91,
                blur: 18,
                shadowBlur: 26,
                borderColor: Colors.white.withValues(alpha: 0.18),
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
      bottomNavigationBar: _GlassDock(
        index: _index,
        onSelect: _goTab,
        onAdd: _addRecord,
      ),
    );
  }
}

class _DockTab {
  const _DockTab(this.icon, this.selectedIcon, this.label);

  final IconData icon;
  final IconData selectedIcon;
  final String label;
}

const _dockTabs = [
  _DockTab(Icons.home_outlined, Icons.home_rounded, '首页'),
  _DockTab(Icons.receipt_long_outlined, Icons.receipt_long_rounded, '流水'),
  _DockTab(Icons.savings_outlined, Icons.savings_rounded, '存钱'),
  _DockTab(Icons.pie_chart_outline_rounded, Icons.pie_chart_rounded, '统计'),
  _DockTab(Icons.emoji_events_outlined, Icons.emoji_events_rounded, '勋章'),
];

/// 底部悬浮 Dock：一整块会透出页面内容的玻璃胶囊，右边单独浮一个记一笔。
///
/// 注意它留在 Scaffold.bottomNavigationBar 里，所以键盘、手势区和
/// MediaQuery.padding.bottom 都能自动处理；页面底部需要多留约 210 的滚动空间。
class _GlassDock extends StatelessWidget {
  const _GlassDock({
    required this.index,
    required this.onSelect,
    required this.onAdd,
  });

  final int index;
  final ValueChanged<int> onSelect;
  final VoidCallback onAdd;

  @override
  Widget build(BuildContext context) {
    final bottomInset = MediaQuery.paddingOf(context).bottom;
    return Padding(
      padding: EdgeInsets.fromLTRB(12, 0, 12, bottomInset + 8),
      child: SizedBox(
        height: 76,
        child: Row(
          crossAxisAlignment: CrossAxisAlignment.end,
          children: [
            Expanded(
              child: LiquidGlass(
                borderRadius: BorderRadius.circular(36),
                tint: const Color(0xFFF9F6F0),
                opacity: 0.44,
                blur: 30,
                shadowBlur: 32,
                gloss: 1.2,
                padding: const EdgeInsets.all(6),
                child: SizedBox(
                  height: 64,
                  child: LayoutBuilder(
                    builder: (context, constraints) {
                      final itemWidth = constraints.maxWidth / _dockTabs.length;
                      return Stack(
                        children: [
                          // 选中胶囊会在五个位置之间平滑滑动，像 iOS 的液滴。
                          AnimatedPositioned(
                            duration: const Duration(milliseconds: 420),
                            curve: Curves.easeOutCubic,
                            left: itemWidth * index + 2,
                            top: 3,
                            bottom: 3,
                            width: itemWidth - 4,
                            child: const _DockIndicator(),
                          ),
                          Positioned.fill(
                            child: Row(
                              children: [
                                for (var i = 0; i < _dockTabs.length; i++)
                                  Expanded(
                                    child: _DockItem(
                                      tab: _dockTabs[i],
                                      selected: i == index,
                                      onTap: () => onSelect(i),
                                    ),
                                  ),
                              ],
                            ),
                          ),
                        ],
                      );
                    },
                  ),
                ),
              ),
            ),
            const SizedBox(width: 8),
            // 像 iOS 26 的搜索按钮一样，记一笔单独浮在 Dock 右手边。
            Padding(
              padding: const EdgeInsets.only(bottom: 6),
              child: _GlassAddButton(onTap: onAdd),
            ),
          ],
        ),
      ),
    );
  }
}

class _DockIndicator extends StatelessWidget {
  const _DockIndicator();

  @override
  Widget build(BuildContext context) {
    return LiquidGlass(
      borderRadius: BorderRadius.circular(28),
      tint: Colors.white,
      opacity: 0.86,
      shadowBlur: 14,
      shadowColor: AppColors.coralInk,
      borderColor: Colors.white.withValues(alpha: 0.94),
      borderWidth: 1.2,
      gloss: 1.25,
      child: const SizedBox.expand(),
    );
  }
}

class _DockItem extends StatelessWidget {
  const _DockItem({
    required this.tab,
    required this.selected,
    required this.onTap,
  });

  final _DockTab tab;
  final bool selected;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    return Semantics(
      button: true,
      selected: selected,
      label: tab.label,
      child: ExcludeSemantics(
        child: GestureDetector(
          behavior: HitTestBehavior.opaque,
          onTap: () {
            HapticFeedback.selectionClick();
            onTap();
          },
          child: Padding(
            padding: const EdgeInsets.symmetric(horizontal: 3),
            child: Column(
              mainAxisAlignment: MainAxisAlignment.center,
              children: [
                AnimatedScale(
                  scale: selected ? 1 : 0.92,
                  duration: const Duration(milliseconds: 300),
                  curve: selected ? Curves.easeOutBack : Curves.easeOutCubic,
                  child: TweenAnimationBuilder<Color?>(
                    tween: ColorTween(
                      end: selected ? AppColors.coralInk : AppColors.inkSoft,
                    ),
                    duration: const Duration(milliseconds: 220),
                    builder: (context, color, child) => Icon(
                      selected ? tab.selectedIcon : tab.icon,
                      size: selected ? 22 : 21,
                      color: color,
                    ),
                  ),
                ),
                const SizedBox(height: 2),
                AnimatedDefaultTextStyle(
                  duration: const Duration(milliseconds: 220),
                  curve: Curves.easeOut,
                  style: TextStyle(
                    fontSize: 10.5,
                    height: 1.1,
                    fontWeight: selected ? FontWeight.w800 : FontWeight.w600,
                    color: selected ? AppColors.navy : AppColors.inkSoft,
                  ),
                  child: Text(tab.label, maxLines: 1),
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }
}

class _GlassAddButton extends StatelessWidget {
  const _GlassAddButton({required this.onTap});

  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    return Semantics(
      button: true,
      label: '记一笔',
      child: LiquidGlass(
        borderRadius: BorderRadius.circular(32),
        tint: AppColors.coral,
        opacity: 0.96,
        blur: 20,
        shadowColor: AppColors.coralInk,
        shadowBlur: 24,
        borderColor: Colors.white.withValues(alpha: 0.62),
        gloss: 1.2,
        onTap: () {
          HapticFeedback.lightImpact();
          onTap();
        },
        child: const SizedBox(
          width: 64,
          height: 64,
          child: Column(
            mainAxisAlignment: MainAxisAlignment.center,
            children: [
              Icon(Icons.add_rounded, size: 23, color: Colors.white),
              Text(
                '记一笔',
                style: TextStyle(
                  fontSize: 10.5,
                  height: 1.1,
                  fontWeight: FontWeight.w800,
                  color: Colors.white,
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}
