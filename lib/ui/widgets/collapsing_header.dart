import 'package:flutter/material.dart';

import '../../core/theme.dart';
import 'liquid_glass.dart';

/// 页面的大标题在往下滚时“折”成一枚贴在顶部的玻璃胶囊。
///
/// 它不是 AppBar，不占布局高度：滚回顶部就淡出收起来，
/// 往下超过一小段后淡入。页面自己的大标题和滚动位置都不会被打断。
class CollapsingHeader extends StatefulWidget {
  const CollapsingHeader({
    super.key,
    required this.child,
    required this.title,
    this.trailing,
    this.threshold = 78,
  });

  final Widget child;
  final String title;
  final Widget? trailing;

  /// 滚动超过这个像素后，小胶囊标题出现。
  final double threshold;

  @override
  State<CollapsingHeader> createState() => _CollapsingHeaderState();
}

class _CollapsingHeaderState extends State<CollapsingHeader> {
  bool _collapsed = false;

  bool _onScroll(ScrollNotification notification) {
    // 只跟随页面最外层列表，里面的横向列表或嵌套滚动不参与。
    if (notification.depth != 0 || notification.metrics.axis != Axis.vertical) {
      return false;
    }
    final next = notification.metrics.pixels > widget.threshold;
    if (next != _collapsed) {
      setState(() => _collapsed = next);
    }
    return false;
  }

  @override
  Widget build(BuildContext context) {
    final topPadding = MediaQuery.paddingOf(context).top;
    return NotificationListener<ScrollNotification>(
      onNotification: _onScroll,
      child: Stack(
        children: [
          Positioned.fill(child: widget.child),
          Positioned(
            top: topPadding + 6,
            left: 14,
            right: 14,
            child: IgnorePointer(
              ignoring: !_collapsed,
              child: ExcludeSemantics(
                excluding: !_collapsed,
                child: AnimatedSlide(
                  offset: _collapsed ? Offset.zero : const Offset(0, -0.22),
                  duration: const Duration(milliseconds: 230),
                  curve: Curves.easeOutCubic,
                  child: AnimatedOpacity(
                    opacity: _collapsed ? 1 : 0,
                    duration: const Duration(milliseconds: 180),
                    curve: Curves.easeOut,
                    child: LiquidGlass(
                      padding: const EdgeInsets.fromLTRB(16, 8, 8, 8),
                      borderRadius: BorderRadius.circular(24),
                      tint: Colors.white,
                      opacity: 0.62,
                      shadowBlur: 18,
                      gloss: 1.15,
                      child: Row(
                        children: [
                          Expanded(
                            child: Text(
                              widget.title,
                              maxLines: 1,
                              overflow: TextOverflow.ellipsis,
                              style: const TextStyle(
                                fontSize: 15,
                                fontWeight: FontWeight.w800,
                                letterSpacing: -0.2,
                                color: AppColors.ink,
                              ),
                            ),
                          ),
                          if (widget.trailing != null) ...[
                            const SizedBox(width: 6),
                            widget.trailing!,
                          ],
                        ],
                      ),
                    ),
                  ),
                ),
              ),
            ),
          ),
        ],
      ),
    );
  }
}
