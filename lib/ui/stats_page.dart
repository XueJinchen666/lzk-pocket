import 'package:flutter/material.dart';

import '../app_scope.dart';
import '../core/format.dart';
import '../core/theme.dart';
import '../data/catalog.dart';
import '../data/models.dart';
import 'widgets/charts.dart';
import 'widgets/collapsing_header.dart';
import 'widgets/common.dart';
import 'widgets/record_calendar.dart';
import 'widgets/soft_card.dart';

/// 统计页只做两件事：本月收支汇总、支出分类饼图。
/// 不堆报表，也不出现“资产”“负债”这类词。
class StatsPage extends StatelessWidget {
  const StatsPage({super.key});

  @override
  Widget build(BuildContext context) {
    final store = AppScope.of(context);
    final now = DateTime.now();
    final monthRecords = store.monthRecords;
    final income = store.monthIncome;
    final expense = store.monthExpense;
    final saved = income - expense;

    final byCategory = <String, double>{};
    for (final record in monthRecords) {
      if (record.isIncome) continue;
      byCategory.update(
        record.category,
        (value) => value + record.amount,
        ifAbsent: () => record.amount,
      );
    }
    final entries = byCategory.entries.toList()
      ..sort((a, b) => b.value.compareTo(a.value));
    final slices = entries
        .map(
          (entry) => SpendingSlice(
            label: entry.key,
            value: entry.value,
            color: categoryFor(entry.key, RecordType.expense).color,
          ),
        )
        .toList();

    return CollapsingHeader(
      title: '统计',
      child: SafeArea(
        bottom: false,
        child: ListView(
          padding: const EdgeInsets.only(bottom: 150),
          children: [
            PageHeader(
              title: '统计',
              subtitle: '${monthLabel(now)} 只看这个月',
              padding: const EdgeInsets.fromLTRB(20, 16, 20, 8),
            ),
            Padding(
              padding: const EdgeInsets.fromLTRB(20, 4, 20, 0),
              child: SoftCard(
                padding: const EdgeInsets.fromLTRB(18, 17, 18, 15),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Row(
                      children: [
                        const Text(
                          '本月收支',
                          style: TextStyle(
                            fontSize: 14,
                            fontWeight: FontWeight.w800,
                            color: AppColors.ink,
                          ),
                        ),
                        const Spacer(),
                        Pill(
                          text: monthLabel(now),
                          icon: Icons.calendar_today_rounded,
                        ),
                      ],
                    ),
                    const SizedBox(height: 18),
                    Row(
                      children: [
                        Expanded(
                          child: _MonthFigure(
                            label: '收入',
                            value: income,
                            color: AppColors.mintInk,
                            icon: Icons.south_west_rounded,
                          ),
                        ),
                        Container(width: 1, height: 42, color: AppColors.line),
                        Expanded(
                          child: _MonthFigure(
                            label: '支出',
                            value: expense,
                            color: AppColors.coralInk,
                            icon: Icons.north_east_rounded,
                          ),
                        ),
                      ],
                    ),
                    const SizedBox(height: 16),
                    const Divider(height: 1),
                    const SizedBox(height: 13),
                    Row(
                      children: [
                        Icon(
                          saved >= 0
                              ? Icons.savings_outlined
                              : Icons.sentiment_neutral_rounded,
                          size: 17,
                          color: AppColors.inkSoft,
                        ),
                        const SizedBox(width: 7),
                        Text(
                          saved >= 0 ? '这个月存下' : '这个月多花了',
                          style: const TextStyle(
                            fontSize: 12,
                            fontWeight: FontWeight.w600,
                            color: AppColors.inkSoft,
                          ),
                        ),
                        const Spacer(),
                        Text(
                          yuan(saved.abs()),
                          style: TextStyle(
                            fontSize: 16,
                            fontWeight: FontWeight.w800,
                            color: saved >= 0
                                ? AppColors.mintInk
                                : AppColors.coralInk,
                          ),
                        ),
                      ],
                    ),
                    if (income > 0) ...[
                      const SizedBox(height: 5),
                      Text(
                        '存钱率 ${percent(store.monthSavingsRate)} 每一块留下来的钱都算数',
                        style: const TextStyle(
                          fontSize: 10.5,
                          height: 1.4,
                          color: AppColors.hint,
                        ),
                      ),
                    ],
                  ],
                ),
              ),
            ),
            const SectionHeader(title: '记账日历'),
            Padding(
              padding: const EdgeInsets.symmetric(horizontal: 20),
              child: RecordCalendar(records: store.records),
            ),
            const SectionHeader(title: '钱花在哪了'),
            if (slices.isEmpty)
              Padding(
                padding: const EdgeInsets.fromLTRB(20, 0, 20, 0),
                child: SoftCard(
                  padding: EdgeInsets.zero,
                  child: const EmptyState(
                    icon: Icons.pie_chart_outline_rounded,
                    title: '这个月还没有支出',
                    message: '记一笔支出 就能看到钱都花在哪些地方',
                  ),
                ),
              )
            else ...[
              Padding(
                padding: const EdgeInsets.fromLTRB(20, 4, 20, 0),
                child: SoftCard(
                  padding: const EdgeInsets.fromLTRB(14, 18, 14, 14),
                  child: Column(
                    children: [
                      SpendingDonut(slices: slices, total: expense, size: 182),
                      const SizedBox(height: 18),
                      const Divider(height: 1),
                      const SizedBox(height: 12),
                      for (var i = 0; i < slices.length; i++) ...[
                        _LegendRow(slice: slices[i], total: expense),
                        if (i != slices.length - 1) const SizedBox(height: 10),
                      ],
                    ],
                  ),
                ),
              ),
              const Padding(
                padding: EdgeInsets.fromLTRB(24, 14, 24, 0),
                child: Text(
                  '这个月花的每一笔都算在这张图里 下个月重新开始',
                  textAlign: TextAlign.center,
                  style: TextStyle(
                    fontSize: 10.5,
                    height: 1.5,
                    color: AppColors.hint,
                  ),
                ),
              ),
            ],
          ],
        ),
      ),
    );
  }
}

class _MonthFigure extends StatelessWidget {
  const _MonthFigure({
    required this.label,
    required this.value,
    required this.color,
    required this.icon,
  });

  final String label;
  final double value;
  final Color color;
  final IconData icon;

  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: const EdgeInsets.symmetric(horizontal: 6),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              Icon(icon, size: 14, color: color),
              const SizedBox(width: 4),
              Text(
                label,
                style: const TextStyle(
                  fontSize: 11.5,
                  fontWeight: FontWeight.w600,
                  color: AppColors.hint,
                ),
              ),
            ],
          ),
          const SizedBox(height: 7),
          FittedBox(
            fit: BoxFit.scaleDown,
            alignment: Alignment.centerLeft,
            child: Text(
              yuan(value),
              maxLines: 1,
              style: TextStyle(
                fontSize: 22,
                fontWeight: FontWeight.w800,
                letterSpacing: -0.4,
                color: color,
              ),
            ),
          ),
        ],
      ),
    );
  }
}

class _LegendRow extends StatelessWidget {
  const _LegendRow({required this.slice, required this.total});

  final SpendingSlice slice;
  final double total;

  @override
  Widget build(BuildContext context) {
    final category = categoryFor(slice.label, RecordType.expense);
    final share = total <= 0 ? 0.0 : slice.value / total;

    return Row(
      children: [
        Container(
          width: 30,
          height: 30,
          decoration: BoxDecoration(
            color: category.soft,
            borderRadius: BorderRadius.circular(9),
          ),
          child: Icon(category.icon, size: 16, color: category.color),
        ),
        const SizedBox(width: 10),
        Expanded(
          child: Text(
            slice.label,
            style: const TextStyle(
              fontSize: 12.5,
              fontWeight: FontWeight.w700,
              color: AppColors.inkSoft,
            ),
          ),
        ),
        Text(
          percent(share),
          style: const TextStyle(
            fontSize: 11,
            fontWeight: FontWeight.w600,
            color: AppColors.hint,
          ),
        ),
        const SizedBox(width: 12),
        SizedBox(
          width: 82,
          child: Text(
            yuan(slice.value),
            textAlign: TextAlign.right,
            style: const TextStyle(
              fontSize: 12.5,
              fontWeight: FontWeight.w700,
              color: AppColors.ink,
            ),
          ),
        ),
      ],
    );
  }
}
