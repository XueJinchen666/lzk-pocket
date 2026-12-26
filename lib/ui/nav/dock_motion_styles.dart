import 'dart:math' as math;

import 'package:flutter/material.dart';
import 'package:flutter/services.dart';

import '../widgets/liquid_glass.dart';
import 'dock_core.dart';

// 这一组是「有惯性感」的五款底栏：弹线落点、磨砂透镜、聚光追踪、
// 双岛开合、墨滴相连。共同点是选中指示物会跟着五个入口移动，
// 而不是只换一个图标颜色。
//
// 所有尺寸都是按 343～360 宽的手机底栏手调的，不依赖任何图片。
// 指针的拖动由 app_dock.dart 统一处理，所以点按和横拖都能用。

double _weight(int i, double t, int from, int to) {
  if (i == to) return t;
  if (i == from) return 1 - t;
  return 0;
}

double _smooth(double a, double b, double x) {
  final t = ((x - a) / (b - a)).clamp(0.0, 1.0);
  return t * t * (3 - 2 * t);
}

class _DockHit extends StatelessWidget {
  const _DockHit({
    required this.label,
    required this.selected,
    required this.onTap,
    required this.child,
  });

  final String label;
  final bool selected;
  final VoidCallback onTap;
  final Widget child;

  @override
  Widget build(BuildContext context) {
    return Semantics(
      button: true,
      selected: selected,
      label: label,
      child: ExcludeSemantics(
        child: GestureDetector(
          behavior: HitTestBehavior.opaque,
          onTap: () {
            HapticFeedback.selectionClick();
            onTap();
          },
          child: child,
        ),
      ),
    );
  }
}

// ─────────────────────────────────────────────────────────────
// 03 弹线落点：红珠沿着一条被拉弯的线移动，落地还会弹两下。
// ─────────────────────────────────────────────────────────────

class SpringDock extends StatelessWidget {
  const SpringDock({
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
      height: 84,
      onAdd: onAdd,
      nav: LiquidGlass(
        borderRadius: BorderRadius.circular(32),
        tint: const Color(0xFFFFF8F2),
        opacity: 0.84,
        gloss: 1.05,
        padding: const EdgeInsets.all(4),
        child: SizedBox(
          height: 68,
          child: IndexedTransition(
            index: index,
            duration: const Duration(milliseconds: 420),
            builder: (context, t, from, to) {
              return LayoutBuilder(
                builder: (context, constraints) {
                  final width = constraints.maxWidth;
                  final itemWidth = width / appDockTabs.length;
                  final v = from + (to - from) * t;
                  final beadX = (v + 0.5) * itemWidth;
                  final bow = math.sin(math.pi * t) * 12;
                  return Stack(
                    clipBehavior: Clip.none,
                    children: [
                      Positioned.fill(
                        child: IgnorePointer(
                          child: CustomPaint(
                            painter: _SpringPainter(beadX: beadX, bow: bow),
                          ),
                        ),
                      ),
                      Row(
                        children: [
                          for (var i = 0; i < appDockTabs.length; i++)
                            Expanded(
                              child: _SpringSlot(
                                tab: appDockTabs[i],
                                weight: _weight(i, t, from, to),
                                selected: i == index,
                                onTap: () => onSelect(i),
                              ),
                            ),
                        ],
                      ),
                    ],
                  );
                },
              );
            },
          ),
        ),
      ),
    );
  }
}

class _SpringSlot extends StatelessWidget {
  const _SpringSlot({
    required this.tab,
    required this.weight,
    required this.selected,
    required this.onTap,
  });

  final AppDockTab tab;
  final double weight;
  final bool selected;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    final w = weight.clamp(0.0, 1.0);
    return _DockHit(
      label: tab.label,
      selected: selected,
      onTap: onTap,
      child: Column(
        mainAxisAlignment: MainAxisAlignment.center,
        children: [
          Transform.translate(
            offset: Offset(0, -4 * w),
            child: Transform.scale(
              scale: 0.96 + 0.08 * w,
              child: Icon(
                w > 0.45 ? tab.selectedIcon : tab.icon,
                size: 22,
                color: Color.lerp(
                  const Color(0xFF2F2A28),
                  const Color(0xFFED4A2E),
                  w,
                ),
              ),
            ),
          ),
          const SizedBox(height: 2),
          Opacity(
            opacity: w,
            child: Text(
              tab.label,
              maxLines: 1,
              style: const TextStyle(
                fontSize: 10.5,
                height: 1.0,
                fontWeight: FontWeight.w700,
                color: Color(0xFFED4A2E),
              ),
            ),
          ),
        ],
      ),
    );
  }
}

class _SpringPainter extends CustomPainter {
  const _SpringPainter({required this.beadX, required this.bow});

  final double beadX;
  final double bow;

  @override
  void paint(Canvas canvas, Size size) {
    final base = size.height - 5;
    final path = Path();
    final sigma = math.max(size.width * 0.19, 30.0);
    for (var i = 0; i <= 44; i++) {
      final x = 12 + (size.width - 24) * i / 44;
      final d = (x - beadX) / sigma;
      final y = base - bow * math.exp(-d * d);
      if (i == 0) {
        path.moveTo(x, y);
      } else {
        path.lineTo(x, y);
      }
    }
    canvas.drawPath(
      path,
      Paint()
        ..color = const Color(0xFFF0C9BC)
        ..style = PaintingStyle.stroke
        ..strokeWidth = 2.4
        ..strokeCap = StrokeCap.round,
    );
    // 珠子的高光段
    canvas.drawLine(
      Offset(math.max(14, beadX - 22), base - bow),
      Offset(math.min(size.width - 14, beadX + 22), base - bow),
      Paint()
        ..color = const Color(0xFFED4A2E)
        ..strokeWidth = 3.2
        ..strokeCap = StrokeCap.round,
    );
    final bead = Offset(beadX, base - 6 - bow);
    canvas.drawCircle(bead, 5.4, Paint()..color = const Color(0x33B43C22));
    canvas.drawCircle(bead, 4.6, Paint()..color = const Color(0xFFED4A2E));
    canvas.drawCircle(
      bead,
      3.1,
      Paint()
        ..color = Colors.white.withValues(alpha: 0.9)
        ..style = PaintingStyle.stroke
        ..strokeWidth = 1.2,
    );
  }

  @override
  bool shouldRepaint(covariant _SpringPainter oldDelegate) =>
      oldDelegate.beadX != beadX || oldDelegate.bow != bow;
}

// ─────────────────────────────────────────────────────────────
// 04 磨砂透镜：选中入口在浅蓝玻璃透镜里放大，其余入口保持线稿。
// ─────────────────────────────────────────────────────────────

class LensDock extends StatelessWidget {
  const LensDock({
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
      height: 86,
      onAdd: onAdd,
      nav: LiquidGlass(
        borderRadius: BorderRadius.circular(36),
        // 白色透明玻璃底座：让背景的柔光透上来，像一块悬在空中的白玻璃。
        tint: Colors.white,
        opacity: 0.42,
        // 只在这一小块底栏上做实时磨砂；面积小、不拖累整个页面。
        backdropBlur: 18,
        gloss: 1.4,
        borderColor: Colors.white.withValues(alpha: 0.94),
        padding: const EdgeInsets.all(4),
        child: SizedBox(
          height: 72,
          child: IndexedTransition(
            index: index,
            duration: const Duration(milliseconds: 420),
            // easeOutBack 会稍稍冲过目标再弹回来，拖来拖去时更有弹性。
            curve: Curves.easeOutBack,
            builder: (context, t, from, to) {
              return LayoutBuilder(
                builder: (context, constraints) {
                  final width = constraints.maxWidth;
                  final itemWidth = width / appDockTabs.length;
                  final v = from + (to - from) * t;
                  // 回弹超过 1 的部分用来拉伸镜片，不要把它算进正弦波里。
                  final flow = math.sin(math.pi * t.clamp(0.0, 1.0));
                  final overshoot = (t - 1.0).clamp(0.0, 0.2);
                  final dir = to >= from ? 1.0 : -1.0;
                  final centerX = (v + 0.5) * itemWidth;
                  final lensW = 58 * (1 + 0.22 * flow + 0.12 * overshoot);
                  final lensH = 58 * (1 - 0.11 * flow - 0.05 * overshoot);
                  final lensIndex = v.round().clamp(0, 4);
                  return Stack(
                    clipBehavior: Clip.none,
                    children: [
                      Positioned.fill(
                        child: IgnorePointer(
                          child: CustomPaint(
                            painter: _LensAuraPainter(
                              centerX: centerX,
                              itemWidth: itemWidth,
                            ),
                          ),
                        ),
                      ),
                      Positioned.fill(
                        child: Row(
                          children: [
                            for (var i = 0; i < appDockTabs.length; i++)
                              Expanded(
                                child: _LensSlot(
                                  tab: appDockTabs[i],
                                  opacity: _smooth(0.56, 0.97, (i - v).abs()),
                                  selected: i == index,
                                  onTap: () => onSelect(i),
                                ),
                              ),
                          ],
                        ),
                      ),
                      Positioned(
                        left: centerX - lensW / 2,
                        top: (72 - lensH) / 2,
                        width: lensW,
                        height: lensH,
                        child: IgnorePointer(
                          child: _LensGlass(
                            icon: appDockTabs[lensIndex].selectedIcon,
                            flow: flow,
                            overshoot: overshoot,
                            dir: dir,
                          ),
                        ),
                      ),
                    ],
                  );
                },
              );
            },
          ),
        ),
      ),
    );
  }
}

class _LensSlot extends StatelessWidget {
  const _LensSlot({
    required this.tab,
    required this.opacity,
    required this.selected,
    required this.onTap,
  });

  final AppDockTab tab;
  final double opacity;
  final bool selected;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    return _DockHit(
      label: tab.label,
      selected: selected,
      onTap: onTap,
      child: Center(
        child: Opacity(
          opacity: opacity,
          child: Icon(tab.icon, size: 23, color: const Color(0xFF26436D)),
        ),
      ),
    );
  }
}

class _LensAuraPainter extends CustomPainter {
  const _LensAuraPainter({required this.centerX, required this.itemWidth});

  final double centerX;
  final double itemWidth;

  @override
  void paint(Canvas canvas, Size size) {
    final r = itemWidth * 1.05;
    final rect = Rect.fromCircle(center: Offset(centerX, 36), radius: r);
    canvas.drawOval(
      rect,
      Paint()
        ..shader = RadialGradient(
          colors: [
            Colors.white.withValues(alpha: 0.58),
            const Color(0xFF9BC5FF).withValues(alpha: 0.26),
            const Color(0xFF9BC5FF).withValues(alpha: 0),
          ],
          stops: const [0, 0.42, 1],
        ).createShader(rect),
    );
    // 底部一条很淡的流动光带，移动时最容易看出来。
    final band = Rect.fromLTWH(0, 57, size.width, 15);
    canvas.drawRect(
      band,
      Paint()
        ..shader = LinearGradient(
          colors: [
            const Color(0xFF9BC8FE).withValues(alpha: 0),
            Colors.white.withValues(alpha: 0.34),
            const Color(0xFFD6E7FF).withValues(alpha: 0.18),
            const Color(0xFF9BC8FE).withValues(alpha: 0),
          ],
        ).createShader(band),
    );
  }

  @override
  bool shouldRepaint(covariant _LensAuraPainter oldDelegate) =>
      oldDelegate.centerX != centerX || oldDelegate.itemWidth != itemWidth;
}

class _LensGlass extends StatefulWidget {
  const _LensGlass({
    required this.icon,
    required this.flow,
    required this.overshoot,
    required this.dir,
  });

  final IconData icon;
  final double flow;
  final double overshoot;
  final double dir;

  @override
  State<_LensGlass> createState() => _LensGlassState();
}

class _LensGlassState extends State<_LensGlass>
    with SingleTickerProviderStateMixin {
  late final AnimationController _idle = AnimationController(
    vsync: this,
    duration: const Duration(milliseconds: 16000),
  )..repeat();

  @override
  void dispose() {
    _idle.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return LayoutBuilder(
      builder: (context, constraints) {
        final size = constraints.biggest;
        return AnimatedBuilder(
          animation: _idle,
          builder: (context, _) {
            final twist = 0.34 + 0.18 * math.sin(_idle.value * math.pi * 2);
            return Stack(
              alignment: Alignment.center,
              children: [
                Positioned.fill(
                  child: CustomPaint(painter: _LensGlassPainter(twist: twist)),
                ),
                Transform.translate(
                  offset: Offset(
                    0.8 * widget.dir * widget.flow,
                    -1.2 * widget.flow - 1.2 * widget.overshoot,
                  ),
                  child: Transform.rotate(
                    angle: -0.12 * widget.dir * widget.flow,
                    child: Transform.scale(
                      scale: 1 - 0.10 * widget.flow - 0.05 * widget.overshoot,
                      child: Icon(
                        widget.icon,
                        size: math.min(size.width, size.height) * 0.53,
                        color: const Color(0xFF16325F),
                      ),
                    ),
                  ),
                ),
                // 左上角一小条反光，玻璃感就靠它。
                Positioned(
                  left: size.width * 0.21,
                  top: size.height * 0.14,
                  child: Transform.rotate(
                    angle: -0.30,
                    child: Container(
                      width: size.width * 0.25,
                      height: 3.0,
                      decoration: BoxDecoration(
                        color: Colors.white.withValues(alpha: 0.96),
                        borderRadius: BorderRadius.circular(3),
                        boxShadow: const [
                          BoxShadow(color: Color(0x66FFFFFF), blurRadius: 5),
                        ],
                      ),
                    ),
                  ),
                ),
              ],
            );
          },
        );
      },
    );
  }
}

class _LensGlassPainter extends CustomPainter {
  const _LensGlassPainter({required this.twist});

  final double twist;

  @override
  void paint(Canvas canvas, Size size) {
    final center = size.center(Offset.zero);
    final r = math.min(size.width, size.height) / 2;

    // 悬在玻璃底座上方的一圈软影子。
    canvas.drawOval(
      Rect.fromCenter(
        center: center.translate(0, 4.5),
        width: size.width * 0.93,
        height: size.height * 0.78,
      ),
      Paint()
        ..color = const Color(0x5217325A)
        ..maskFilter = const MaskFilter.blur(BlurStyle.normal, 7),
    );

    final disc = Rect.fromCenter(
      center: center,
      width: size.width - 3,
      height: size.height - 3,
    );
    // 镜片本体是透亮的白色，而不是蓝色实心球：从上往下能透出底下的颜色。
    canvas.drawOval(
      disc,
      Paint()
        ..shader = RadialGradient(
          center: const Alignment(-0.48, -0.52),
          radius: 1.38,
          colors: const [
            Color(0xFFFFFFFF),
            Color(0xFAFFFFFF),
            Color(0xD6EEF8FF),
            Color(0xEEFFFFFF),
            Color(0xFFFFFFFF),
          ],
          stops: const [0, 0.30, 0.63, 0.86, 1],
        ).createShader(disc),
    );

    canvas.save();
    canvas.clipPath(Path()..addOval(disc));
    // 右下角透出一点冰蓝折光，左上角再补一层白光。
    final cool = Rect.fromCircle(
      center: center.translate(size.width * 0.2, size.height * 0.22),
      radius: r * 0.82,
    );
    canvas.drawOval(
      cool,
      Paint()
        ..shader = RadialGradient(
          colors: const [Color(0x668DBAFF), Color(0x008DBAFF)],
        ).createShader(cool),
    );
    final whiteGlow = Rect.fromCircle(
      center: center.translate(-size.width * 0.17, -size.height * 0.2),
      radius: r * 0.66,
    );
    canvas.drawOval(
      whiteGlow,
      Paint()
        ..shader = RadialGradient(
          colors: const [Color(0xD9FFFFFF), Color(0x00FFFFFF)],
        ).createShader(whiteGlow),
    );
    canvas.restore();

    canvas.save();
    canvas.translate(center.dx, center.dy);
    canvas.rotate(twist);

    // 外圈亮边：白、冰蓝、深蓝交替，像一圈被光照到的玻璃切面。
    canvas.drawCircle(
      Offset.zero,
      r - 3,
      Paint()
        ..style = PaintingStyle.stroke
        ..strokeWidth = 1.7
        ..shader = const SweepGradient(
          colors: [
            Color(0xFFFFFFFF),
            Color(0x80FFFFFF),
            Color(0x8C1E355A),
            Color(0xCCFFFFFF),
            Color(0x66FFFFFF),
            Color(0xFFFFFFFF),
          ],
        ).createShader(Rect.fromCircle(center: Offset.zero, radius: r)),
    );
    // 内圈一层反光细环，让镜片有厚度。
    canvas.drawCircle(
      Offset.zero,
      r - 8,
      Paint()
        ..style = PaintingStyle.stroke
        ..strokeWidth = 1.1
        ..shader = const SweepGradient(
          colors: [
            Color(0x99FFFFFF),
            Color(0x00FFFFFF),
            Color(0x660F2A50),
            Color(0x88FFFFFF),
            Color(0x00FFFFFF),
            Color(0x99FFFFFF),
          ],
        ).createShader(Rect.fromCircle(center: Offset.zero, radius: r - 8)),
    );
    canvas.drawArc(
      Rect.fromCircle(center: Offset.zero, radius: r - 7),
      -2.3,
      1.25,
      false,
      Paint()
        ..color = Colors.white.withValues(alpha: 0.96)
        ..style = PaintingStyle.stroke
        ..strokeWidth = 2.2
        ..strokeCap = StrokeCap.round,
    );
    canvas.drawArc(
      Rect.fromCircle(center: Offset.zero, radius: r - 8),
      0.62,
      0.75,
      false,
      Paint()
        ..color = Colors.white.withValues(alpha: 0.42)
        ..style = PaintingStyle.stroke
        ..strokeWidth = 1.4
        ..strokeCap = StrokeCap.round,
    );
    canvas.restore();
  }

  @override
  bool shouldRepaint(covariant _LensGlassPainter oldDelegate) =>
      oldDelegate.twist != twist;
}

// ─────────────────────────────────────────────────────────────
// 08 聚光追踪：顶部一盏小灯，随着选中入口照亮底下的图标。
// ─────────────────────────────────────────────────────────────

class SpotlightDock extends StatelessWidget {
  const SpotlightDock({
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
      height: 80,
      onAdd: onAdd,
      nav: LiquidGlass(
        borderRadius: BorderRadius.circular(34),
        tint: const Color(0xFF17191F),
        opacity: 0.94,
        gloss: 0.95,
        padding: const EdgeInsets.all(4),
        child: SizedBox(
          height: 68,
          child: IndexedTransition(
            index: index,
            duration: const Duration(milliseconds: 380),
            builder: (context, t, from, to) {
              return LayoutBuilder(
                builder: (context, constraints) {
                  final width = constraints.maxWidth;
                  final itemWidth = width / appDockTabs.length;
                  final v = from + (to - from) * t;
                  final flow = math.sin(math.pi * t);
                  final lightX = (v + 0.5) * itemWidth;
                  return Stack(
                    children: [
                      Positioned.fill(
                        child: IgnorePointer(
                          child: CustomPaint(
                            painter: _SpotlightPainter(
                              lightX: lightX,
                              flow: flow,
                            ),
                          ),
                        ),
                      ),
                      Row(
                        children: [
                          for (var i = 0; i < appDockTabs.length; i++)
                            Expanded(
                              child: _SpotlightSlot(
                                tab: appDockTabs[i],
                                light: 1 - _smooth(0.2, 0.95, (i - v).abs()),
                                selected: i == index,
                                onTap: () => onSelect(i),
                              ),
                            ),
                        ],
                      ),
                    ],
                  );
                },
              );
            },
          ),
        ),
      ),
    );
  }
}

class _SpotlightSlot extends StatelessWidget {
  const _SpotlightSlot({
    required this.tab,
    required this.light,
    required this.selected,
    required this.onTap,
  });

  final AppDockTab tab;
  final double light;
  final bool selected;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    final k = light.clamp(0.0, 1.0);
    return _DockHit(
      label: tab.label,
      selected: selected,
      onTap: onTap,
      child: Column(
        mainAxisAlignment: MainAxisAlignment.center,
        children: [
          Transform.translate(
            offset: Offset(0, -4 * k),
            child: Transform.scale(
              scale: 0.94 + 0.12 * k,
              child: Icon(
                k > 0.55 ? tab.selectedIcon : tab.icon,
                size: 21,
                color: Color.lerp(const Color(0xFFA1A4B1), Colors.white, k),
              ),
            ),
          ),
          const SizedBox(height: 1),
          Opacity(
            opacity: _smooth(0.46, 0.94, k),
            child: Text(
              tab.label,
              style: const TextStyle(
                fontSize: 10,
                height: 1.05,
                fontWeight: FontWeight.w700,
                color: Color(0xFFC4CAFF),
              ),
            ),
          ),
        ],
      ),
    );
  }
}

class _SpotlightPainter extends CustomPainter {
  const _SpotlightPainter({required this.lightX, required this.flow});

  final double lightX;
  final double flow;

  @override
  void paint(Canvas canvas, Size size) {
    final beam = Path()
      ..moveTo(lightX - 8, 6)
      ..lineTo(lightX + 8, 6)
      ..lineTo(lightX + 25, size.height + 4)
      ..lineTo(lightX - 25, size.height + 4)
      ..close();
    final area = Rect.fromLTRB(0, 4, size.width, size.height + 4);
    canvas.drawPath(
      beam,
      Paint()
        ..shader = const LinearGradient(
          begin: Alignment.topCenter,
          end: Alignment.bottomCenter,
          colors: [Color(0x55A5B6FF), Color(0x2496A4FF), Color(0x00919BFF)],
        ).createShader(area),
    );
    final halo = Rect.fromCenter(
      center: Offset(lightX, 9),
      width: 86,
      height: 34,
    );
    canvas.drawOval(
      halo,
      Paint()
        ..shader = RadialGradient(
          colors: [
            const Color(0xFFB7BAFF).withValues(alpha: 0.46),
            const Color(0xFFB7BAFF).withValues(alpha: 0),
          ],
        ).createShader(halo),
    );
    final barW = 26 + 8 * flow;
    canvas.drawRRect(
      RRect.fromRectAndRadius(
        Rect.fromCenter(center: Offset(lightX, 4), width: barW, height: 3.2),
        const Radius.circular(3),
      ),
      Paint()..color = const Color(0xFFE4ECFF),
    );
  }

  @override
  bool shouldRepaint(covariant _SpotlightPainter oldDelegate) =>
      oldDelegate.lightX != lightX || oldDelegate.flow != flow;
}

// ─────────────────────────────────────────────────────────────
// 09 双岛开合：白色底座从中间分开，给浮起来的蓝色按钮让路。
// ─────────────────────────────────────────────────────────────

class SplitDock extends StatelessWidget {
  const SplitDock({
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
      height: 84,
      onAdd: onAdd,
      nav: SizedBox(
        height: 80,
        child: IndexedTransition(
          index: index,
          duration: const Duration(milliseconds: 430),
          builder: (context, t, from, to) {
            return LayoutBuilder(
              builder: (context, constraints) {
                final width = constraints.maxWidth;
                final itemWidth = width / appDockTabs.length;
                final v = from + (to - from) * t;
                final flow = math.sin(math.pi * t);
                final cx = (v + 0.5) * itemWidth;
                final halfGap = itemWidth * 0.42 + 5 * flow;
                final leftEnd = cx - halfGap;
                final rightStart = cx + halfGap;
                final selected = v.round().clamp(0, 4);
                return Stack(
                  clipBehavior: Clip.none,
                  children: [
                    if (leftEnd > 10)
                      Positioned(
                        left: 0,
                        width: leftEnd,
                        top: 6,
                        bottom: 4,
                        child: _splitIsland(),
                      ),
                    if (width - rightStart > 10)
                      Positioned(
                        left: rightStart,
                        right: 0,
                        top: 6,
                        bottom: 4,
                        child: _splitIsland(),
                      ),
                    Positioned.fill(
                      child: Row(
                        children: [
                          for (var i = 0; i < appDockTabs.length; i++)
                            Expanded(
                              child: _SplitSlot(
                                tab: appDockTabs[i],
                                opacity: _smooth(
                                  halfGap + 4,
                                  halfGap + 24,
                                  ((i + 0.5) * itemWidth - cx).abs(),
                                ),
                                selected: i == index,
                                onTap: () => onSelect(i),
                              ),
                            ),
                        ],
                      ),
                    ),
                    Positioned(
                      left: cx - 29,
                      top: 7 - 4 * flow,
                      width: 58,
                      height: 58,
                      child: IgnorePointer(
                        child: Transform.rotate(
                          angle: -0.10 * (to >= from ? 1 : -1) * flow,
                          child: Transform.scale(
                            scaleX: 1 + 0.12 * flow,
                            scaleY: 1 - 0.07 * flow,
                            child: _SplitOrb(
                              icon: appDockTabs[selected].selectedIcon,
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
      ),
    );
  }

  Widget _splitIsland() {
    return LiquidGlass(
      borderRadius: BorderRadius.circular(32),
      tint: const Color(0xFFF6FAFF),
      opacity: 0.9,
      gloss: 1.1,
      shadowBlur: 18,
      child: const SizedBox.expand(),
    );
  }
}

class _SplitSlot extends StatelessWidget {
  const _SplitSlot({
    required this.tab,
    required this.opacity,
    required this.selected,
    required this.onTap,
  });

  final AppDockTab tab;
  final double opacity;
  final bool selected;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    return _DockHit(
      label: tab.label,
      selected: selected,
      onTap: onTap,
      child: Center(
        child: Opacity(
          opacity: opacity,
          child: Icon(tab.icon, size: 23, color: const Color(0xFF293757)),
        ),
      ),
    );
  }
}

class _SplitOrb extends StatelessWidget {
  const _SplitOrb({required this.icon});

  final IconData icon;

  @override
  Widget build(BuildContext context) {
    return LiquidGlass(
      borderRadius: BorderRadius.circular(29),
      tint: const Color(0xFF3F7BEF),
      opacity: 0.96,
      gloss: 1.35,
      shadowColor: const Color(0xFF244DA2),
      shadowBlur: 18,
      borderColor: Colors.white.withValues(alpha: 0.35),
      child: Center(child: Icon(icon, size: 29, color: Colors.white)),
    );
  }
}

// ─────────────────────────────────────────────────────────────
// 10 墨滴相连：墨色圆点在选中处收圆，切换时被拉成一条墨迹。
// ─────────────────────────────────────────────────────────────

class InkDock extends StatelessWidget {
  const InkDock({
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
      height: 82,
      onAdd: onAdd,
      nav: LiquidGlass(
        borderRadius: BorderRadius.circular(34),
        tint: const Color(0xFFFAFAF7),
        opacity: 0.86,
        gloss: 1.05,
        padding: const EdgeInsets.all(4),
        child: SizedBox(
          height: 68,
          child: IndexedTransition(
            index: index,
            duration: const Duration(milliseconds: 460),
            curve: Curves.easeInOutCubic,
            builder: (context, t, from, to) {
              return LayoutBuilder(
                builder: (context, constraints) {
                  final width = constraints.maxWidth;
                  final itemWidth = width / appDockTabs.length;
                  double center(int i) => (i + 0.5) * itemWidth;
                  final trail = _smooth(0.30, 1.0, t);
                  final nose = _smooth(0.0, 0.76, t);
                  final x1 = center(from) + (center(to) - center(from)) * trail;
                  final x2 = center(from) + (center(to) - center(from)) * nose;
                  final lo = math.min(x1, x2);
                  final hi = math.max(x1, x2);
                  const top = 9.0;
                  const height = 50.0;
                  final rect = RRect.fromLTRBR(
                    lo - 24,
                    top,
                    hi + 24,
                    top + height,
                    const Radius.circular(25),
                  );
                  return Stack(
                    children: [
                      Positioned.fill(
                        child: IgnorePointer(
                          child: CustomPaint(
                            painter: _InkShadowPainter(rect: rect),
                          ),
                        ),
                      ),
                      Positioned.fill(
                        child: _InkIconRow(
                          color: const Color(0xFF282A2E),
                          onSelect: onSelect,
                          selected: index,
                        ),
                      ),
                      Positioned(
                        left: lo - 24,
                        top: top,
                        width: hi - lo + 48,
                        height: height,
                        child: IgnorePointer(
                          child: DecoratedBox(
                            decoration: BoxDecoration(
                              borderRadius: BorderRadius.circular(25),
                              gradient: const LinearGradient(
                                begin: Alignment.topCenter,
                                end: Alignment.bottomCenter,
                                colors: [Color(0xFF343537), Color(0xFF0B0C0F)],
                              ),
                            ),
                          ),
                        ),
                      ),
                      Positioned.fill(
                        child: IgnorePointer(
                          child: ClipPath(
                            clipper: _InkClipper(rect: rect),
                            child: _InkIconRow(
                              color: Colors.white,
                              onSelect: onSelect,
                              selected: index,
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
        ),
      ),
    );
  }
}

class _InkIconRow extends StatelessWidget {
  const _InkIconRow({
    required this.color,
    required this.onSelect,
    required this.selected,
  });

  final Color color;
  final ValueChanged<int> onSelect;
  final int selected;

  @override
  Widget build(BuildContext context) {
    return Row(
      children: [
        for (var i = 0; i < appDockTabs.length; i++)
          Expanded(
            child: _DockHit(
              label: appDockTabs[i].label,
              selected: i == selected,
              onTap: () => onSelect(i),
              child: Center(
                child: Icon(appDockTabs[i].icon, size: 22, color: color),
              ),
            ),
          ),
      ],
    );
  }
}

class _InkShadowPainter extends CustomPainter {
  const _InkShadowPainter({required this.rect});

  final RRect rect;

  @override
  void paint(Canvas canvas, Size size) {
    final r = rect.shift(const Offset(0, 4));
    canvas.drawRRect(
      r,
      Paint()
        ..color = const Color(0x221C1F22)
        ..maskFilter = const MaskFilter.blur(BlurStyle.normal, 7),
    );
  }

  @override
  bool shouldRepaint(covariant _InkShadowPainter oldDelegate) =>
      oldDelegate.rect != rect;
}

class _InkClipper extends CustomClipper<Path> {
  const _InkClipper({required this.rect});

  final RRect rect;

  @override
  Path getClip(Size size) => Path()..addRRect(rect);

  @override
  bool shouldReclip(covariant _InkClipper oldClipper) =>
      oldClipper.rect != rect;
}
