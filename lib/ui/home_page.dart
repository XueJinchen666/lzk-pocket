import 'package:flutter/material.dart';

import '../app_scope.dart';
import '../core/format.dart';
import '../core/theme.dart';
import '../data/catalog.dart';
import '../data/models.dart';
import '../data/store.dart';
import 'cooling_page.dart';
import 'settings_page.dart';
import 'widgets/agent_sticker.dart';
import 'widgets/charts.dart';
import 'widgets/common.dart';
import 'widgets/record_tile.dart';
import 'widgets/soft_card.dart';
import 'widgets/weekly_report.dart';

/// 首页：先看“还能花多少”，再看预算、目标、最近的流水。
class HomePage extends StatelessWidget {
  const HomePage({
    super.key,
    required this.onGoTab,
    required this.onAddRecord,
  });

  final ValueChanged<int> onGoTab;
  final VoidCallback onAddRecord;

  void _openSettings(BuildContext context) {
    Navigator.of(context).push(
      MaterialPageRoute<void>(builder: (_) => const SettingsPage()),
    );
  }

  @override
  Widget build(BuildContext context) {
    final store = AppScope.of(context);
    final now = DateTime.now();
    final recent = store.records.take(4).toList();
    final activeGoals = store.activeGoals;
    final firstGoal = activeGoals.isEmpty ? null : activeGoals.first;

    return SafeArea(
      bottom: false,
      child: ListView(
        padding: const EdgeInsets.fromLTRB(20, 10, 20, 120),
        children: [
          PageHeader(
            padding: EdgeInsets.zero,
            title: '${greeting(now)}，李政坤',
            subtitle: fullDate(now),
            trailing: Row(
              mainAxisSize: MainAxisSize.min,
              children: [
                const AgentSticker('ace', size: 38),
                const SizedBox(width: 6),
                IconButton(
                  onPressed: () => _openSettings(context),
                  tooltip: '设置',
                  style: IconButton.styleFrom(
                    backgroundColor: AppColors.surface,
                    side: const BorderSide(color: AppColors.line),
                  ),
                  icon: const Icon(Icons.settings_outlined, size: 21),
                ),
              ],
            ),
          ),
          const SizedBox(height: 18),

          _BalanceCard(
            balance: store.availableBalance,
            reserved: store.reservedInGoals,
            monthNet: store.monthIncome - store.monthExpense,
          ),
          const SizedBox(height: 14),

          Row(
            children: [
              Expanded(
                child: MiniStat(
                  label: '本月收入',
                  value: yuan(store.monthIncome),
                  icon: Icons.south_west_rounded,
                  color: AppColors.mintInk,
                ),
              ),
              const SizedBox(width: 8),
              Expanded(
                child: MiniStat(
                  label: '本月支出',
                  value: yuan(store.monthExpense),
                  icon: Icons.north_east_rounded,
                  color: AppColors.coralInk,
                ),
              ),
              const SizedBox(width: 8),
              Expanded(
                child: MiniStat(
                  label: '连续记账',
                  value: '${store.currentStreak} 天',
                  icon: Icons.local_fire_department_rounded,
                  color: AppColors.amberInk,
                ),
              ),
            ],
          ),
          const SizedBox(height: 14),
          WeeklyReportCard(
            store: store,
            onTap: () => showWeeklyReportSheet(context, store),
          ),
          const SizedBox(height: 10),
          _CoolingEntryCard(
            store: store,
            onTap: () => Navigator.of(context).push(
              MaterialPageRoute<void>(builder: (_) => const CoolingPage()),
            ),
          ),

          SectionHeader(
            title: '本周零食预算',
            actionLabel: '调整',
            onAction: () => _openSettings(context),
            padding: const EdgeInsets.fromLTRB(0, 26, 0, 10),
          ),
          _SnackBudgetCard(store: store),

          if (store.showTips) ...[
            const SectionHeader(
              title: '今日一句',
              padding: EdgeInsets.fromLTRB(0, 26, 0, 10),
            ),
            _TipCard(text: store.openingTip),
          ],

          SectionHeader(
            title: '存钱目标',
            actionLabel: '全部',
            onAction: () => onGoTab(2),
            padding: const EdgeInsets.fromLTRB(0, 26, 0, 10),
          ),
          if (firstGoal == null)
            _NoGoalCard(onTap: () => onGoTab(2))
          else ...[
            _GoalPreview(
              goal: firstGoal,
              onTap: () => onGoTab(2),
            ),
            if (activeGoals.length > 1)
              Padding(
                padding: const EdgeInsets.only(top: 8, left: 4),
                child: Text(
                  '还有 ${activeGoals.length - 1} 个目标没存满 去存钱页看看',
                  style: const TextStyle(
                    fontSize: 11.5,
                    color: AppColors.hint,
                  ),
                ),
              ),
          ],

          SectionHeader(
            title: '最近记的',
            actionLabel: '全部流水',
            onAction: () => onGoTab(1),
            padding: const EdgeInsets.fromLTRB(0, 26, 0, 10),
          ),
          if (recent.isEmpty)
            _NoRecordCard(onAddRecord: onAddRecord)
          else
            SoftCard(
              padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 5),
              child: Column(
                children: [
                  for (var i = 0; i < recent.length; i++) ...[
                    RecordTile(
                      record: recent[i],
                      onTap: () => onGoTab(1),
                      padding: const EdgeInsets.symmetric(
                        horizontal: 2,
                        vertical: 10,
                      ),
                    ),
                    if (i != recent.length - 1)
                      const Divider(height: 1, indent: 54),
                  ],
                ],
              ),
            ),
        ],
      ),
    );
  }
}

class _BalanceCard extends StatelessWidget {
  const _BalanceCard({
    required this.balance,
    required this.reserved,
    required this.monthNet,
  });

  final double balance;
  final double reserved;
  final double monthNet;

  @override
  Widget build(BuildContext context) {
    const cream = Color(0xFFF4EBDC);
    final softCream = cream.withValues(alpha: 0.72);

    return ClipRRect(
      borderRadius: BorderRadius.circular(28),
      child: Container(
        color: AppColors.navy,
        child: Stack(
          children: [
            Positioned(
              right: -42,
              top: -52,
              child: Container(
                width: 160,
                height: 160,
                decoration: BoxDecoration(
                  shape: BoxShape.circle,
                  color: AppColors.coral.withValues(alpha: 0.18),
                ),
              ),
            ),
            Positioned(
              right: 46,
              bottom: -56,
              child: Container(
                width: 150,
                height: 150,
                decoration: BoxDecoration(
                  shape: BoxShape.circle,
                  color: AppColors.mint.withValues(alpha: 0.13),
                ),
              ),
            ),
            Positioned(
              right: 10,
              top: 54,
              child: Icon(
                Icons.savings_rounded,
                size: 92,
                color: cream.withValues(alpha: 0.07),
              ),
            ),
            Padding(
              padding: const EdgeInsets.all(20),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Row(
                    children: [
                      const Pill(
                        text: '离线小金库',
                        color: cream,
                        background: Color(0x1AFFFFFF),
                        icon: Icons.wifi_off_rounded,
                      ),
                      const Spacer(),
                      Text(
                        '只在这台手机',
                        style: TextStyle(
                          fontSize: 10.5,
                          fontWeight: FontWeight.w600,
                          color: softCream.withValues(alpha: 0.66),
                        ),
                      ),
                    ],
                  ),
                  const SizedBox(height: 20),
                  Text(
                    '现在能自由花',
                    style: TextStyle(
                      fontSize: 12,
                      fontWeight: FontWeight.w600,
                      color: softCream,
                    ),
                  ),
                  const SizedBox(height: 3),
                  FittedBox(
                    fit: BoxFit.scaleDown,
                    alignment: Alignment.centerLeft,
                    child: Text(
                      yuan(balance),
                      maxLines: 1,
                      style: const TextStyle(
                        fontSize: 35,
                        height: 1.25,
                        fontWeight: FontWeight.w800,
                        letterSpacing: -0.5,
                        color: cream,
                      ),
                    ),
                  ),
                  const SizedBox(height: 18),
                  Divider(
                    height: 1,
                    color: cream.withValues(alpha: 0.14),
                  ),
                  const SizedBox(height: 14),
                  Row(
                    children: [
                      Expanded(
                        child: _HeroStat(
                          label: '目标里留着',
                          value: reserved > 0.005 ? yuan(reserved) : '还没存',
                        ),
                      ),
                      Container(
                        width: 1,
                        height: 28,
                        color: cream.withValues(alpha: 0.12),
                      ),
                      const SizedBox(width: 16),
                      Expanded(
                        child: _HeroStat(
                          label: '本月结余',
                          value: yuan(monthNet),
                          valueColor: monthNet < -0.005
                              ? const Color(0xFFFFC7C7)
                              : cream,
                        ),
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

class _HeroStat extends StatelessWidget {
  const _HeroStat({
    required this.label,
    required this.value,
    this.valueColor = const Color(0xFFF4EBDC),
  });

  final String label;
  final String value;
  final Color valueColor;

  @override
  Widget build(BuildContext context) {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Text(
          label,
          style: TextStyle(
            fontSize: 10.5,
            fontWeight: FontWeight.w600,
            color: const Color(0xFFF4EBDC).withValues(alpha: 0.62),
          ),
        ),
        const SizedBox(height: 4),
        FittedBox(
          fit: BoxFit.scaleDown,
          alignment: Alignment.centerLeft,
          child: Text(
            value,
            maxLines: 1,
            style: TextStyle(
              fontSize: 13.5,
              fontWeight: FontWeight.w800,
              color: valueColor,
            ),
          ),
        ),
      ],
    );
  }
}

class _CoolingEntryCard extends StatelessWidget {
  const _CoolingEntryCard({required this.store, required this.onTap});

  final AppStore store;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    final total = store.coolingItems.length;
    final due = store.dueCoolingItems.length;
    final subtitle = due > 0
        ? '有 $due 件到期了 去看看还想不想要'
        : total > 0
            ? '$total 件在冷静区 先别急着下单'
            : '想买的东西 先放三天再说';

    return SoftCard(
      onTap: onTap,
      padding: const EdgeInsets.fromLTRB(14, 12, 12, 12),
      child: Row(
        children: [
          Container(
            width: 38,
            height: 38,
            decoration: BoxDecoration(
              color: due > 0 ? AppColors.coralSoft : AppColors.lavenderSoft,
              borderRadius: BorderRadius.circular(12),
            ),
            child: Icon(
              due > 0
                  ? Icons.notifications_active_rounded
                  : Icons.hourglass_bottom_rounded,
              size: 20,
              color: due > 0 ? AppColors.coralInk : AppColors.lavenderInk,
            ),
          ),
          const SizedBox(width: 10),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                const Text(
                  '冷静清单',
                  style: TextStyle(
                    fontSize: 13.5,
                    fontWeight: FontWeight.w800,
                    color: AppColors.ink,
                  ),
                ),
                const SizedBox(height: 3),
                Text(
                  subtitle,
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                  style: const TextStyle(
                    fontSize: 10.5,
                    color: AppColors.hint,
                  ),
                ),
              ],
            ),
          ),
          if (due > 0)
            Pill(
              text: '$due 件到期',
              color: AppColors.coralInk,
              background: AppColors.coralSoft,
            ),
          const Icon(
            Icons.chevron_right_rounded,
            size: 19,
            color: AppColors.hint,
          ),
        ],
      ),
    );
  }
}

class _SnackBudgetCard extends StatelessWidget {
  const _SnackBudgetCard({required this.store});

  final AppStore store;

  @override
  Widget build(BuildContext context) {
    final ratio = store.weekSnackRatio;
    final color = ratio >= 1
        ? AppColors.coral
        : ratio >= 0.7
            ? AppColors.amber
            : AppColors.mint;
    final pillColor = ratio >= 1
        ? AppColors.coralInk
        : ratio >= 0.7
            ? AppColors.amberInk
            : AppColors.mintInk;
    final pillBackground = ratio >= 1
        ? AppColors.coralSoft
        : ratio >= 0.7
            ? AppColors.amberSoft
            : AppColors.mintSoft;

    return SoftCard(
      padding: const EdgeInsets.fromLTRB(16, 16, 16, 15),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            crossAxisAlignment: CrossAxisAlignment.end,
            children: [
              Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  const Text(
                    '本周已花',
                    style: TextStyle(
                      fontSize: 11,
                      fontWeight: FontWeight.w600,
                      color: AppColors.hint,
                    ),
                  ),
                  const SizedBox(height: 2),
                  Text(
                    yuan(store.weekSnackSpent),
                    style: const TextStyle(
                      fontSize: 25,
                      height: 1.2,
                      fontWeight: FontWeight.w800,
                      color: AppColors.ink,
                    ),
                  ),
                ],
              ),
              const SizedBox(width: 6),
              Padding(
                padding: const EdgeInsets.only(bottom: 4),
                child: Text(
                  '/ ${yuan(store.settings.weeklyBudget)}',
                  style: const TextStyle(
                    fontSize: 12,
                    fontWeight: FontWeight.w600,
                    color: AppColors.hint,
                  ),
                ),
              ),
              const Spacer(),
              Pill(
                text: store.weekSnackLeft > 0.005
                    ? '还剩 ${yuan(store.weekSnackLeft)}'
                    : '这周用完了',
                color: pillColor,
                background: pillBackground,
                icon: ratio >= 1
                    ? Icons.sentiment_satisfied_alt_rounded
                    : Icons.icecream_rounded,
              ),
            ],
          ),
          const SizedBox(height: 12),
          SoftProgressBar(
            value: ratio,
            color: color,
            background: AppColors.surfaceAlt,
          ),
          const SizedBox(height: 9),
          Text(
            store.snackBudgetHint,
            style: const TextStyle(
              fontSize: 11.5,
              height: 1.5,
              color: AppColors.inkSoft,
            ),
          ),
        ],
      ),
    );
  }
}

class _TipCard extends StatelessWidget {
  const _TipCard({required this.text});

  final String text;

  @override
  Widget build(BuildContext context) {
    return SoftCard(
      color: AppColors.mintSoft,
      borderColor: Colors.transparent,
      padding: const EdgeInsets.all(16),
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Container(
            width: 32,
            height: 32,
            decoration: const BoxDecoration(
              color: AppColors.surface,
              shape: BoxShape.circle,
            ),
            child: const Icon(
              Icons.lightbulb_outline_rounded,
              size: 18,
              color: AppColors.mintInk,
            ),
          ),
          const SizedBox(width: 10),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  text,
                  style: const TextStyle(
                    fontSize: 13,
                    height: 1.6,
                    fontWeight: FontWeight.w600,
                    color: AppColors.ink,
                  ),
                ),
              ],
            ),
          ),
        ],
      ),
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
      padding: const EdgeInsets.all(16),
      child: Column(
        children: [
          Row(
            children: [
              Container(
                width: 42,
                height: 42,
                decoration: const BoxDecoration(
                  color: AppColors.mintSoft,
                  shape: BoxShape.circle,
                ),
                child: Icon(
                  goalIcon(goal.name),
                  size: 21,
                  color: AppColors.mintInk,
                ),
              ),
              const SizedBox(width: 11),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      goal.name,
                      maxLines: 1,
                      overflow: TextOverflow.ellipsis,
                      style: const TextStyle(
                        fontSize: 15,
                        fontWeight: FontWeight.w800,
                        color: AppColors.ink,
                      ),
                    ),
                    const SizedBox(height: 3),
                    Text(
                      '已存 ${yuan(goal.savedAmount)} / ${yuan(goal.targetAmount)}',
                      style: const TextStyle(
                        fontSize: 11.5,
                        color: AppColors.hint,
                      ),
                    ),
                  ],
                ),
              ),
              Pill(
                text: percent(goal.progress),
                color: AppColors.mintInk,
                background: AppColors.mintSoft,
              ),
              const SizedBox(width: 2),
              const Icon(
                Icons.chevron_right_rounded,
                size: 19,
                color: AppColors.hint,
              ),
            ],
          ),
          const SizedBox(height: 12),
          SoftProgressBar(
            value: goal.progress,
            color: AppColors.mint,
            background: AppColors.surfaceAlt,
          ),
          const SizedBox(height: 8),
          Row(
            children: [
              Text(
                '还差 ${yuan(goal.remaining)}',
                style: const TextStyle(
                  fontSize: 11.5,
                  fontWeight: FontWeight.w600,
                  color: AppColors.inkSoft,
                ),
              ),
              const Spacer(),
              const Text(
                '点一下去存',
                style: TextStyle(
                  fontSize: 11,
                  color: AppColors.hint,
                ),
              ),
            ],
          ),
        ],
      ),
    );
  }
}

class _NoGoalCard extends StatelessWidget {
  const _NoGoalCard({required this.onTap});

  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    return SoftCard(
      color: AppColors.mintSoft,
      borderColor: Colors.transparent,
      onTap: onTap,
      padding: const EdgeInsets.all(16),
      child: Row(
        children: [
          Container(
            width: 42,
            height: 42,
            decoration: const BoxDecoration(
              color: AppColors.surface,
              shape: BoxShape.circle,
            ),
            child: const Icon(
              Icons.savings_outlined,
              size: 21,
              color: AppColors.mintInk,
            ),
          ),
          const SizedBox(width: 11),
          const Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  '还没有存钱目标',
                  style: TextStyle(
                    fontSize: 14.5,
                    fontWeight: FontWeight.w800,
                    color: AppColors.ink,
                  ),
                ),
                SizedBox(height: 3),
                Text(
                  '想买什么 先给它立个目标',
                  style: TextStyle(
                    fontSize: 11.5,
                    color: AppColors.inkSoft,
                  ),
                ),
              ],
            ),
          ),
          const Icon(
            Icons.chevron_right_rounded,
            size: 20,
            color: AppColors.mintInk,
          ),
        ],
      ),
    );
  }
}

class _NoRecordCard extends StatelessWidget {
  const _NoRecordCard({required this.onAddRecord});

  final VoidCallback onAddRecord;

  @override
  Widget build(BuildContext context) {
    return SoftCard(
      padding: const EdgeInsets.all(16),
      child: Row(
        children: [
          Container(
            width: 42,
            height: 42,
            decoration: const BoxDecoration(
              color: AppColors.surfaceAlt,
              shape: BoxShape.circle,
            ),
            child: const Icon(
              Icons.receipt_long_outlined,
              size: 21,
              color: AppColors.inkSoft,
            ),
          ),
          const SizedBox(width: 11),
          const Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  '还没有流水',
                  style: TextStyle(
                    fontSize: 14.5,
                    fontWeight: FontWeight.w800,
                    color: AppColors.ink,
                  ),
                ),
                SizedBox(height: 3),
                Text(
                  '点一下 记下第一笔',
                  style: TextStyle(
                    fontSize: 11.5,
                    color: AppColors.inkSoft,
                  ),
                ),
              ],
            ),
          ),
          TextButton(
            onPressed: onAddRecord,
            child: const Text('记一笔'),
          ),
        ],
      ),
    );
  }
}
