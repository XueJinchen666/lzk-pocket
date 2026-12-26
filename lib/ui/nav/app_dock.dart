import 'package:flutter/material.dart';
import 'package:flutter/services.dart';

import 'dock_core.dart';
import 'dock_motion_styles.dart';
import 'dock_tap_styles.dart';

/// 按设置里的风格名生成底栏。
///
/// 外面统一包一层横向拖动：手指按住底栏左右划，预览会一格一格跟手过去，
/// 松手才真正提交。每个入口自己的点按手势不受影响——没有位移时由点按胜出，
/// 手指竖着划去滚页面时则交给页面滚动。
Widget buildAppDock({
  required DockStyle style,
  required int index,
  required ValueChanged<int> onSelect,
  required VoidCallback onAdd,
}) {
  return _DockScrubber(
    index: index,
    onSelect: onSelect,
    builder: (preview) => switch (style) {
      DockStyle.label => LabelDock(
        index: preview,
        onSelect: onSelect,
        onAdd: onAdd,
      ),
      DockStyle.island => IslandDock(
        index: preview,
        onSelect: onSelect,
        onAdd: onAdd,
      ),
      DockStyle.spring => SpringDock(
        index: preview,
        onSelect: onSelect,
        onAdd: onAdd,
      ),
      DockStyle.lens => LensDock(
        index: preview,
        onSelect: onSelect,
        onAdd: onAdd,
      ),
      DockStyle.flip => FlipDock(
        index: preview,
        onSelect: onSelect,
        onAdd: onAdd,
      ),
      DockStyle.orbit => OrbitDock(
        index: preview,
        onSelect: onSelect,
        onAdd: onAdd,
      ),
      DockStyle.bookmark => BookmarkDock(
        index: preview,
        onSelect: onSelect,
        onAdd: onAdd,
      ),
      DockStyle.spotlight => SpotlightDock(
        index: preview,
        onSelect: onSelect,
        onAdd: onAdd,
      ),
      DockStyle.split => SplitDock(
        index: preview,
        onSelect: onSelect,
        onAdd: onAdd,
      ),
      DockStyle.ink => InkDock(
        index: preview,
        onSelect: onSelect,
        onAdd: onAdd,
      ),
    },
  );
}

class _DockScrubber extends StatefulWidget {
  const _DockScrubber({
    required this.index,
    required this.onSelect,
    required this.builder,
  });

  final int index;
  final ValueChanged<int> onSelect;
  final Widget Function(int previewIndex) builder;

  @override
  State<_DockScrubber> createState() => _DockScrubberState();
}

class _DockScrubberState extends State<_DockScrubber> {
  int? _preview;

  void _update(double x, double navWidth) {
    if (navWidth <= 0) return;
    final next = ((x / navWidth) * appDockTabs.length).floor().clamp(
      0,
      appDockTabs.length - 1,
    );
    if (next == _preview) return;
    setState(() => _preview = next);
    if (next != widget.index) HapticFeedback.selectionClick();
  }

  void _end() {
    final target = _preview;
    if (target == null) return;
    setState(() => _preview = null);
    widget.onSelect(target);
  }

  void _cancel() {
    if (_preview != null) setState(() => _preview = null);
  }

  @override
  Widget build(BuildContext context) {
    return LayoutBuilder(
      builder: (context, constraints) {
        // NavWithAdd 右边固定留给「记一笔」：58 宽 + 8 间距。
        // 这里的宽度只算五个入口，手指落在记一笔上不会误切标签。
        final navWidth = (constraints.maxWidth - 66).clamp(1.0, 10000.0);
        return GestureDetector(
          behavior: HitTestBehavior.translucent,
          onHorizontalDragUpdate: (details) {
            final x = details.localPosition.dx;
            if (x >= navWidth) return;
            _update(x, navWidth);
          },
          onHorizontalDragEnd: (_) => _end(),
          onHorizontalDragCancel: _cancel,
          child: widget.builder(_preview ?? widget.index),
        );
      },
    );
  }
}
