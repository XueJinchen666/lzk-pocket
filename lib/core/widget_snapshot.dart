/// 桌面小部件的纯数据快照。
///
/// 这里不依赖 Flutter 或 Hive，方便单测，也方便原生端只认几个固定字段。
library;

import 'format.dart';

/// 与原生端、设置页共用的四种小组件样式。
const List<String> widgetStyleNames = [
  '墨黑·余额',
  '留白·月报',
  '森绿·目标',
  '奶油·预算',
];

const List<String> widgetStyleDescriptions = [
  '一眼看到现在能用的钱',
  '本月收入、支出和结余',
  '盯着最想完成的那一个目标',
  '本周预算还剩多少',
];

/// 返回 JSON 可编码的快照，字段名和 ExpenseWidgetProvider.kt 一一对应。
Map<String, Object> buildWidgetSnapshot({
  required int style,
  required bool privacyMode,
  required double availableBalance,
  required double monthIncome,
  required double monthExpense,
  required double monthSavingsRate,
  required String? goalName,
  required double goalSaved,
  required double goalTarget,
  required double goalProgress,
  required double goalRemaining,
  required String budgetCategory,
  required double weekBudget,
  required double weekSpent,
  required double weekLeft,
  required double weekProgress,
}) {
  final safeStyle = style.clamp(0, widgetStyleNames.length - 1);
  final safeRate = monthSavingsRate.clamp(0.0, 9.99);
  final masked = privacyMode;

  String money(double value) =>
      masked ? '¥ ••••' : yuanRaw(value);
  switch (safeStyle) {
    case 0:
      return {
        'style': 0,
        'brand': '小金库',
        'title': '现在能用的钱',
        'value': money(availableBalance),
        'leftLabel': '本月收入',
        'leftValue': money(monthIncome),
        'rightLabel': '本月支出',
        'rightValue': money(monthExpense),
        'footer': '本月结余 ${money(monthIncome - monthExpense)}',
        'progress': 0,
        'showProgress': false,
      };
    case 1:
      return {
        'style': 1,
        'brand': '小金库 · 月报',
        'title': '本月结余',
        'value': money(monthIncome - monthExpense),
        'leftLabel': '收入',
        'leftValue': money(monthIncome),
        'rightLabel': '支出',
        'rightValue': money(monthExpense),
        'footer': '存钱率 ${percent(safeRate)}',
        'progress': 0,
        'showProgress': false,
      };
    case 2:
      final hasGoal = goalName != null && goalName.trim().isNotEmpty;
      return {
        'style': 2,
        'brand': '小金库 · 存钱',
        'title': hasGoal ? goalName.trim() : '还没有存钱目标',
        'value': hasGoal ? '已存 ${money(goalSaved)}' : '先立一个小目标',
        'leftLabel': '目标',
        'leftValue': hasGoal ? money(goalTarget) : '—',
        'rightLabel': '还差',
        'rightValue': hasGoal ? money(goalRemaining) : '—',
        'footer': hasGoal
            ? '进度 ${(goalProgress.clamp(0.0, 1.0) * 100).round()}%'
            : '慢慢攒，比较快',
        'progress': (goalProgress.clamp(0.0, 1.0) * 100).round(),
        'showProgress': true,
      };
    default:
      return {
        'style': 3,
        'brand': '小金库 · 预算',
        'title': '本周$budgetCategory预算',
        'value': '已花 ${money(weekSpent)}',
        'leftLabel': '预算',
        'leftValue': money(weekBudget),
        'rightLabel': '还剩',
        'rightValue': money(weekLeft),
        'footer': '本周',
        'progress': (weekProgress.clamp(0.0, 1.0) * 100).round(),
        'showProgress': true,
      };
  }
}
