import 'package:flutter/material.dart';

import '../app_scope.dart';
import '../core/format.dart';
import '../core/theme.dart';
import '../data/models.dart';
import 'widgets/charts.dart';
import 'widgets/common.dart';
import 'widgets/dialogs.dart';
import 'widgets/record_detail.dart';
import 'widgets/record_tile.dart';
import 'widgets/soft_card.dart';
import 'widgets/user_avatar.dart';
import '../data/catalog.dart';

/// 首页：余额总览、本周餐饮预算、最近记录和存钱目标。
class HomePage extends StatelessWidget {
  const HomePage({super.key, required this.onGoTab, required this.onAddRecord});

  /// 0 首页，1 流水，2 存钱，3 统计。
  final ValueChanged<int> onGoTab;
  final VoidCallback onAddRecord;

  String _greeting(DateTime now) {
    final h = now.hour;
    if (h < 6) return '夜深了';
    if (h < 12) return '上午好';
    if (h < 14) return '中午好';
    if (h < 18) return '下午好';
    return '晚上好';
  }

  Future<void> _editBudget(BuildContext context) async {
    final store = AppScope.of(context);
    final result = await showBudgetEditor(
      context,
      initialCategory: store.settings.budgetCategory,
      initialAmount: store.settings.weeklyBudget,
      categories: expenseCategories.map((c) => c.label).toList(),
    );
    if (result == null || !context.mounted) return;
    await store.updateSettings(
      store.settings.copyWith(
        weeklyBudget: result.amount,
        budgetCategory: result.category,
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    final store = AppScope.of(context);
    final now = DateTime.now();
    final settings = store.settings;
    final name = settings.displayName.trim();
    final greeting = _greeting(now);
    final records = store.records;
    final recent = records.take(5).toList();
    final goals = store.activeGoals;
    final monthBalance = store.monthIncome - store.monthExpense;
    final budgetRatio = store.weekBudgetRatio;
    final budgetCategory = store.settings.budgetCategory;
    final budgetColor = budgetRatio >= 1
        ? AppColors.red
        : budgetRatio >= 0.7
        ? AppColors.amber
        : AppColors.primary;

    return SingleChildScrollView(
      padding: const EdgeInsets.only(bottom: 120),
      child: SafeArea(
        bottom: false,
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            PageHeader(
              leading: UserAvatar(
                avatarBase64: settings.avatarBase64,
                size: 44,
              ),
              title: name.isEmpty ? greeting : '$greeting，$name',
              subtitle: dateHeading(now),
            ),
            Padding(
              padding: const EdgeInsets.symmetric(horizontal: 20),
              child: _SummaryCard(
                available: store.availableBalance,
                monthBalance: monthBalance,
                reserved: store.reservedInGoals,
              ),
            ),
            const SizedBox(height: 12),
            Padding(
              padding: const EdgeInsets.symmetric(horizontal: 20),
              child: Row(
                children: [
                  Expanded(
                    child: MiniStat(
                      label: '本月收入',
                      value: yuan(store.monthIncome),
                      icon: Icons.south_west_rounded,
                      color: AppColors.green,
                    ),
                  ),
                  const SizedBox(width: 10),
                  Expanded(
                    child: MiniStat(
                      label: '本月支出',
                      value: yuan(store.monthExpense),
                      icon: Icons.north_east_rounded,
                      color: AppColors.orange,
                    ),
                  ),
                  const SizedBox(width: 10),
                  Expanded(
                    child: MiniStat(
                      label: '连续记账',
                      value: '${store.currentStreak} 天',
                      icon: Icons.local_fire_department_outlined,
                      color: AppColors.amber,
                    ),
                  ),
                ],
              ),
            ),
            SectionHeader(
              title: '本周$budgetCategory预算',
              actionLabel: '调整',
              onAction: () => _editBudget(context),
              padding: const EdgeInsets.fromLTRB(20, 24, 20, 10),
            ),
            Padding(
              padding: const EdgeInsets.symmetric(horizontal: 20),
              child: SoftCard(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Row(
                      crossAxisAlignment: CrossAxisAlignment.end,
                      children: [
                        Expanded(
                          child: Text.rich(
                            TextSpan(
                              children: [
                                TextSpan(
                                  text: yuan(store.weekBudgetSpent),
                                  style: const TextStyle(
                                    fontSize: 24,
                                    fontWeight: FontWeight.w700,
                                    color: AppColors.ink,
                                  ),
                                ),
                                TextSpan(
                                  text:
                                      ' / ${yuan(store.settings.weeklyBudget)}',
                                  style: const TextStyle(
                                    fontSize: 13,
                                    color: AppColors.hint,
                                  ),
                                ),
                              ],
                            ),
                          ),
                        ),
                        Container(
                          padding: const EdgeInsets.symmetric(
                            horizontal: 10,
                            vertical: 5,
                          ),
                          decoration: BoxDecoration(
                            color: budgetRatio >= 1
                                ? AppColors.redSoft
                                : AppColors.primarySoft,
                            borderRadius: BorderRadius.circular(99),
                          ),
                          child: Text(
                            '还剩 ${yuan(store.weekBudgetLeft)}',
                            style: TextStyle(
                              fontSize: 12,
                              fontWeight: FontWeight.w600,
                              color: budgetRatio >= 1
                                  ? AppColors.red
                                  : AppColors.primary,
                            ),
                          ),
                        ),
                      ],
                    ),
                    const SizedBox(height: 12),
                    SoftProgressBar(
                      value: budgetRatio,
                      color: budgetColor,
                      height: 8,
                    ),
                    const SizedBox(height: 11),
                    Text(
                      store.weeklyBudgetHint,
                      style: const TextStyle(
                        fontSize: 12.5,
                        color: AppColors.inkSoft,
                        height: 1.45,
                      ),
                    ),
                  ],
                ),
              ),
            ),
            SectionHeader(
              title: '最近记录',
              actionLabel: records.isEmpty ? null : '全部流水',
              onAction: records.isEmpty ? null : () => onGoTab(1),
            ),
            Padding(
              padding: const EdgeInsets.symmetric(horizontal: 20),
              child: SoftCard(
                padding: const EdgeInsets.symmetric(
                  horizontal: 12,
                  vertical: 6,
                ),
                child: recent.isEmpty
                    ? EmptyState(
                        icon: Icons.receipt_long_outlined,
                        title: '还没有记录',
                        message: '记下第一笔收支，从今天开始。',
                        actionLabel: '记一笔',
                        onAction: onAddRecord,
                        padding: const EdgeInsets.symmetric(vertical: 18),
                      )
                    : Column(
                        children: [
                          for (var i = 0; i < recent.length; i++) ...[
                            RecordTile(
                              record: recent[i],
                              onTap: () =>
                                  showRecordDetailSheet(context, recent[i]),
                            ),
                            if (i != recent.length - 1)
                              const Divider(height: 1),
                          ],
                        ],
                      ),
              ),
            ),
            SectionHeader(
              title: '存钱目标',
              actionLabel: goals.isEmpty ? null : '全部目标',
              onAction: goals.isEmpty ? null : () => onGoTab(2),
            ),
            Padding(
              padding: const EdgeInsets.symmetric(horizontal: 20),
              child: goals.isEmpty
                  ? SoftCard(
                      onTap: () => onGoTab(2),
                      padding: const EdgeInsets.symmetric(
                        horizontal: 16,
                        vertical: 16,
                      ),
                      child: Row(
                        children: [
                          const Icon(
                            Icons.savings_outlined,
                            color: AppColors.primary,
                            size: 24,
                          ),
                          const SizedBox(width: 12),
                          const Expanded(
                            child: Column(
                              crossAxisAlignment: CrossAxisAlignment.start,
                              children: [
                                Text(
                                  '还没有存钱目标',
                                  style: TextStyle(
                                    fontSize: 14,
                                    fontWeight: FontWeight.w600,
                                    color: AppColors.ink,
                                  ),
                                ),
                                SizedBox(height: 3),
                                Text(
                                  '给想买的东西定个目标，慢慢攒',
                                  style: TextStyle(
                                    fontSize: 12.5,
                                    color: AppColors.inkSoft,
                                  ),
                                ),
                              ],
                            ),
                          ),
                          const Icon(
                            Icons.chevron_right_rounded,
                            color: AppColors.hint,
                          ),
                        ],
                      ),
                    )
                  : _GoalPreview(goal: goals.first, onTap: () => onGoTab(2)),
            ),
          ],
        ),
      ),
    );
  }
}

class _SummaryCard extends StatelessWidget {
  const _SummaryCard({
    required this.available,
    required this.monthBalance,
    required this.reserved,
  });

  final double available;
  final double monthBalance;
  final double reserved;

  @override
  Widget build(BuildContext context) {
    final accent = Theme.of(context).colorScheme.primary;
    return Container(
      padding: const EdgeInsets.fromLTRB(20, 20, 20, 18),
      decoration: BoxDecoration(
        gradient: LinearGradient(
          begin: Alignment.topLeft,
          end: Alignment.bottomRight,
          colors: [
            Color.lerp(accent, Colors.white, 0.10)!,
            Color.lerp(accent, Colors.black, 0.35)!,
          ],
        ),
        borderRadius: BorderRadius.circular(20),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              const Icon(
                Icons.account_balance_wallet_outlined,
                size: 18,
                color: Colors.white70,
              ),
              const SizedBox(width: 8),
              const Text(
                '现在能用的钱',
                style: TextStyle(fontSize: 13.5, color: Colors.white70),
              ),
            ],
          ),
          const SizedBox(height: 10),
          FittedBox(
            fit: BoxFit.scaleDown,
            alignment: Alignment.centerLeft,
            child: Text(
              yuan(available),
              style: const TextStyle(
                fontSize: 38,
                fontWeight: FontWeight.w700,
                color: Colors.white,
                height: 1.2,
              ),
            ),
          ),
          const SizedBox(height: 18),
          Row(
            children: [
              Expanded(
                child: _SummaryItem(label: '本月结余', value: yuan(monthBalance)),
              ),
              Container(width: 1, height: 32, color: const Color(0x33FFFFFF)),
              const SizedBox(width: 16),
              Expanded(
                child: _SummaryItem(label: '目标里留着', value: yuan(reserved)),
              ),
            ],
          ),
        ],
      ),
    );
  }
}

class _SummaryItem extends StatelessWidget {
  const _SummaryItem({required this.label, required this.value});

  final String label;
  final String value;

  @override
  Widget build(BuildContext context) {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Text(
          label,
          style: const TextStyle(fontSize: 11.5, color: Colors.white70),
        ),
        const SizedBox(height: 4),
        Text(
          value,
          maxLines: 1,
          overflow: TextOverflow.ellipsis,
          style: const TextStyle(
            fontSize: 15,
            fontWeight: FontWeight.w600,
            color: Colors.white,
          ),
        ),
      ],
    );
  }
}

class _GoalPreview extends StatelessWidget {
  const _GoalPreview({required this.goal, required this.onTap});

  final SavingGoal goal;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    return SoftCard(
      onTap: onTap,
      padding: const EdgeInsets.fromLTRB(16, 14, 16, 14),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              const Icon(
                Icons.savings_outlined,
                color: AppColors.primary,
                size: 22,
              ),
              const SizedBox(width: 9),
              Expanded(
                child: Text(
                  goal.name,
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                  style: const TextStyle(
                    fontSize: 14.5,
                    fontWeight: FontWeight.w600,
                    color: AppColors.ink,
                  ),
                ),
              ),
              Text(
                percent(goal.progress),
                style: const TextStyle(
                  fontSize: 13,
                  fontWeight: FontWeight.w600,
                  color: AppColors.primary,
                ),
              ),
            ],
          ),
          const SizedBox(height: 10),
          SoftProgressBar(value: goal.progress, height: 7),
          const SizedBox(height: 8),
          Text(
            '已存 ${yuan(goal.savedAmount)} / 目标 ${yuan(goal.targetAmount)}',
            style: const TextStyle(fontSize: 12, color: AppColors.inkSoft),
          ),
        ],
      ),
    );
  }
}
