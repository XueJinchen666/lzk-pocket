import 'dart:async';
import 'dart:math' as math;
import 'dart:ui' show ImageFilter;

import 'package:flutter/material.dart';
import 'package:liquid_glass_widgets/liquid_glass_widgets.dart';

import '../../core/theme.dart';

/// 全 App 共用的背景：奶油底上漂着几团慢慢流动的柔光云。
///
/// 液态玻璃需要“底下有东西”才看得出通透感。这里不用图片，
/// 只用径向渐变画柔光，避免增加包体，也不会有网络资源。
/// 六团颜色以 36 秒为周期轻轻游动，玻璃卡片下面的颜色会随呼吸变化，
/// 但速度足够慢，不会抢正文的注意力。
class GlassAmbientBackground extends StatefulWidget {
  const GlassAmbientBackground({super.key});

  @override
  State<GlassAmbientBackground> createState() => _GlassAmbientBackgroundState();
}

class _GlassAmbientBackgroundState extends State<GlassAmbientBackground> {
  // 背景只负责慢慢变色，不需要每秒重画 60 次。5 次/秒足够顺滑，
  // 可以省下大量全屏渐变和后续玻璃采样/合成的开销。
  Timer? _timer;
  double _phase = 0;

  @override
  void initState() {
    super.initState();
    _timer = Timer.periodic(const Duration(milliseconds: 200), (_) {
      if (!mounted || MediaQuery.disableAnimationsOf(context)) return;
      setState(() => _phase = (_phase + 0.2 / 36) % 1.0);
    });
  }

  @override
  void dispose() {
    _timer?.cancel();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final still = MediaQuery.disableAnimationsOf(context);
    return IgnorePointer(
      child: RepaintBoundary(
        child: CustomPaint(
          painter: _FluidCloudPainter(
            time: still ? 0 : _phase,
            still: still,
          ),
          child: const SizedBox.expand(),
        ),
      ),
    );
  }
}

class _FluidCloudPainter extends CustomPainter {
  const _FluidCloudPainter({required this.time, required this.still});

  final double time;
  final bool still;

  /// 六团云的颜色、位置、大小和漂移幅度。
  static const _clouds =
      <
        ({
          Color color,
          Alignment alignment,
          double size,
          double opacity,
          double phase,
          double driftX,
          double driftY,
        })
      >[
        // 中央的浅白光让正文始终清楚，不会被边缘颜色压住。
        (
          color: Color(0xFFFFFCF6),
          alignment: Alignment(0.05, -0.05),
          size: 470,
          opacity: 0.62,
          phase: 0.00,
          driftX: 10,
          driftY: 16,
        ),
        (
          color: Color(0xFFE6A0AB),
          alignment: Alignment(-0.98, -0.82),
          size: 390,
          opacity: 0.42,
          phase: 0.18,
          driftX: 22,
          driftY: 18,
        ),
        (
          color: Color(0xFF83C7B4),
          alignment: Alignment(1.05, -0.16),
          size: 360,
          opacity: 0.37,
          phase: 0.37,
          driftX: 16,
          driftY: 25,
        ),
        (
          color: Color(0xFFA99BDD),
          alignment: Alignment(-0.8, 0.68),
          size: 390,
          opacity: 0.31,
          phase: 0.55,
          driftX: 24,
          driftY: 20,
        ),
        (
          color: Color(0xFFF0BD82),
          alignment: Alignment(0.95, 0.9),
          size: 340,
          opacity: 0.29,
          phase: 0.72,
          driftX: 15,
          driftY: 24,
        ),
        (
          color: Color(0xFFB3D9E5),
          alignment: Alignment(0.16, -1.02),
          size: 280,
          opacity: 0.24,
          phase: 0.88,
          driftX: 18,
          driftY: 14,
        ),
      ];

  @override
  void paint(Canvas canvas, Size size) {
    final rect = Offset.zero & size;
    // 奶油底：四个方向微微偏粉、偏薄荷、偏紫，像晨光里的窗。
    canvas.drawRect(
      rect,
      Paint()
        ..shader = const LinearGradient(
          begin: Alignment.topLeft,
          end: Alignment.bottomRight,
          colors: [
            Color(0xFFF9F1E9),
            Color(0xFFEEF5F1),
            Color(0xFFF5ECF3),
            Color(0xFFF8F1E6),
          ],
          stops: [0, 0.34, 0.68, 1],
        ).createShader(rect),
    );

    for (final cloud in _clouds) {
      final wave = still ? 0.0 : math.sin((time + cloud.phase) * math.pi * 2);
      final counter = still
          ? 0.0
          : math.cos((time * 0.8 + cloud.phase * 1.3) * math.pi * 2);
      // 复刻原来 Align 的布局：大光团可以一部分飘出屏幕边缘。
      final cx =
          size.width / 2 +
          (size.width - cloud.size) * cloud.alignment.x / 2 +
          wave * cloud.driftX;
      final cy =
          size.height / 2 +
          (size.height - cloud.size) * cloud.alignment.y / 2 +
          counter * cloud.driftY;
      final breathe = still ? 1.0 : 1 + 0.065 * wave;
      final radius = cloud.size * 0.5 * breathe;
      final center = Offset(cx, cy);
      final paint = Paint()
        ..shader = RadialGradient(
          colors: [
            cloud.color.withValues(alpha: cloud.opacity),
            cloud.color.withValues(alpha: cloud.opacity * 0.62),
            cloud.color.withValues(alpha: 0),
          ],
          stops: const [0, 0.42, 1],
        ).createShader(Rect.fromCircle(center: center, radius: radius));
      canvas.drawCircle(center, radius, paint);
    }
  }

  @override
  bool shouldRepaint(covariant _FluidCloudPainter oldDelegate) =>
      oldDelegate.time != time || oldDelegate.still != still;
}

/// 液态玻璃容器。
///
/// - 通透感来自半透明渐变 + 镜面高光 + 渐亮描边，不依赖实时背景模糊。
///   实时模糊（BackdropFilter）在安卓上每帧都要读回屏幕内容，滚动和页面
///   转场时会明显掉帧；对一台学生用的手机来说，流畅比“炫技”更重要。
/// - 四角使用超椭圆（连续曲率）裁切，比普通圆角更接近 iOS 的观感。
/// - 上方有一层很轻的镜面反光，边缘用渐变高光描边。
class LiquidGlass extends StatelessWidget {
  const LiquidGlass({
    super.key,
    required this.child,
    this.borderRadius = const BorderRadius.all(Radius.circular(24)),
    this.padding,
    this.tint = Colors.white,
    this.opacity = 0.50,
    this.borderColor,
    this.borderWidth = 1.1,
    this.shadow = true,
    this.shadowColor,
    this.shadowBlur = 24,
    this.onTap,
    this.gloss = 1.1,
    this.backdropBlur = 0,
  });

  final Widget child;
  final BorderRadiusGeometry borderRadius;
  final EdgeInsetsGeometry? padding;
  final Color tint;
  final double opacity;
  final Color? borderColor;
  final double borderWidth;
  final bool shadow;
  final Color? shadowColor;
  final double shadowBlur;
  final VoidCallback? onTap;

  /// 镜面反光的强度，0 表示关闭。默认 1。
  final double gloss;

  /// 可选的实时背景模糊。默认关闭（列表里大量使用会掉帧）；
  /// 只给面积很小的底栏、镜片这类“真磨砂”关键位置按需打开。
  final double backdropBlur;

  bool get _isDark => tint.computeLuminance() < 0.25;

  @override
  Widget build(BuildContext context) {
    final dark = _isDark;
    final a = opacity.clamp(0.0, 1.0);
    final top = Color.lerp(tint, Colors.white, dark ? 0.10 : 0.24)!;
    final bottom = Color.lerp(tint, Colors.black, dark ? 0.12 : 0.02)!;
    final shape = RoundedSuperellipseBorder(borderRadius: borderRadius);

    Widget content = Container(
      padding: padding,
      decoration: BoxDecoration(
        borderRadius: borderRadius,
        gradient: LinearGradient(
          begin: Alignment.topLeft,
          end: Alignment.bottomRight,
          colors: [
            top.withValues(alpha: (a + (dark ? 0.02 : 0.13)).clamp(0.0, 1.0)),
            tint.withValues(alpha: a),
            bottom.withValues(
              alpha: (a - (dark ? 0.01 : 0.10)).clamp(0.0, 1.0),
            ),
          ],
          stops: const [0, 0.46, 1],
        ),
      ),
      child: child,
    );

    content = CustomPaint(
      foregroundPainter: _GlassFinishPainter(
        borderRadius: borderRadius,
        dark: dark,
        borderColor: borderColor,
        borderWidth: borderWidth,
        gloss: gloss,
      ),
      child: content,
    );

    Widget surface = ClipPath(
      clipper: ShapeBorderClipper(shape: shape),
      child: content,
    );

    if (backdropBlur > 0) {
      surface = ClipPath(
        clipper: ShapeBorderClipper(shape: shape),
        child: BackdropFilter(
          filter: ImageFilter.blur(sigmaX: backdropBlur, sigmaY: backdropBlur),
          child: surface,
        ),
      );
    }

    if (shadow) {
      final color = shadowColor ?? (dark ? Colors.black : AppColors.navy);
      surface = DecoratedBox(
        decoration: BoxDecoration(
          borderRadius: borderRadius,
          boxShadow: [
            BoxShadow(
              color: color.withValues(alpha: dark ? 0.19 : 0.075),
              blurRadius: shadowBlur,
              offset: Offset(0, dark ? 14 : 10),
              spreadRadius: -4,
            ),
            // 第二层贴近物体的接触阴影，让玻璃像真的“浮起来”。
            BoxShadow(
              color: color.withValues(alpha: dark ? 0.10 : 0.045),
              blurRadius: 5,
              offset: const Offset(0, 2),
            ),
          ],
        ),
        child: surface,
      );
    }

    if (onTap == null) return surface;
    return Semantics(
      button: true,
      child: _GlassPressable(onTap: onTap!, child: surface),
    );
  }
}

/// 点按时轻轻缩一下再弹回来。比 Material 水波纹更接近 iOS 的手感。
class _GlassPressable extends StatefulWidget {
  const _GlassPressable({required this.onTap, required this.child});

  final VoidCallback onTap;
  final Widget child;

  @override
  State<_GlassPressable> createState() => _GlassPressableState();
}

class _GlassPressableState extends State<_GlassPressable> {
  bool _pressed = false;

  void _setPressed(bool value) {
    if (_pressed == value || !mounted) return;
    setState(() => _pressed = value);
  }

  @override
  Widget build(BuildContext context) {
    return GestureDetector(
      behavior: HitTestBehavior.opaque,
      onTapDown: (_) => _setPressed(true),
      onTapUp: (_) => _setPressed(false),
      onTapCancel: () => _setPressed(false),
      onTap: widget.onTap,
      child: AnimatedScale(
        scale: _pressed ? 0.955 : 1,
        duration: _pressed
            ? const Duration(milliseconds: 90)
            : const Duration(milliseconds: 360),
        curve: _pressed ? Curves.easeOutCubic : Curves.easeOutBack,
        child: widget.child,
      ),
    );
  }
}

/// 画两层：先铺镜面反光，再沿超椭圆边缘描一圈渐变高光。
class _GlassFinishPainter extends CustomPainter {
  const _GlassFinishPainter({
    required this.borderRadius,
    required this.dark,
    required this.borderColor,
    required this.borderWidth,
    required this.gloss,
  });

  final BorderRadiusGeometry borderRadius;
  final bool dark;
  final Color? borderColor;
  final double borderWidth;
  final double gloss;

  @override
  void paint(Canvas canvas, Size size) {
    if (size.isEmpty) return;
    final rect = Offset.zero & size;

    if (gloss > 0) {
      final sheen = Paint()
        ..shader = RadialGradient(
          center: const Alignment(-0.72, -0.92),
          radius: 1.18,
          colors: [
            Colors.white.withValues(alpha: (dark ? 0.14 : 0.33) * gloss),
            Colors.white.withValues(alpha: (dark ? 0.045 : 0.11) * gloss),
            Colors.white.withValues(alpha: 0),
          ],
          stops: const [0, 0.42, 1],
        ).createShader(rect);
      canvas.drawRect(rect, sheen);

      // 左上到右下的窄光带，像打在玻璃上的一束光。
      final streak = Paint()
        ..shader = LinearGradient(
          begin: Alignment.topLeft,
          end: const Alignment(0.28, 0.62),
          colors: [
            Colors.white.withValues(alpha: (dark ? 0.07 : 0.16) * gloss),
            Colors.white.withValues(alpha: 0),
          ],
          stops: const [0, 0.55],
        ).createShader(rect);
      canvas.drawRect(rect, streak);
    }

    if (borderWidth <= 0 || borderColor == Colors.transparent) return;

    final inset = borderWidth / 2;
    final borderRect = rect.deflate(inset);
    if (borderRect.isEmpty) return;
    final path = RoundedSuperellipseBorder(borderRadius: borderRadius)
        .getOuterPath(borderRect);
    final base =
        borderColor ?? Colors.white.withValues(alpha: dark ? 0.43 : 0.85);
    final bright = Color.lerp(base, Colors.white, dark ? 0.34 : 0.66)!;
    final dim = base.withValues(alpha: base.a * (dark ? 0.25 : 0.26));
    final paint = Paint()
      ..style = PaintingStyle.stroke
      ..strokeWidth = borderWidth
      ..shader = LinearGradient(
        begin: Alignment.topLeft,
        end: Alignment.bottomRight,
        colors: [bright, base, dim],
        stops: const [0, 0.42, 1],
      ).createShader(rect);
    canvas.drawPath(path, paint);
  }

  @override
  bool shouldRepaint(covariant _GlassFinishPainter oldDelegate) {
    return oldDelegate.dark != dark ||
        oldDelegate.borderColor != borderColor ||
        oldDelegate.borderWidth != borderWidth ||
        oldDelegate.borderRadius != borderRadius ||
        oldDelegate.gloss != gloss;
  }
}

/// 设置页、冷静清单这类二级页面自带的静态柔光底。
///
/// 它们原来直接使用透明的 Scaffold，页面切换时会透出上一页，看起来像残影。
/// 给路由自己铺一层不透明的柔光底，既遮住上一页，也省掉重复的全屏云动画。
class GlassRouteCanvas extends StatelessWidget {
  const GlassRouteCanvas({super.key, required this.child});

  final Widget child;

  @override
  Widget build(BuildContext context) {
    return DecoratedBox(
      decoration: const BoxDecoration(
        gradient: LinearGradient(
          begin: Alignment.topLeft,
          end: Alignment.bottomRight,
          colors: [
            Color(0xFFF9F4F0),
            Color(0xFFF1F7F3),
            Color(0xFFFAF2F4),
          ],
          stops: [0, 0.55, 1],
        ),
      ),
      child: child,
    );
  }
}

/// 二级页面的“Q 弹滚入”路由。
///
/// 不用 Cupertino 的推入式转场：那个会滑出半透明残影。这里用
/// easeOutBack 的轻微冲刺＋回弹，像果冻被推上来后稳住。
/// 页面本身是不透明的柔光底，所以回弹过程中看不到旧页面。
Route<T> glassPageRoute<T>({required WidgetBuilder builder}) {
  return PageRouteBuilder<T>(
    transitionDuration: const Duration(milliseconds: 460),
    reverseTransitionDuration: const Duration(milliseconds: 300),
    pageBuilder: (context, animation, secondaryAnimation) =>
        GlassRouteCanvas(child: builder(context)),
    transitionsBuilder: (context, animation, secondaryAnimation, child) {
      final curved = CurvedAnimation(
        parent: animation,
        curve: Curves.easeOutBack,
        reverseCurve: Curves.easeInCubic,
      );
      return SlideTransition(
        position: Tween<Offset>(
          begin: const Offset(0, 0.055),
          end: Offset.zero,
        ).animate(curved),
        child: ScaleTransition(
          scale: Tween<double>(begin: 0.94, end: 1).animate(curved),
          child: child,
        ),
      );
    },
  );
}

/// 统一打开液态玻璃底部弹窗。替代直接调用 showModalBottomSheet。
Future<T?> showGlassSheet<T>({
  required BuildContext context,
  required WidgetBuilder builder,
  BoxConstraints? constraints,
}) {
  // 用官方的自适应高度弹窗来承载所有底部面板：它自带液态玻璃的
  // 折射/高光/按压 Q 弹，和底栏、卡片共用 GlassPage 的渲染层。
  return GlassModalSheet.show<T>(
    context: context,
    // 官方 sheet 不自带 Material 祖先；补一层透明 Material，
    // 文字才会用主题里的干净样式，而不是带下划线的默认样式。
    builder: (sheetContext) => Material(
      type: MaterialType.transparency,
      child: ConstrainedBox(
        constraints: constraints ?? const BoxConstraints(),
        child: builder(sheetContext),
      ),
    ),
    detents: const {GlassSheetDetent.fitted},
    initialState: GlassSheetState.half,
    mode: GlassSheetMode.dismissible,
    showDragIndicator: false,
    topBorderRadius: 38,
    fullTopBorderRadius: 38,
    bottomBorderRadius: 38,
    fullBottomBorderRadius: 38,
    horizontalMargin: 0,
    bottomMargin: 8,
    padding: EdgeInsets.zero,
    barrierColor: AppColors.navy.withValues(alpha: 0.24),
    isDismissible: true,
    // 玻璃材质在 fitted 高度下也保留足够的奶油底色，避免正文与
    // 背后的页面叠在一起看不清。
    fillThreshold: 0.0,
    expandedColor: const Color(0xFFFDF9F2),
  );
}
