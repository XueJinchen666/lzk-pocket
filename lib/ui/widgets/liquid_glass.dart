import 'dart:ui' as ui;

import 'package:flutter/material.dart';

import '../../core/theme.dart';

/// 全 App 共用的背景：奶油底上漂着几团柔光。
///
/// 液态玻璃需要“底下有东西”才看得出通透感。这里不用图片，
/// 只用径向渐变画柔光，避免增加包体，也不会有网络资源。
class GlassAmbientBackground extends StatelessWidget {
  const GlassAmbientBackground({super.key});

  @override
  Widget build(BuildContext context) {
    return IgnorePointer(
      child: RepaintBoundary(
        child: DecoratedBox(
          decoration: const BoxDecoration(
            gradient: LinearGradient(
              begin: Alignment.topLeft,
              end: Alignment.bottomRight,
              colors: [
                Color(0xFFF9F1E9),
                Color(0xFFEEF5F1),
                Color(0xFFF5ECF3),
                Color(0xFFF8F1E6),
              ],
              stops: [0, 0.34, 0.68, 1],
            ),
          ),
          child: Stack(
            fit: StackFit.expand,
            children: const [
              // 中央的浅白光让正文始终清楚，不会被边缘颜色压住。
              _Glow(
                color: Color(0xFFFFFCF6),
                alignment: Alignment(0.05, -0.05),
                size: 470,
                opacity: 0.62,
              ),
              _Glow(
                color: Color(0xFFE6A0AB),
                alignment: Alignment(-0.98, -0.82),
                size: 390,
                opacity: 0.42,
              ),
              _Glow(
                color: Color(0xFF83C7B4),
                alignment: Alignment(1.05, -0.16),
                size: 360,
                opacity: 0.37,
              ),
              _Glow(
                color: Color(0xFFA99BDD),
                alignment: Alignment(-0.8, 0.68),
                size: 390,
                opacity: 0.31,
              ),
              _Glow(
                color: Color(0xFFF0BD82),
                alignment: Alignment(0.95, 0.9),
                size: 340,
                opacity: 0.29,
              ),
              _Glow(
                color: Color(0xFFB3D9E5),
                alignment: Alignment(0.16, -1.02),
                size: 280,
                opacity: 0.24,
              ),
            ],
          ),
        ),
      ),
    );
  }
}

class _Glow extends StatelessWidget {
  const _Glow({
    required this.color,
    required this.alignment,
    required this.size,
    required this.opacity,
  });

  final Color color;
  final Alignment alignment;
  final double size;
  final double opacity;

  @override
  Widget build(BuildContext context) {
    return Align(
      alignment: alignment,
      child: Container(
        width: size,
        height: size,
        decoration: BoxDecoration(
          shape: BoxShape.circle,
          gradient: RadialGradient(
            colors: [
              color.withValues(alpha: opacity),
              color.withValues(alpha: opacity * 0.62),
              color.withValues(alpha: 0),
            ],
            stops: const [0, 0.42, 1],
          ),
        ),
      ),
    );
  }
}

/// 液态玻璃容器。
///
/// - [blur] 大于 0 时会对背后真实内容做模糊；卡片为了流畅默认不模糊，
///   只用半透明渐变 + 高光描边来做出果冻质感。
/// - 悬浮 Dock、记一笔按钮、顶部提示和深色主卡会开启真实模糊。
/// - 四角使用超椭圆（连续曲率）裁切，比普通圆角更接近 iOS 的观感。
/// - 上方有一层很轻的镜面反光，边缘用渐变高光描边。
class LiquidGlass extends StatelessWidget {
  const LiquidGlass({
    super.key,
    required this.child,
    this.borderRadius = const BorderRadius.all(Radius.circular(24)),
    this.padding,
    this.blur = 0,
    this.tint = Colors.white,
    this.opacity = 0.58,
    this.borderColor,
    this.borderWidth = 1.1,
    this.shadow = true,
    this.shadowColor,
    this.shadowBlur = 24,
    this.onTap,
    this.gloss = 1,
  });

  final Widget child;
  final BorderRadiusGeometry borderRadius;
  final EdgeInsetsGeometry? padding;
  final double blur;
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

    if (blur > 0) {
      content = BackdropFilter(
        filter: ui.ImageFilter.blur(sigmaX: blur, sigmaY: blur),
        child: content,
      );
    }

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
        scale: _pressed ? 0.972 : 1,
        duration: _pressed
            ? const Duration(milliseconds: 110)
            : const Duration(milliseconds: 300),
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

/// 底部弹窗的玻璃外壳。和 [showGlassSheet] 搭配使用。
class GlassSheetSurface extends StatelessWidget {
  const GlassSheetSurface({super.key, required this.child});

  final Widget child;

  @override
  Widget build(BuildContext context) {
    const radius = BorderRadius.vertical(top: Radius.circular(38));
    final shape = RoundedSuperellipseBorder(borderRadius: radius);

    final glass = ClipPath(
      clipper: ShapeBorderClipper(shape: shape),
      child: BackdropFilter(
        filter: ui.ImageFilter.blur(sigmaX: 32, sigmaY: 32),
        child: CustomPaint(
          foregroundPainter: const _GlassFinishPainter(
            borderRadius: radius,
            dark: false,
            borderColor: null,
            borderWidth: 1.25,
            gloss: 0.95,
          ),
          child: DecoratedBox(
            decoration: const BoxDecoration(
              gradient: LinearGradient(
                begin: Alignment.topLeft,
                end: Alignment.bottomRight,
                colors: [
                  Color(0xEAFFFDF9),
                  Color(0xE5F9F4EF),
                  Color(0xE8F5EFF4),
                ],
                stops: [0, 0.52, 1],
              ),
            ),
            child: child,
          ),
        ),
      ),
    );

    return DecoratedBox(
      decoration: BoxDecoration(
        borderRadius: radius,
        boxShadow: [
          BoxShadow(
            color: AppColors.navy.withValues(alpha: 0.17),
            blurRadius: 42,
            offset: const Offset(0, -10),
            spreadRadius: -4,
          ),
        ],
      ),
      child: glass,
    );
  }
}

/// 统一打开液态玻璃底部弹窗。替代直接调用 showModalBottomSheet。
Future<T?> showGlassSheet<T>({
  required BuildContext context,
  required WidgetBuilder builder,
  bool isScrollControlled = false,
  bool useSafeArea = true,
  BoxConstraints? constraints,
}) {
  return showModalBottomSheet<T>(
    context: context,
    isScrollControlled: isScrollControlled,
    useSafeArea: useSafeArea,
    backgroundColor: Colors.transparent,
    barrierColor: AppColors.navy.withValues(alpha: 0.24),
    elevation: 0,
    constraints: constraints,
    sheetAnimationStyle: const AnimationStyle(
      duration: Duration(milliseconds: 380),
      reverseDuration: Duration(milliseconds: 240),
    ),
    builder: (sheetContext) {
      return GlassSheetSurface(child: builder(sheetContext));
    },
  );
}
