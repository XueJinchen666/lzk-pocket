import 'package:flutter/material.dart';
import 'package:liquid_glass_widgets/liquid_glass_widgets.dart';

import '../../core/theme.dart';
import 'liquid_glass.dart';

/// 全 App 统一的玻璃果冻卡片。需要点击时自动套一层透明手势。
///
/// 小卡片不开真实的背景模糊（列表里会太吃性能），而是用
/// 半透明渐变、柔光描边和内侧高光复刻 iOS 26 的液态玻璃质感。
class SoftCard extends StatelessWidget {
  const SoftCard({
    super.key,
    required this.child,
    this.padding = const EdgeInsets.all(18),
    this.color = AppColors.surface,
    this.radius = 22,
    this.onTap,
    this.borderColor,
  });

  final Widget child;
  final EdgeInsetsGeometry padding;
  final Color color;
  final double radius;
  final VoidCallback? onTap;
  final Color? borderColor;

  @override
  Widget build(BuildContext context) {
    // 日常的白色卡片走官方 GlassContainer（由 GlassPage 的共享渲染层
    // 批量绘制，省得每张卡片各开一层）。带语义色的深色 / 奶油卡片仍用
    // 本地 LiquidGlass 调色，保持原来的层次。
    if (color == AppColors.surface) {
      final glass = GlassContainer(
        padding: padding,
        shape: LiquidRoundedSuperellipse(borderRadius: radius),
        child: child,
      );
      if (onTap == null) return glass;
      return GestureDetector(
        behavior: HitTestBehavior.opaque,
        onTap: onTap,
        child: glass,
      );
    }

    final dark = color.computeLuminance() < 0.25;
    final transparentBorder = borderColor == Colors.transparent;
    final tint = color == AppColors.surface ? Colors.white : color;
    final opacity = dark
        ? 0.88
        : color == AppColors.surface
        ? 0.42
        : 0.40;

    return LiquidGlass(
      borderRadius: BorderRadius.circular(radius),
      padding: padding,
      tint: tint,
      opacity: opacity,
      shadowBlur: dark ? 28 : 20,
      shadowColor: dark ? AppColors.navy : AppColors.navy,
      gloss: 1.14,
      borderColor: transparentBorder
          ? Colors.transparent
          : borderColor ?? Colors.white.withValues(alpha: dark ? 0.30 : 0.84),
      onTap: onTap,
      child: child,
    );
  }
}
