import 'dart:math' as math;

import 'package:flutter/material.dart';

import '../../core/format.dart';
import '../../core/theme.dart';

/// 统一的细进度条。
class SoftProgressBar extends StatelessWidget {
  const SoftProgressBar({
    super.key,
    required this.value,
    this.color = AppColors.primary,
    this.background = AppColors.surfaceAlt,
    this.height = 9,
  });

  final double value;
  final Color color;
  final Color background;
  final double height;

  @override
  Widget build(BuildContext context) {
    return ClipRRect(
      borderRadius: BorderRadius.circular(height),
      child: LinearProgressIndicator(
        value: value.clamp(0.0, 1.0),
        minHeight: height,
        backgroundColor: background,
        color: color,
      ),
    );
  }
}

/// 饼图的一瓣。
class SpendingSlice {
  const SpendingSlice({
    required this.label,
    required this.value,
    required this.color,
  });

  final String label;
  final double value;
  final Color color;
}

/// 手写环形图，不引入 fl_chart。
/// 只用画弧 + 圆角进度，数据量很小，性能足够。
class SpendingDonut extends StatelessWidget {
  const SpendingDonut({
    super.key,
    required this.slices,
    required this.total,
    this.size = 176,
  });

  final List<SpendingSlice> slices;
  final double total;
  final double size;

  @override
  Widget build(BuildContext context) {
    return Semantics(
      label: '本月支出分类饼图，共 ${yuan(total)}',
      child: SizedBox(
        width: size,
        height: size,
        child: Stack(
          alignment: Alignment.center,
          children: [
            CustomPaint(
              size: Size.square(size),
              painter: _DonutPainter(slices: slices, total: total),
            ),
            Column(
              mainAxisSize: MainAxisSize.min,
              children: [
                Text(
                  '本月支出',
                  style: TextStyle(
                    fontSize: 11.5,
                    fontWeight: FontWeight.w600,
                    color: AppColors.hint,
                  ),
                ),
                const SizedBox(height: 4),
                Padding(
                  padding: const EdgeInsets.symmetric(horizontal: 26),
                  child: FittedBox(
                    fit: BoxFit.scaleDown,
                    child: Text(
                      yuan(total),
                      maxLines: 1,
                      style: const TextStyle(
                        fontSize: 20,
                        fontWeight: FontWeight.w800,
                        color: AppColors.ink,
                      ),
                    ),
                  ),
                ),
              ],
            ),
          ],
        ),
      ),
    );
  }
}

class _DonutPainter extends CustomPainter {
  _DonutPainter({required this.slices, required this.total});

  final List<SpendingSlice> slices;
  final double total;

  @override
  void paint(Canvas canvas, Size size) {
    final center = Offset(size.width / 2, size.height / 2);
    final radius = size.shortestSide / 2 - 14;
    const stroke = 24.0;

    final base = Paint()
      ..style = PaintingStyle.stroke
      ..strokeWidth = stroke
      ..color = AppColors.surfaceAlt
      ..strokeCap = StrokeCap.butt;
    canvas.drawCircle(center, radius, base);

    if (total <= 0 || slices.isEmpty) return;

    var start = -math.pi / 2;
    final gap = slices.length > 1 ? 0.035 : 0.0;
    for (final slice in slices) {
      final sweep = slice.value / total * math.pi * 2;
      if (sweep <= 0) continue;
      final paint = Paint()
        ..style = PaintingStyle.stroke
        ..strokeWidth = stroke
        ..strokeCap = StrokeCap.butt
        ..color = slice.color;
      canvas.drawArc(
        Rect.fromCircle(center: center, radius: radius),
        start + gap / 2,
        math.max(0.006, sweep - gap),
        false,
        paint,
      );
      start += sweep;
    }
  }

  @override
  bool shouldRepaint(covariant _DonutPainter oldDelegate) {
    if (oldDelegate.total != total) return true;
    if (oldDelegate.slices.length != slices.length) return true;
    for (var i = 0; i < slices.length; i++) {
      if (oldDelegate.slices[i].value != slices[i].value ||
          oldDelegate.slices[i].color != slices[i].color) {
        return true;
      }
    }
    return false;
  }
}
