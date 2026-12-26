import 'dart:math' as math;

import 'package:flutter/material.dart';
import 'package:flutter/services.dart';

import '../../core/theme.dart';
import '../widgets/liquid_glass.dart';
import 'dock_core.dart';

// ─────────────────────────────────────────────────────────────
// 01 伸缩标签：选中的入口把名字展开成黑色胶囊，邻居让出宽度。
// ─────────────────────────────────────────────────────────────

class LabelDock extends StatelessWidget {
  const LabelDock({
    super.key,
    required this.index,
    required this.onSelect,
    required this.onAdd,
  });

  final int index;
  final ValueChanged<int> onSelect;
  final VoidCallback onAdd;

  @override
  Widget build(BuildContext context) {
    return NavWithAdd(
      height: 70,
      onAdd: onAdd,
      nav: LiquidGlass(
        borderRadius: BorderRadius.circular(34),
        tint: const Color(0xFFF4F2EC),
        opacity: 0.84,
        gloss: 1.05,
        padding: const EdgeInsets.all(4),
        child: SizedBox(
          height: 62,
          child: IndexedTransition(
            index: index,
            duration: const Duration(milliseconds: 380),
            builder: (context, t, from, to) {
              return Row(
                children: [
                  for (var i = 0; i < appDockTabs.length; i++)
                    Expanded(
                      flex: (1000 * (1 + 1.08 * _weight(i, t, from, to)))
                          .round(),
                      child: _LabelSlot(
                        tab: appDockTabs[i],
                        amount: _weight(i, t, from, to),
                        selected: i == index,
                        onTap: () {
                          HapticFeedback.selectionClick();
                          onSelect(i);
                        },
                      ),
                    ),
                ],
              );
            },
          ),
        ),
      ),
    );
  }
}

double _weight(int i, double t, int from, int to) {
  if (i == to) return t;
  if (i == from) return 1 - t;
  return 0;
}

class _LabelSlot extends StatelessWidget {
  const _LabelSlot({
    required this.tab,
    required this.amount,
    required this.selected,
    required this.onTap,
  });

  final AppDockTab tab;
  final double amount;
  final bool selected;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    final a = amount.clamp(0.0, 1.0);
    final labelFactor = ((a - 0.2) / 0.8).clamp(0.0, 1.0);
    return Semantics(
      button: true,
      selected: selected,
      label: tab.label,
      child: ExcludeSemantics(
        child: GestureDetector(
          behavior: HitTestBehavior.opaque,
          onTap: onTap,
          child: Container(
            height: 62,
            decoration: BoxDecoration(
              color: Color.lerp(
                const Color(0x00191B2A),
                const Color(0xFF191B2A),
                a,
              ),
              borderRadius: BorderRadius.circular(28),
            ),
            alignment: Alignment.center,
            padding: EdgeInsets.symmetric(horizontal: 5 + 7 * a),
            child: FittedBox(
              fit: BoxFit.scaleDown,
              child: Row(
                mainAxisSize: MainAxisSize.min,
                children: [
                  Icon(
                    a > 0.12 ? tab.selectedIcon : tab.icon,
                    size: 21.5,
                    color: Color.lerp(const Color(0xFF343843), Colors.white, a),
                  ),
                  ClipRect(
                    child: Align(
                      alignment: Alignment.centerLeft,
                      widthFactor: labelFactor,
                      child: Padding(
                        padding: EdgeInsets.only(left: 4 * a),
                        child: Text(
                          tab.label,
                          maxLines: 1,
                          style: const TextStyle(
                            fontSize: 13,
                            height: 1.15,
                            fontWeight: FontWeight.w800,
                            color: Colors.white,
                          ),
                        ),
                      ),
                    ),
                  ),
                ],
              ),
            ),
          ),
        ),
      ),
    );
  }
}

// ─────────────────────────────────────────────────────────────
// 02 浮岛让位：深青色底座为选中的入口让出一个真正的凹槽。
// ─────────────────────────────────────────────────────────────

class IslandDock extends StatelessWidget {
  const IslandDock({
    super.key,
    required this.index,
    required this.onSelect,
    required this.onAdd,
  });

  final int index;
  final ValueChanged<int> onSelect;
  final VoidCallback onAdd;

  @override
  Widget build(BuildContext context) {
    return NavWithAdd(
      height: 92,
      onAdd: onAdd,
      nav: IndexedTransition(
        index: index,
        duration: const Duration(milliseconds: 400),
        builder: (context, t, from, to) {
          return LayoutBuilder(
            builder: (context, constraints) {
              final width = constraints.maxWidth;
              final position = from + (to - from) * t;
              final center = (position + 0.5) * width / 5;
              final lift = math.sin(math.pi * t) * 12;
              return Stack(
                clipBehavior: Clip.none,
                children: [
                  Positioned(
                    left: 0,
                    right: 0,
                    bottom: 0,
                    height: 64,
                    child: CustomPaint(
                      painter: _IslandPainter(notchX: center),
                      child: Row(
                        children: [
                          for (var i = 0; i < 5; i++)
                            Expanded(
                              child: _IslandSlot(
                                tab: appDockTabs[i],
                                amount: _weight(i, t, from, to),
                                onTap: () {
                                  HapticFeedback.selectionClick();
                                  onSelect(i);
                                },
                              ),
                            ),
                        ],
                      ),
                    ),
                  ),
                  Positioned(
                    left: center - 28,
                    top: 2 - lift,
                    width: 56,
                    height: 56,
                    child: Semantics(
                      button: true,
                      label: '${appDockTabs[to].label}，已选中',
                      child: LiquidGlass(
                        borderRadius: BorderRadius.circular(28),
                        tint: const Color(0xFF9AF2D0),
                        opacity: 1,
                        gloss: 1.25,
                        borderWidth: 1.4,
                        borderColor: const Color(0xFFD5FFE9),
                        shadowColor: const Color(0xFF052A24),
                        shadowBlur: 18,
                        onTap: () {
                          HapticFeedback.selectionClick();
                          onSelect(to);
                        },
                        child: Center(
                          child: Icon(
                            appDockTabs[to].selectedIcon,
                            size: 26,
                            color: const Color(0xFF0A342E),
                          ),
                        ),
                      ),
                    ),
                  ),
                ],
              );
            },
          );
        },
      ),
    );
  }
}

class _IslandSlot extends StatelessWidget {
  const _IslandSlot({
    required this.tab,
    required this.amount,
    required this.onTap,
  });

  final AppDockTab tab;
  final double amount;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    final a = amount.clamp(0.0, 1.0);
    return Semantics(
      button: true,
      selected: a > 0.5,
      label: tab.label,
      child: GestureDetector(
        behavior: HitTestBehavior.opaque,
        onTap: onTap,
        child: SizedBox(
          height: 64,
          child: Stack(
            alignment: Alignment.center,
            children: [
              Opacity(
                opacity: (1 - a) * 0.86,
                child: Icon(tab.icon, size: 21, color: const Color(0xFFC4D5D1)),
              ),
              Opacity(
                opacity: ((a - 0.42) / 0.58).clamp(0.0, 1.0),
                child: Padding(
                  padding: const EdgeInsets.only(top: 30),
                  child: Text(
                    tab.label,
                    style: const TextStyle(
                      color: Color(0xFF9EFFCF),
                      fontSize: 12,
                      height: 1.1,
                      fontWeight: FontWeight.w800,
                    ),
                  ),
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}

/// 用一条异形路径把底座的上沿挖出圆槽；凹槽会跟着选中项横向移动。
class _IslandPainter extends CustomPainter {
  const _IslandPainter({required this.notchX});

  final double notchX;

  @override
  void paint(Canvas canvas, Size size) {
    final base = Path()
      ..addRRect(
        RRect.fromRectAndRadius(Offset.zero & size, const Radius.circular(31)),
      );
    final notch = Path()
      ..addOval(Rect.fromCircle(center: Offset(notchX, 0), radius: 29));
    final shape = Path.combine(PathOperation.difference, base, notch);

    // 这层柔和阴影很便宜：不读屏，只是给路径涂一层模糊。
    canvas.drawPath(
      shape.shift(const Offset(0, 3)),
      Paint()
        ..color = const Color(0xFF071618).withValues(alpha: 0.26)
        ..maskFilter = const MaskFilter.blur(BlurStyle.normal, 10),
    );
    final rect = Offset.zero & size;
    canvas.drawPath(
      shape,
      Paint()
        ..shader = const LinearGradient(
          begin: Alignment.topCenter,
          end: Alignment.bottomCenter,
          colors: [Color(0xFF365653), Color(0xFF142E2F)],
        ).createShader(rect),
    );
    canvas.drawPath(
      shape,
      Paint()
        ..style = PaintingStyle.stroke
        ..strokeWidth = 1.2
        ..shader = const LinearGradient(
          begin: Alignment.topLeft,
          end: Alignment.bottomRight,
          colors: [Color(0x88FFFFFF), Color(0x22FFFFFF), Color(0x11FFFFFF)],
        ).createShader(rect),
    );
  }

  @override
  bool shouldRepaint(covariant _IslandPainter oldDelegate) =>
      oldDelegate.notchX != notchX;
}

// ─────────────────────────────────────────────────────────────
// 05 翻面选中：点按的瓷片像麻将牌一样翻转，金色代表选中。
// ─────────────────────────────────────────────────────────────

class FlipDock extends StatelessWidget {
  const FlipDock({
    super.key,
    required this.index,
    required this.onSelect,
    required this.onAdd,
  });

  final int index;
  final ValueChanged<int> onSelect;
  final VoidCallback onAdd;

  @override
  Widget build(BuildContext context) {
    return NavWithAdd(
      height: 78,
      onAdd: onAdd,
      nav: LiquidGlass(
        borderRadius: BorderRadius.circular(32),
        tint: const Color(0xFFEDE6D9),
        opacity: 0.86,
        gloss: 0.9,
        padding: const EdgeInsets.all(5),
        child: SizedBox(
          height: 58,
          child: IndexedTransition(
            index: index,
            duration: const Duration(milliseconds: 430),
            curve: Curves.easeInOutCubic,
            builder: (context, t, from, to) {
              return Row(
                children: [
                  for (var i = 0; i < 5; i++)
                    Expanded(
                      flex: (1000 + 300 * _weight(i, t, from, to)).round(),
                      child: _FlipTile(
                        tab: appDockTabs[i],
                        selected: i == index,
                        angle: i == to
                            ? math.pi * (1 - t)
                            : (i == from ? math.pi * t : 0),
                        amount: _weight(i, t, from, to),
                        onTap: () {
                          HapticFeedback.selectionClick();
                          onSelect(i);
                        },
                      ),
                    ),
                ],
              );
            },
          ),
        ),
      ),
    );
  }
}

class _FlipTile extends StatelessWidget {
  const _FlipTile({
    required this.tab,
    required this.selected,
    required this.angle,
    required this.amount,
    required this.onTap,
  });

  final AppDockTab tab;
  final bool selected;
  final double angle;
  final double amount;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    final cos = math.cos(angle);
    final front = cos >= 0;
    final squeeze = math.max(0.045, cos.abs());
    final a = amount.clamp(0.0, 1.0);
    return Semantics(
      button: true,
      selected: selected,
      label: tab.label,
      child: ExcludeSemantics(
        child: GestureDetector(
          behavior: HitTestBehavior.opaque,
          onTap: onTap,
          child: Padding(
            padding: const EdgeInsets.symmetric(horizontal: 2.5, vertical: 1),
            child: Transform.scale(
              scaleY: squeeze,
              child: Container(
                alignment: Alignment.center,
                decoration: BoxDecoration(
                  borderRadius: BorderRadius.circular(22),
                  border: Border.all(
                    color: front
                        ? const Color(0xFFFFEDB1)
                        : Colors.white.withValues(alpha: 0.82),
                    width: front ? 1.3 : 1,
                  ),
                  gradient: front
                      ? const LinearGradient(
                          begin: Alignment.topCenter,
                          end: Alignment.bottomCenter,
                          colors: [Color(0xFFFFE08A), Color(0xFFF1B942)],
                        )
                      : const LinearGradient(
                          begin: Alignment.topCenter,
                          end: Alignment.bottomCenter,
                          colors: [Color(0xE6FFFDF7), Color(0xA6F0EADF)],
                        ),
                  boxShadow: [
                    if (front)
                      BoxShadow(
                        color: const Color(0xFFB97A21).withValues(alpha: 0.26),
                        blurRadius: 9,
                        offset: const Offset(0, 3),
                        spreadRadius: -3,
                      ),
                  ],
                ),
                child: FittedBox(
                  fit: BoxFit.scaleDown,
                  child: Column(
                    mainAxisSize: MainAxisSize.min,
                    children: [
                      Icon(
                        front ? tab.selectedIcon : tab.icon,
                        size: front ? 22 : 21,
                        color: front
                            ? const Color(0xFF5C4218)
                            : AppColors.inkSoft,
                      ),
                      if (front) ...[
                        const SizedBox(height: 1),
                        Text(
                          tab.label,
                          style: TextStyle(
                            color: const Color(0xFF5C4218),
                            fontSize: 10.5,
                            height: 1.15,
                            fontWeight: FontWeight.w800,
                            letterSpacing: 0.2 + (1 - a) * 0.4,
                          ),
                        ),
                      ],
                    ],
                  ),
                ),
              ),
            ),
          ),
        ),
      ),
    );
  }
}

// ─────────────────────────────────────────────────────────────
// 06 环轨居中：选中项永远滑到正中间，两侧沿椭圆轨道聚拢变暗。
// ─────────────────────────────────────────────────────────────

class OrbitDock extends StatelessWidget {
  const OrbitDock({
    super.key,
    required this.index,
    required this.onSelect,
    required this.onAdd,
  });

  final int index;
  final ValueChanged<int> onSelect;
  final VoidCallback onAdd;

  @override
  Widget build(BuildContext context) {
    return NavWithAdd(
      height: 88,
      onAdd: onAdd,
      nav: LiquidGlass(
        borderRadius: BorderRadius.circular(38),
        tint: const Color(0xFF2A2438),
        opacity: 0.95,
        gloss: 0.9,
        padding: EdgeInsets.zero,
        shadowColor: const Color(0xFF171023),
        shadowBlur: 26,
        child: SizedBox(
          height: 80,
          child: ClipRRect(
            borderRadius: BorderRadius.circular(38),
            child: IndexedTransition(
              index: index,
              duration: const Duration(milliseconds: 460),
              curve: Curves.easeOutBack,
              builder: (context, t, from, to) {
                return LayoutBuilder(
                  builder: (context, constraints) {
                    final w = constraints.maxWidth;
                    final position = from + (to - from) * t;
                    return Stack(
                      clipBehavior: Clip.hardEdge,
                      children: [
                        Positioned.fill(
                          child: CustomPaint(
                            painter: const _OrbitRailPainter(),
                          ),
                        ),
                        Positioned(
                          left: w / 2 - 75,
                          top: 0,
                          width: 150,
                          height: 80,
                          child: DecoratedBox(
                            decoration: BoxDecoration(
                              gradient: RadialGradient(
                                colors: [
                                  const Color(0xFFCCB4EF)
                                      .withValues(alpha: 0.24),
                                  const Color(0xFFCCB4EF).withValues(alpha: 0),
                                ],
                              ),
                            ),
                          ),
                        ),
                        for (var i = 0; i < 5; i++)
                          _OrbitItem(
                            tab: appDockTabs[i],
                            position: i - position,
                            selected: i == index,
                            width: w,
                            onTap: () {
                              HapticFeedback.selectionClick();
                              onSelect(i);
                            },
                          ),
                      ],
                    );
                  },
                );
              },
            ),
          ),
        ),
      ),
    );
  }
}

class _OrbitRailPainter extends CustomPainter {
  const _OrbitRailPainter();

  @override
  void paint(Canvas canvas, Size size) {
    final center = Offset(size.width / 2, 92);
    for (final inset in [0.0, 16.0]) {
      final rect = Rect.fromCenter(
        center: center,
        width: size.width * (1.08 - inset / size.width),
        height: 112 - inset,
      );
      canvas.drawOval(
        rect,
        Paint()
          ..style = PaintingStyle.stroke
          ..strokeWidth = 1.1
          ..color = Colors.white.withValues(alpha: inset == 0 ? 0.12 : 0.06),
      );
    }
  }

  @override
  bool shouldRepaint(covariant _OrbitRailPainter oldDelegate) => false;
}

class _OrbitItem extends StatelessWidget {
  const _OrbitItem({
    required this.tab,
    required this.position,
    required this.selected,
    required this.width,
    required this.onTap,
  });

  final AppDockTab tab;
  final double position;
  final bool selected;
  final double width;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    final d = position.abs();
    final scale = (1 - math.min(0.26, d * 0.105)).clamp(0.0, 1.0).toDouble();
    final opacity = (1 - math.min(0.46, d * 0.2)).clamp(0.0, 1.0).toDouble();
    final dx = width / 2 + position * (width / 5 - 2) - 30;
    final top = 17.0 + math.min(25.0, d * 7.5);
    final labelOpacity = (1 - d * 2.2).clamp(0.0, 1.0).toDouble();
    return Positioned(
      left: dx,
      top: top,
      width: 60,
      height: 54,
      child: Opacity(
        opacity: opacity,
        child: Transform.scale(
          scale: scale,
          alignment: Alignment.topCenter,
          child: Semantics(
            button: true,
            selected: selected,
            label: tab.label,
            child: GestureDetector(
              behavior: HitTestBehavior.opaque,
              onTap: onTap,
              child: Column(
                mainAxisSize: MainAxisSize.min,
                children: [
                  Icon(
                    selected ? tab.selectedIcon : tab.icon,
                    size: 22,
                    color: selected
                        ? const Color(0xFFF3ECFF)
                        : const Color(0xFFCFC5DC),
                  ),
                  const SizedBox(height: 2),
                  Opacity(
                    opacity: labelOpacity,
                    child: Text(
                      tab.label,
                      maxLines: 1,
                      style: const TextStyle(
                        fontSize: 11,
                        height: 1.1,
                        fontWeight: FontWeight.w800,
                        color: Color(0xFFE5D8FF),
                        letterSpacing: 0.3,
                      ),
                    ),
                  ),
                ],
              ),
            ),
          ),
        ),
      ),
    );
  }
}

// ─────────────────────────────────────────────────────────────
// 07 抽屉书签：五张彩色索引片从收纳条里抽出来，选中那张带出名字。
// ─────────────────────────────────────────────────────────────

const _bookmarkColors = [
  Color(0xFF9FCABA),
  Color(0xFFECC28F),
  Color(0xFF97B6EB),
  Color(0xFFED9A86),
  Color(0xFFC1AAE3),
];

class BookmarkDock extends StatelessWidget {
  const BookmarkDock({
    super.key,
    required this.index,
    required this.onSelect,
    required this.onAdd,
  });

  final int index;
  final ValueChanged<int> onSelect;
  final VoidCallback onAdd;

  @override
  Widget build(BuildContext context) {
    return NavWithAdd(
      height: 90,
      onAdd: onAdd,
      nav: IndexedTransition(
        index: index,
        duration: const Duration(milliseconds: 420),
        builder: (context, t, from, to) {
          return Stack(
            children: [
              Positioned(
                left: 0,
                right: 0,
                bottom: 0,
                height: 56,
                child: LiquidGlass(
                  borderRadius: BorderRadius.circular(24),
                  tint: const Color(0xFFF0EFE8),
                  opacity: 0.84,
                  gloss: 0.85,
                  shadowBlur: 22,
                  child: const Align(
                    alignment: Alignment.bottomCenter,
                    child: Padding(
                      padding: EdgeInsets.only(bottom: 7),
                      child: SizedBox(
                        width: 32,
                        height: 3,
                        child: DecoratedBox(
                          decoration: BoxDecoration(
                            color: Color(0x22656D68),
                            borderRadius: BorderRadius.all(Radius.circular(99)),
                          ),
                        ),
                      ),
                    ),
                  ),
                ),
              ),
              Positioned.fill(
                child: Padding(
                  padding: const EdgeInsets.symmetric(horizontal: 5),
                  child: Row(
                    crossAxisAlignment: CrossAxisAlignment.end,
                    children: [
                      for (var i = 0; i < 5; i++)
                        Expanded(
                          flex: (1000 + 360 * _weight(i, t, from, to)).round(),
                          child: Padding(
                            padding: const EdgeInsets.symmetric(horizontal: 2),
                            child: _BookmarkTab(
                              tab: appDockTabs[i],
                              color: _bookmarkColors[i],
                              amount: _weight(i, t, from, to),
                              onTap: () {
                                HapticFeedback.selectionClick();
                                onSelect(i);
                              },
                            ),
                          ),
                        ),
                    ],
                  ),
                ),
              ),
            ],
          );
        },
      ),
    );
  }
}

class _BookmarkTab extends StatelessWidget {
  const _BookmarkTab({
    required this.tab,
    required this.color,
    required this.amount,
    required this.onTap,
  });

  final AppDockTab tab;
  final Color color;
  final double amount;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    final a = amount.clamp(0.0, 1.0);
    final height = 53 + 29 * a;
    final tilt = (1 - a) * 0.025;
    return Semantics(
      button: true,
      selected: a > 0.5,
      label: tab.label,
      child: Align(
        alignment: Alignment.bottomCenter,
        child: Padding(
          padding: const EdgeInsets.only(bottom: 4),
          child: Transform.rotate(
            angle: tilt,
            alignment: Alignment.bottomCenter,
            child: GestureDetector(
              behavior: HitTestBehavior.opaque,
              onTap: onTap,
              child: SizedBox(
                height: height,
                width: double.infinity,
                child: DecoratedBox(
                  decoration: BoxDecoration(
                    borderRadius: const BorderRadius.vertical(
                      top: Radius.circular(18),
                      bottom: Radius.circular(11),
                    ),
                    gradient: LinearGradient(
                      begin: Alignment.topCenter,
                      end: Alignment.bottomCenter,
                      colors: [
                        Color.lerp(color, Colors.white, 0.3)!,
                        color,
                        Color.lerp(color, const Color(0xFF283137), 0.11)!,
                      ],
                    ),
                    border: Border.all(
                      color: Colors.white.withValues(alpha: 0.68),
                      width: 1.2,
                    ),
                    boxShadow: [
                      if (a > 0.5)
                        BoxShadow(
                          color: color.withValues(alpha: 0.28),
                          blurRadius: 10 + 5 * a,
                          offset: const Offset(0, 4),
                          spreadRadius: -4,
                        ),
                    ],
                  ),
                  child: FittedBox(
                    fit: BoxFit.scaleDown,
                    child: Padding(
                      padding: const EdgeInsets.symmetric(horizontal: 5),
                      child: Column(
                        mainAxisSize: MainAxisSize.min,
                        mainAxisAlignment: MainAxisAlignment.center,
                        children: [
                          Icon(
                            a > 0.5 ? tab.selectedIcon : tab.icon,
                            size: 21,
                            color: const Color(0xFF26323A),
                          ),
                          if (a > 0.2)
                            Opacity(
                              opacity: ((a - 0.2) / 0.8).clamp(0.0, 1.0),
                              child: Text(
                                tab.label,
                                maxLines: 1,
                                style: const TextStyle(
                                  color: Color(0xFF26323A),
                                  fontSize: 10.5,
                                  height: 1.15,
                                  fontWeight: FontWeight.w800,
                                ),
                              ),
                            ),
                        ],
                      ),
                    ),
                  ),
                ),
              ),
            ),
          ),
        ),
      ),
    );
  }
}
