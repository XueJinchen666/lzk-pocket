import 'package:flutter/material.dart';

import '../../core/format.dart';
import '../../core/logic.dart';
import '../../core/theme.dart';
import '../../data/store.dart';
import 'agent_sticker.dart';
import 'common.dart';
import 'soft_card.dart';

/// 首页的“本周战绩”卡：把存钱、预算和出勤压缩成一张 HUD。
class WeeklyReportCard extends StatelessWidget {
  const WeeklyReportCard({super.key, required this.store, required this.onTap});

  final AppStore store;
  final VoidCallback onTap;

  static Color gradeColor(String grade) {
    switch (grade) {
      case 'S':
        return AppColors.amber;
      case 'A':
        return AppColors.mint;
      case 'B':
        return AppColors.blue;
      case 'C':
        return AppColors.coral;
      default:
        return AppColors.inkSoft;
    }
  }

  @override
  Widget build(BuildContext context) {
    final grade = store.weekGrade;
    final accent = gradeColor(grade);
    final currentWeek = weekStart(DateTime.now());
    final weekLabel =
        '${shortMonthDay(currentWeek)} - ${shortMonthDay(currentWeek.add(const Duration(days: 6)))}';

    return Material(
      color: AppColors.navy,
      borderRadius: BorderRadius.circular(24),
      clipBehavior: Clip.antiAlias,
      child: InkWell(
        onTap: onTap,
        child: Stack(
          children: [
            Positioned.fill(child: CustomPaint(painter: _HudLinesPainter())),
            Positioned(
              right: -26,
              top: -22,
              child: Transform.rotate(
                angle: -0.22,
                child: Container(
                  width: 120,
                  height: 54,
                  color: AppColors.coral.withValues(alpha: 0.16),
                ),
              ),
            ),
            Padding(
              padding: const EdgeInsets.fromLTRB(17, 15, 17, 15),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Row(
                    children: [
                      const Pill(
                        text: 'WEEK',
                        color: Color(0xFFF4EBDC),
                        background: Color(0x1AFFFFFF),
                        icon: Icons.gps_fixed_rounded,
                      ),
                      const Spacer(),
                      Text(
                        weekLabel,
                        style: const TextStyle(
                          fontSize: 10,
                          fontWeight: FontWeight.w600,
                          color: Color(0x99F4EBDC),
                        ),
                      ),
                    ],
                  ),
                  const SizedBox(height: 12),
                  Row(
                    crossAxisAlignment: CrossAxisAlignment.center,
                    children: [
                      Text(
                        grade,
                        style: TextStyle(
                          fontSize: 52,
                          height: 1,
                          fontWeight: FontWeight.w900,
                          letterSpacing: -2,
                          color: accent,
                        ),
                      ),
                      const SizedBox(width: 11),
                      Expanded(
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            const Text(
                              '本周战绩',
                              style: TextStyle(
                                fontSize: 14.5,
                                fontWeight: FontWeight.w800,
                                color: Color(0xFFF4EBDC),
                              ),
                            ),
                            const SizedBox(height: 3),
                            Text(
                              weeklyGradeComment(grade),
                              maxLines: 2,
                              overflow: TextOverflow.ellipsis,
                              style: const TextStyle(
                                fontSize: 10.5,
                                height: 1.4,
                                color: Color(0xB3F4EBDC),
                              ),
                            ),
                          ],
                        ),
                      ),
                      AgentSticker(
                        grade == 'S'
                            ? 'ace'
                            : grade == 'A'
                            ? 'full'
                            : grade == 'B'
                            ? 'yay'
                            : 'economy',
                        size: 52,
                      ),
                    ],
                  ),
                  const SizedBox(height: 12),
                  Divider(
                    height: 1,
                    color: Colors.white.withValues(alpha: 0.12),
                  ),
                  const SizedBox(height: 10),
                  Row(
                    children: [
                      _WeekStat(label: '收入', value: yuan(store.weekIncome)),
                      _WeekStat(label: '支出', value: yuan(store.weekExpense)),
                      _WeekStat(
                        label: '存下',
                        value: yuan(store.weekSavings),
                        color: store.weekSavings >= 0
                            ? AppColors.mint
                            : const Color(0xFFFFB4B4),
                      ),
                    ],
                  ),
                  const SizedBox(height: 9),
                  Row(
                    children: [
                      _MiniTag(
                        icon: Icons.calendar_today_rounded,
                        text: '出勤 ${store.weekRecordDays}/7',
                      ),
                      const SizedBox(width: 8),
                      _MiniTag(
                        icon: Icons.back_hand_outlined,
                        text: '收手 ${store.weekResistedUrges} 次',
                      ),
                      const Spacer(),
                      const Text(
                        '看战绩',
                        style: TextStyle(
                          fontSize: 10.5,
                          fontWeight: FontWeight.w700,
                          color: AppColors.amber,
                        ),
                      ),
                      const Icon(
                        Icons.chevron_right_rounded,
                        size: 16,
                        color: AppColors.amber,
                      ),
                    ],
                  ),
                ],
              ),
            ),
          ],
        ),
      ),
    );
  }
}

class _WeekStat extends StatelessWidget {
  const _WeekStat({required this.label, required this.value, this.color});

  final String label;
  final String value;
  final Color? color;

  @override
  Widget build(BuildContext context) {
    return Expanded(
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text(
            label,
            style: const TextStyle(
              fontSize: 9.5,
              fontWeight: FontWeight.w600,
              color: Color(0x99F4EBDC),
            ),
          ),
          const SizedBox(height: 2),
          FittedBox(
            fit: BoxFit.scaleDown,
            alignment: Alignment.centerLeft,
            child: Text(
              value,
              style: TextStyle(
                fontSize: 13,
                fontWeight: FontWeight.w800,
                color: color ?? const Color(0xFFF4EBDC),
              ),
            ),
          ),
        ],
      ),
    );
  }
}

class _MiniTag extends StatelessWidget {
  const _MiniTag({required this.icon, required this.text});

  final IconData icon;
  final String text;

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 7, vertical: 4),
      decoration: BoxDecoration(
        color: Colors.white.withValues(alpha: 0.07),
        borderRadius: BorderRadius.circular(8),
      ),
      child: Row(
        mainAxisSize: MainAxisSize.min,
        children: [
          Icon(icon, size: 11, color: const Color(0xB3F4EBDC)),
          const SizedBox(width: 3),
          Text(
            text,
            style: const TextStyle(
              fontSize: 9.5,
              fontWeight: FontWeight.w600,
              color: Color(0xB3F4EBDC),
            ),
          ),
        ],
      ),
    );
  }
}

class _HudLinesPainter extends CustomPainter {
  @override
  void paint(Canvas canvas, Size size) {
    final paint = Paint()
      ..color = Colors.white.withValues(alpha: 0.035)
      ..strokeWidth = 1;
    for (var x = -size.height; x < size.width; x += 34) {
      canvas.drawLine(
        Offset(x.toDouble(), size.height),
        Offset(x + size.height, 0),
        paint,
      );
    }
  }

  @override
  bool shouldRepaint(covariant CustomPainter oldDelegate) => false;
}

/// 打开本周战绩详情。
Future<void> showWeeklyReportSheet(BuildContext context, AppStore store) {
  return showModalBottomSheet<void>(
    context: context,
    isScrollControlled: true,
    useSafeArea: true,
    backgroundColor: AppColors.surface,
    constraints: const BoxConstraints(maxWidth: 620),
    builder: (sheetContext) => _WeeklyReportSheet(store: store),
  );
}

class _WeeklyReportSheet extends StatelessWidget {
  const _WeeklyReportSheet({required this.store});

  final AppStore store;

  @override
  Widget build(BuildContext context) {
    final grade = store.weekGrade;
    final color = WeeklyReportCard.gradeColor(grade);
    final sticker = grade == 'S'
        ? 'ace'
        : grade == 'A'
        ? 'full'
        : grade == 'B'
        ? 'yay'
        : grade == 'C'
        ? 'economy'
        : 'shh';
    final weekStartDay = weekStart(DateTime.now());
    final recordedDays = store.weekRecords
        .map((record) => dayStart(record.createdAt))
        .toSet();

    return SafeArea(
      top: false,
      child: SingleChildScrollView(
        padding: const EdgeInsets.fromLTRB(22, 0, 22, 26),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            const SheetHandle(),
            Row(
              children: [
                const Expanded(
                  child: Text(
                    '本周战绩',
                    style: TextStyle(
                      fontSize: 22,
                      fontWeight: FontWeight.w800,
                      color: AppColors.ink,
                    ),
                  ),
                ),
                IconButton(
                  onPressed: () => Navigator.of(context).pop(),
                  icon: const Icon(Icons.close_rounded),
                  tooltip: '关闭',
                ),
              ],
            ),
            const Text(
              '每周一张 看看这周打得怎么样',
              style: TextStyle(fontSize: 12.5, color: AppColors.inkSoft),
            ),
            const SizedBox(height: 16),
            SoftCard(
              color: AppColors.navy,
              borderColor: Colors.transparent,
              child: Row(
                children: [
                  Text(
                    grade,
                    style: TextStyle(
                      fontSize: 58,
                      height: 1,
                      fontWeight: FontWeight.w900,
                      color: color,
                    ),
                  ),
                  const SizedBox(width: 10),
                  Expanded(
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        const Text(
                          '本周评级',
                          style: TextStyle(
                            fontSize: 12,
                            color: Color(0xB3F4EBDC),
                          ),
                        ),
                        const SizedBox(height: 4),
                        Text(
                          weeklyGradeComment(grade),
                          style: const TextStyle(
                            fontSize: 11.5,
                            height: 1.5,
                            color: Color(0xFFF4EBDC),
                          ),
                        ),
                      ],
                    ),
                  ),
                  AgentSticker(sticker, size: 64),
                ],
              ),
            ),
            const SizedBox(height: 14),
            Row(
              children: [
                Expanded(
                  child: _StatBox(
                    label: '本周收入',
                    value: yuan(store.weekIncome),
                    color: AppColors.mintInk,
                  ),
                ),
                const SizedBox(width: 8),
                Expanded(
                  child: _StatBox(
                    label: '本周支出',
                    value: yuan(store.weekExpense),
                    color: AppColors.coralInk,
                  ),
                ),
                const SizedBox(width: 8),
                Expanded(
                  child: _StatBox(
                    label: '本周存下',
                    value: yuan(store.weekSavings),
                    color: AppColors.ink,
                  ),
                ),
              ],
            ),
            const SizedBox(height: 18),
            const Text(
              '本周出勤',
              style: TextStyle(
                fontSize: 13,
                fontWeight: FontWeight.w800,
                color: AppColors.ink,
              ),
            ),
            const SizedBox(height: 10),
            Row(
              mainAxisAlignment: MainAxisAlignment.spaceBetween,
              children: [
                for (var i = 0; i < 7; i++)
                  _DayDot(
                    label: weekday(weekStartDay.add(Duration(days: i))),
                    recorded: recordedDays.contains(
                      dayStart(weekStartDay.add(Duration(days: i))),
                    ),
                    today: sameDay(
                      weekStartDay.add(Duration(days: i)),
                      DateTime.now(),
                    ),
                  ),
              ],
            ),
            const SizedBox(height: 18),
            SoftCard(
              color: AppColors.surfaceAlt,
              child: Column(
                children: [
                  Row(
                    children: [
                      const Text(
                        '本周零食预算',
                        style: TextStyle(
                          fontSize: 12.5,
                          fontWeight: FontWeight.w700,
                          color: AppColors.inkSoft,
                        ),
                      ),
                      const Spacer(),
                      Text(
                        '${yuan(store.weekSnackSpent)} / ${yuan(store.settings.weeklyBudget)}',
                        style: const TextStyle(
                          fontSize: 12,
                          fontWeight: FontWeight.w800,
                          color: AppColors.ink,
                        ),
                      ),
                    ],
                  ),
                  const SizedBox(height: 9),
                  ClipRRect(
                    borderRadius: BorderRadius.circular(99),
                    child: LinearProgressIndicator(
                      value: store.weekSnackRatio.clamp(0.0, 1.0),
                      minHeight: 8,
                      backgroundColor: AppColors.surface,
                      valueColor: AlwaysStoppedAnimation(
                        store.weekSnackRatio >= 1
                            ? AppColors.coral
                            : AppColors.amber,
                      ),
                    ),
                  ),
                  const SizedBox(height: 8),
                  Row(
                    children: [
                      Text(
                        '收手 ${store.weekResistedUrges} 次',
                        style: const TextStyle(
                          fontSize: 11,
                          color: AppColors.inkSoft,
                        ),
                      ),
                      const Spacer(),
                      Text(
                        store.weekSavingsRate < 0
                            ? '这周超支了'
                            : '存钱率 ${percent(store.weekSavingsRate)}',
                        style: const TextStyle(
                          fontSize: 11,
                          color: AppColors.inkSoft,
                        ),
                      ),
                    ],
                  ),
                ],
              ),
            ),
            const SizedBox(height: 18),
            SizedBox(
              width: double.infinity,
              child: FilledButton(
                onPressed: () => Navigator.of(context).pop(),
                child: const Text('继续打下一回合'),
              ),
            ),
          ],
        ),
      ),
    );
  }
}

class _StatBox extends StatelessWidget {
  const _StatBox({
    required this.label,
    required this.value,
    required this.color,
  });

  final String label;
  final String value;
  final Color color;

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 11),
      decoration: BoxDecoration(
        color: AppColors.surface,
        borderRadius: BorderRadius.circular(16),
        border: Border.all(color: AppColors.line),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text(
            label,
            style: const TextStyle(fontSize: 9.5, color: AppColors.hint),
          ),
          const SizedBox(height: 4),
          FittedBox(
            fit: BoxFit.scaleDown,
            alignment: Alignment.centerLeft,
            child: Text(
              value,
              style: TextStyle(
                fontSize: 14,
                fontWeight: FontWeight.w800,
                color: color,
              ),
            ),
          ),
        ],
      ),
    );
  }
}

class _DayDot extends StatelessWidget {
  const _DayDot({
    required this.label,
    required this.recorded,
    required this.today,
  });

  final String label;
  final bool recorded;
  final bool today;

  @override
  Widget build(BuildContext context) {
    return Column(
      children: [
        Container(
          width: 32,
          height: 32,
          decoration: BoxDecoration(
            color: recorded ? AppColors.coral : AppColors.surface,
            shape: BoxShape.circle,
            border: Border.all(
              color: today ? AppColors.coral : AppColors.line,
              width: today ? 1.6 : 1,
            ),
          ),
          child: Center(
            child: recorded
                ? const Icon(Icons.check_rounded, size: 17, color: Colors.white)
                : Text(
                    '·',
                    style: TextStyle(
                      color: today ? AppColors.coral : AppColors.hint,
                      fontWeight: FontWeight.w900,
                    ),
                  ),
          ),
        ),
        const SizedBox(height: 4),
        Text(
          label,
          style: TextStyle(
            fontSize: 9.5,
            fontWeight: today ? FontWeight.w800 : FontWeight.w500,
            color: today ? AppColors.coralInk : AppColors.hint,
          ),
        ),
      ],
    );
  }
}
