import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:liquid_glass_widgets/liquid_glass_widgets.dart';

/// 底栏容器：左边是可变的五格导航，右边固定保留「记一笔」。
///
/// 左边是官方 GlassTabBar，右边保留「记一笔」圆形按钮。
/// 两者并排，底栏高度和页面底部留白都保持一致。
class NavWithAdd extends StatelessWidget {
  NavWithAdd({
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
            SizedBox(width: 8),
            Padding(
              padding: EdgeInsets.only(bottom: 3),
              child: _AddButton(onTap: onAdd, enabled: enabled),
            ),
          ],
        ),
      ),
    );
  }
}

class _AddButton extends StatelessWidget {
  _AddButton({required this.onTap, required this.enabled});

  final VoidCallback onTap;
  final bool enabled;

  @override
  Widget build(BuildContext context) {
    final accent = Theme.of(context).colorScheme.primary;
    final foreground = Theme.of(context).colorScheme.onPrimary;
    return Semantics(
      button: true,
      label: '记一笔',
      child: GlassButton.custom(
        onTap: () {
          HapticFeedback.lightImpact();
          onTap();
        },
        width: 58,
        height: 58,
        label: '记一笔',
        excludeFromSemantics: true,
        shape: LiquidRoundedSuperellipse(borderRadius: 30),
        color: accent,
        tintColor: accent,
        style: GlassButtonStyle.prominent,
        surfaceStyle: GlassSurfaceStyle.solid,
        stretch: 0.55,
        interactionScale: 0.96,
        enabled: enabled,
        child: Column(
          mainAxisAlignment: MainAxisAlignment.center,
          children: [
            Icon(
              Icons.add_rounded,
              size: 22,
              color: foreground.withValues(alpha: enabled ? 1 : 0.65),
            ),
            Text(
              '记一笔',
              style: TextStyle(
                fontSize: 10,
                height: 1.1,
                fontWeight: FontWeight.w800,
                color: foreground.withValues(alpha: enabled ? 1 : 0.65),
              ),
            ),
          ],
        ),
      ),
    );
  }
}
