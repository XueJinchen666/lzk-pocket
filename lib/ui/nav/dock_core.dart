import 'package:flutter/material.dart';
import 'package:flutter/services.dart';

import '../../core/theme.dart';
import '../widgets/liquid_glass.dart';

/// 底部导航的风格。名字同时用作 Hive 里保存的值，改名会让旧设置失效。
enum DockStyle {
  label,
  island,
  spring,
  lens,
  flip,
  orbit,
  bookmark,
  spotlight,
  split,
  ink,
}

/// 十种风格的中文名、操作提示和实验室用的小图标。
extension DockStyleInfo on DockStyle {
  int get number => index + 1;

  String get title => switch (this) {
    DockStyle.label => '伸缩标签',
    DockStyle.island => '浮岛让位',
    DockStyle.spring => '弹线落点',
    DockStyle.lens => '磨砂透镜',
    DockStyle.flip => '翻面选中',
    DockStyle.orbit => '环轨居中',
    DockStyle.bookmark => '抽屉书签',
    DockStyle.spotlight => '聚光追踪',
    DockStyle.split => '双岛开合',
    DockStyle.ink => '墨滴相连',
  };

  String get hint => switch (this) {
    DockStyle.label => '点一下，标签从图标旁边展开',
    DockStyle.island => '选中的入口浮起来，底座跟着让位',
    DockStyle.spring => '横向拖一拖，红珠落在弹线上',
    DockStyle.lens => '横拖磨砂镜片，镜片下的图标会放大',
    DockStyle.flip => '点一下瓷片，新旧两面翻过来',
    DockStyle.orbit => '选中的入口转到轨道正中间',
    DockStyle.bookmark => '彩色书签抽出来，名字也带出来',
    DockStyle.spotlight => '横拖灯光，依次照亮底栏入口',
    DockStyle.split => '拖蓝色按钮，看两侧底座开合',
    DockStyle.ink => '划过图标，黑色墨滴拉长又收圆',
  };

  IconData get glyph => switch (this) {
    DockStyle.label => Icons.label_outline_rounded,
    DockStyle.island => Icons.bubble_chart_rounded,
    DockStyle.spring => Icons.show_chart_rounded,
    DockStyle.lens => Icons.search_rounded,
    DockStyle.flip => Icons.flip_rounded,
    DockStyle.orbit => Icons.loop_rounded,
    DockStyle.bookmark => Icons.bookmark_border_rounded,
    DockStyle.spotlight => Icons.light_mode_outlined,
    DockStyle.split => Icons.compare_arrows_rounded,
    DockStyle.ink => Icons.water_drop_outlined,
  };

  Color get accent => switch (this) {
    DockStyle.label => const Color(0xFF191B2A),
    DockStyle.island => const Color(0xFF48D7AB),
    DockStyle.spring => const Color(0xFFEB4A2C),
    DockStyle.lens => const Color(0xFF648EFE),
    DockStyle.flip => const Color(0xFFDCAC63),
    DockStyle.orbit => const Color(0xFFCCB4EF),
    DockStyle.bookmark => const Color(0xFF739E94),
    DockStyle.spotlight => const Color(0xFF7D89FF),
    DockStyle.split => const Color(0xFF6995EB),
    DockStyle.ink => const Color(0xFF191B2A),
  };
}

DockStyle dockStyleOf(String? raw) {
  for (final style in DockStyle.values) {
    if (style.name == raw) return style;
  }
  // 新用户和旧版本升级上来的用户，都先看到用户最喜欢的磨砂透镜。
  return DockStyle.lens;
}

/// 一个标签的图标和名字。动画风格可以自由决定怎么着重显示它。
class AppDockTab {
  const AppDockTab({
    required this.icon,
    required this.selectedIcon,
    required this.label,
  });

  final IconData icon;
  final IconData selectedIcon;
  final String label;
}

const appDockTabs = <AppDockTab>[
  AppDockTab(
    icon: Icons.home_outlined,
    selectedIcon: Icons.home_rounded,
    label: '首页',
  ),
  AppDockTab(
    icon: Icons.receipt_long_outlined,
    selectedIcon: Icons.receipt_long_rounded,
    label: '流水',
  ),
  AppDockTab(
    icon: Icons.savings_outlined,
    selectedIcon: Icons.savings_rounded,
    label: '存钱',
  ),
  AppDockTab(
    icon: Icons.pie_chart_outline_rounded,
    selectedIcon: Icons.pie_chart_rounded,
    label: '统计',
  ),
  AppDockTab(
    icon: Icons.emoji_events_outlined,
    selectedIcon: Icons.emoji_events_rounded,
    label: '勋章',
  ),
];

/// 底栏容器：左边是可变的五格导航，右边固定保留「记一笔」。
///
/// 十种风格共用这个占位，所以切换风格时 APP 底部高度、手势区和
/// 页面底部留白都不会跳。
class NavWithAdd extends StatelessWidget {
  const NavWithAdd({
    super.key,
    required this.nav,
    required this.height,
    required this.onAdd,
    this.enabled = true,
  });

  final Widget nav;
  final double height;
  final VoidCallback onAdd;
  final bool enabled;

  @override
  Widget build(BuildContext context) {
    final bottomInset = MediaQuery.paddingOf(context).bottom;
    // 现在底部的系统手势条被隐藏了。Insets 变成 0 时也要给玻璃 Dock
    // 留一点呼吸空间，不然它会贴到屏幕最下沿。
    final bottomGap = bottomInset > 12 ? bottomInset + 8 : 18.0;
    return Padding(
      padding: EdgeInsets.fromLTRB(12, 0, 12, bottomGap),
      child: SizedBox(
        height: height,
        child: Row(
          crossAxisAlignment: CrossAxisAlignment.end,
          children: [
            Expanded(child: nav),
            const SizedBox(width: 8),
            Padding(
              padding: const EdgeInsets.only(bottom: 3),
              child: _AddButton(onTap: onAdd, enabled: enabled),
            ),
          ],
        ),
      ),
    );
  }
}

class _AddButton extends StatelessWidget {
  const _AddButton({required this.onTap, required this.enabled});

  final VoidCallback onTap;
  final bool enabled;

  @override
  Widget build(BuildContext context) {
    return Semantics(
      button: true,
      label: '记一笔',
      child: LiquidGlass(
        borderRadius: BorderRadius.circular(30),
        tint: AppColors.coral,
        opacity: 0.95,
        shadowColor: AppColors.coralInk,
        shadowBlur: 20,
        borderColor: Colors.white.withValues(alpha: 0.62),
        gloss: 1.2,
        onTap: () {
          HapticFeedback.lightImpact();
          onTap();
        },
        child: SizedBox(
          width: 58,
          height: 58,
          child: Column(
            mainAxisAlignment: MainAxisAlignment.center,
            children: [
              Icon(
                Icons.add_rounded,
                size: 22,
                color: Colors.white.withValues(alpha: enabled ? 1 : 0.65),
              ),
              Text(
                '记一笔',
                style: TextStyle(
                  fontSize: 10,
                  height: 1.1,
                  fontWeight: FontWeight.w800,
                  color: Colors.white.withValues(alpha: enabled ? 1 : 0.65),
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}

/// 让选中项变化的动画有一个统一的起点和终点。
///
/// [builder] 的 t 从 0 走到 1；from 是上一个选中项，to 是当前项。
/// 快速连点时会把动画从当前目标重新出发，不会积压多个定时器。
class IndexedTransition extends StatefulWidget {
  const IndexedTransition({
    super.key,
    required this.index,
    required this.duration,
    required this.builder,
    this.curve = Curves.easeOutCubic,
  });

  final int index;
  final Duration duration;
  final Widget Function(BuildContext context, double t, int from, int to)
  builder;
  final Curve curve;

  @override
  State<IndexedTransition> createState() => _IndexedTransitionState();
}

class _IndexedTransitionState extends State<IndexedTransition>
    with SingleTickerProviderStateMixin {
  late final AnimationController _controller = AnimationController(
    vsync: this,
    duration: widget.duration,
    value: 1,
  );
  late int _from = widget.index;
  late int _to = widget.index;

  @override
  void didUpdateWidget(covariant IndexedTransition oldWidget) {
    super.didUpdateWidget(oldWidget);
    if (oldWidget.index != widget.index) {
      _from = _to;
      _to = widget.index;
      _controller
        ..duration = widget.duration
        ..forward(from: 0);
    }
  }

  @override
  void dispose() {
    _controller.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return AnimatedBuilder(
      animation: _controller,
      builder: (context, _) => widget.builder(
        context,
        widget.curve.transform(_controller.value),
        _from,
        _to,
      ),
    );
  }
}
