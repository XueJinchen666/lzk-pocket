import 'package:flutter/material.dart';

import '../app_scope.dart';
import '../core/format.dart';
import '../core/theme.dart';
import '../data/catalog.dart';
import 'widgets/charts.dart';
import 'widgets/common.dart';
import 'widgets/soft_card.dart';

/// 统计：只做本月收支汇总和分类饼图，不堆复杂报表。
class StatsPage extends StatelessWidget {
  const StatsPage({super.key});

  @override
  Widget build(BuildContext context) {
    final store = AppScope.of(context);
    final now = DateTime.now();
    final monthIncome = store.monthIncome;
    final monthExpense = store.monthExpense;
    final balance = monthIncome - monthExpense;
    final rate = store.monthSavingsRate;
    final byCategory = store.monthExpenseByCategory;
    final sorted = byCategory.entries.toList()
      ..sort((a, b) => b.value.compareTo(a.value));
    final slices = <SpendingSlice>[
      for (var i = 0; i < sorted.length; i++)
        SpendingSlice(
          label: sorted[i].key,
          value: sorted[i].value,
          color: chartPalette[i % chartPalette.length],
        ),
    ];

    return SingleChildScrollView(
      padding: const EdgeInsets.only(bottom: 120),
      child: SafeArea(
        bottom: false,
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            PageHeader(title: '统计', subtitle: monthLabel(now)),
            Padding(
              padding: const EdgeInsets.symmetric(horizontal: 20),
              child: SoftCard(
                padding: const EdgeInsets.fromLTRB(16, 16, 16, 14),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Row(
                      children: [
                        const Expanded(
                          child: Text(
                            '本月收支',
                            style: TextStyle(
                              fontSize: 14.5,
                              fontWeight: FontWeight.w600,
                              color: AppColors.ink,
                            ),
                          ),
                        ),
                        Container(
                          padding: const EdgeInsets.symmetric(
                            horizontal: 9,
                            vertical: 5,
                          ),
                          decoration: BoxDecoration(
                            color: AppColors.surfaceAlt,
                            borderRadius: BorderRadius.circular(99),
                          ),
                          child: Text(
                            monthLabel(now),
                            style: const TextStyle(
                              fontSize: 11.5,
                              color: AppColors.inkSoft,
                            ),
                          ),
                        ),
                      ],
                    ),
                    const SizedBox(height: 16),
                    Row(
                      children: [
                        Expanded(
                          child: _MoneyColumn(
                            label: '收入',
                            value: yuan(monthIncome),
                            icon: Icons.south_west_rounded,
                            color: AppColors.green,
                          ),
                        ),
                        Container(width: 1, height: 42, color: AppColors.line),
                        const SizedBox(width: 18),
                        Expanded(
                          child: _MoneyColumn(
                            label: '支出',
                            value: yuan(monthExpense),
                            icon: Icons.north_east_rounded,
                            color: AppColors.orange,
                          ),
                        ),
                      ],
                    ),
                    const SizedBox(height: 16),
                    const Divider(height: 1),
                    const SizedBox(height: 12),
                    Row(
                      children: [
                        const Icon(
                          Icons.savings_outlined,
                          size: 18,
                          color: AppColors.primary,
                        ),
                        const SizedBox(width: 7),
                        const Text(
                          '这个月结余',
                          style: TextStyle(
                            fontSize: 13.5,
                            color: AppColors.inkSoft,
                          ),
                        ),
                        const Spacer(),
                        Text(
                          yuan(balance),
                          style: TextStyle(
                            fontSize: 16,
                            fontWeight: FontWeight.w700,
                            color: balance < 0 ? AppColors.red : AppColors.ink,
                          ),
                        ),
                      ],
                    ),
                    const SizedBox(height: 5),
                    Text(
                      '存钱率 ${percent(rate.clamp(0.0, 1.0))}，存下来的每一块都算数。',
                      style: const TextStyle(
                        fontSize: 12,
                        color: AppColors.hint,
                      ),
                    ),
                  ],
                ),
              ),
            ),
            const SectionHeader(title: '钱花在哪里'),
            Padding(
              padding: const EdgeInsets.symmetric(horizontal: 20),
              child: SoftCard(
                padding: const EdgeInsets.fromLTRB(16, 18, 16, 12),
                child: monthExpense <= 0 || slices.isEmpty
                    ? const EmptyState(
                        icon: Icons.pie_chart_outline_rounded,
                        title: '这个月还没有支出',
                        message: '记下第一笔支出后，这里会显示各个分类的比例。',
                        padding: EdgeInsets.symmetric(vertical: 28),
                      )
                    : Column(
                        children: [
                          SpendingDonut(slices: slices, total: monthExpense),
                          const SizedBox(height: 18),
                          const Divider(height: 1),
                          for (final entry in sorted)
                            Padding(
                              padding: const EdgeInsets.symmetric(vertical: 9),
                              child: _LegendRow(
                                category: entry.key,
                                amount: entry.value,
                                percentValue: monthExpense <= 0
                                    ? 0
                                    : entry.value / monthExpense,
                                color:
                                    chartPalette[sorted.indexOf(entry) %
                                        chartPalette.length],
                              ),
                            ),
                        ],
                      ),
              ),
            ),
          ],
        ),
      ),
    );
  }
}

class _MoneyColumn extends StatelessWidget {
  const _MoneyColumn({
    required this.label,
    required this.value,
    required this.icon,
    required this.color,
  });

  final String label;
  final String value;
  final IconData icon;
  final Color color;

  @override
  Widget build(BuildContext context) {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Row(
          children: [
            Icon(icon, size: 15, color: color),
            const SizedBox(width: 5),
            Text(
              label,
              style: const TextStyle(fontSize: 12.5, color: AppColors.inkSoft),
            ),
          ],
        ),
        const SizedBox(height: 5),
        FittedBox(
          fit: BoxFit.scaleDown,
          alignment: Alignment.centerLeft,
          child: Text(
            value,
            style: const TextStyle(
              fontSize: 22,
              fontWeight: FontWeight.w700,
              color: AppColors.ink,
            ),
          ),
        ),
      ],
    );
  }
}

class _LegendRow extends StatelessWidget {
  const _LegendRow({
    required this.category,
    required this.amount,
    required this.percentValue,
    required this.color,
  });

  final String category;
  final double amount;
  final double percentValue;
  final Color color;

  @override
  Widget build(BuildContext context) {
    final info = categoryFor(category, false);
    return Row(
      children: [
        CategoryAvatar(category: info, size: 34),
        const SizedBox(width: 10),
        Expanded(
          child: Text(
            category,
            maxLines: 1,
            overflow: TextOverflow.ellipsis,
            style: const TextStyle(
              fontSize: 13.5,
              color: AppColors.ink,
              fontWeight: FontWeight.w500,
            ),
          ),
        ),
        SizedBox(
          width: 42,
          child: Text(
            percent(percentValue),
            textAlign: TextAlign.right,
            style: const TextStyle(fontSize: 12, color: AppColors.hint),
          ),
        ),
        const SizedBox(width: 12),
        SizedBox(
          width: 76,
          child: Text(
            yuan(amount),
            textAlign: TextAlign.right,
            style: const TextStyle(
              fontSize: 13.5,
              fontWeight: FontWeight.w600,
              color: AppColors.ink,
            ),
          ),
        ),
      ],
    );
  }
}
