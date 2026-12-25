import 'dart:ui' as ui;

import 'package:flutter/material.dart';

import '../../core/theme.dart';

/// 全 App 共用的背景：奶油底上漂着几团很淡的色雾。
///
/// 液态玻璃需要“底下有东西”才看得出通透感。这里不用图片，
/// 只用径向渐变画柔光，避免增加包体，也不会有网络资源。
class GlassAmbientBackground extends StatelessWidget {
  const GlassAmbientBackground({super.key});

  @override
  Widget build(BuildContext context) {
    return IgnorePointer(
      child: DecoratedBox(
        decoration: const BoxDecoration(
          gradient: LinearGradient(
            begin: Alignment.topLeft,
            end: Alignment.bottomRight,
            colors: [Color(0xFFF9F4EC), Color(0xFFF2F5F0), Color(0xFFF7EFF1)],
            stops: [0, 0.56, 1],
          ),
        ),
        child: Stack(
          fit: StackFit.expand,
          children: const [
            _Glow(
              color: Color(0xFFE6A2AA),
              alignment: Alignment(-0.95, -0.86),
              size: 330,
              opacity: 0.30,
            ),
            _Glow(
              color: Color(0xFF8FC8B6),
              alignment: Alignment(1.02, -0.18),
              size: 310,
              opacity: 0.27,
            ),
            _Glow(
              color: Color(0xFFB4A6DD),
              alignment: Alignment(-0.78, 0.66),
              size: 360,
              opacity: 0.21,
            ),
            _Glow(
              color: Color(0xFFF1C48D),
              alignment: Alignment(0.92, 0.9),
              size: 300,
              opacity: 0.20,
            ),
          ],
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
/// - 悬浮 Dock、记一笔按钮、顶部提示会开启真实模糊。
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
    this.borderWidth = 1,
    this.shadow = true,
    this.shadowColor,
    this.shadowBlur = 24,
    this.onTap,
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

  bool get _isDark => tint.computeLuminance() < 0.25;

  @override
  Widget build(BuildContext context) {
    final dark = _isDark;
    final a = opacity.clamp(0.0, 1.0);
    final top = Color.lerp(tint, Colors.white, dark ? 0.10 : 0.22)!;
    final bottom = Color.lerp(tint, Colors.black, dark ? 0.12 : 0.02)!;

    Widget surface = ClipRRect(
      borderRadius: borderRadius,
      child: BackdropFilter(
        filter: ui.ImageFilter.blur(sigmaX: blur, sigmaY: blur),
        child: Container(
          padding: padding,
          decoration: BoxDecoration(
            borderRadius: borderRadius,
            gradient: LinearGradient(
              begin: Alignment.topLeft,
              end: Alignment.bottomRight,
              colors: [
                top.withValues(
                  alpha: (a + (dark ? 0.02 : 0.10)).clamp(0.0, 1.0),
                ),
                tint.withValues(alpha: a),
                bottom.withValues(
                  alpha: (a - (dark ? 0.01 : 0.08)).clamp(0.0, 1.0),
                ),
              ],
              stops: const [0, 0.5, 1],
            ),
          ),
          foregroundDecoration: BoxDecoration(
            borderRadius: borderRadius,
            border: Border.all(
              color:
                  borderColor ??
                  Colors.white.withValues(alpha: dark ? 0.24 : 0.68),
              width: borderWidth,
            ),
            gradient: LinearGradient(
              begin: Alignment.topLeft,
              end: Alignment.center,
              colors: [
                Colors.white.withValues(alpha: dark ? 0.10 : 0.20),
                Colors.white.withValues(alpha: 0),
              ],
              stops: const [0, 0.58],
            ),
          ),
          child: child,
        ),
      ),
    );

    if (shadow) {
      final color = shadowColor ?? (dark ? Colors.black : AppColors.navy);
      surface = DecoratedBox(
        decoration: BoxDecoration(
          borderRadius: borderRadius,
          boxShadow: [
            BoxShadow(
              color: color.withValues(alpha: dark ? 0.20 : 0.085),
              blurRadius: shadowBlur,
              offset: Offset(0, dark ? 14 : 10),
              spreadRadius: -3,
            ),
          ],
        ),
        child: surface,
      );
    }

    if (onTap == null) return surface;
    return Semantics(
      button: true,
      child: GestureDetector(
        onTap: onTap,
        behavior: HitTestBehavior.opaque,
        child: surface,
      ),
    );
  }
}

/// 底部弹窗的玻璃外壳。和 [showGlassSheet] 搭配使用。
class GlassSheetSurface extends StatelessWidget {
  const GlassSheetSurface({super.key, required this.child});

  final Widget child;

  @override
  Widget build(BuildContext context) {
    return ClipRRect(
      borderRadius: const BorderRadius.vertical(top: Radius.circular(32)),
      child: BackdropFilter(
        filter: ui.ImageFilter.blur(sigmaX: 26, sigmaY: 26),
        child: DecoratedBox(
          decoration: BoxDecoration(
            gradient: const LinearGradient(
              begin: Alignment.topLeft,
              end: Alignment.bottomRight,
              colors: [Color(0xF5FFFDF9), Color(0xEEF7F1EA), Color(0xF1F4EEF1)],
            ),
            border: Border(
              top: BorderSide(
                color: Colors.white.withValues(alpha: 0.85),
                width: 1.2,
              ),
            ),
            boxShadow: [
              BoxShadow(
                color: AppColors.navy.withValues(alpha: 0.16),
                blurRadius: 30,
                offset: const Offset(0, -6),
              ),
            ],
          ),
          child: child,
        ),
      ),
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
    barrierColor: AppColors.navy.withValues(alpha: 0.26),
    elevation: 0,
    constraints: constraints,
    builder: (sheetContext) {
      return GlassSheetSurface(child: builder(sheetContext));
    },
  );
}
