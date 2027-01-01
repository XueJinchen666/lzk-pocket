/// 纯计算函数，放在这里方便单元测试，也让页面代码更薄。
library;

import '../data/models.dart';

DateTime dayStart(DateTime date) => DateTime(date.year, date.month, date.day);

/// 一周从周一开始，周日结束。
DateTime weekStart(DateTime date) {
  final day = dayStart(date);
  return day.subtract(Duration(days: day.weekday - 1));
}

DateTime weekEnd(DateTime date) => weekStart(date).add(const Duration(days: 7));

DateTime monthStart(DateTime date) => DateTime(date.year, date.month, 1);

DateTime nextMonthStart(DateTime date) =>
    DateTime(date.year, date.month + 1, 1);

bool inRange(DateTime time, DateTime start, DateTime endExclusive) =>
    !time.isBefore(start) && time.isBefore(endExclusive);

bool sameDay(DateTime a, DateTime b) =>
    a.year == b.year && a.month == b.month && a.day == b.day;

bool sameMonth(DateTime a, DateTime b) =>
    a.year == b.year && a.month == b.month;

/// 连续记账天数。今天还没记的话，从昨天往前数。
int streakDays(List<MoneyRecord> records, {DateTime? now}) {
  if (records.isEmpty) return 0;
  final days = records.map((r) => dayStart(r.createdAt)).toSet();
  final today = dayStart(now ?? DateTime.now());
  var cursor = days.contains(today)
      ? today
      : today.subtract(const Duration(days: 1));
  if (!days.contains(cursor)) return 0;

  var count = 0;
  while (days.contains(cursor)) {
    count++;
    cursor = cursor.subtract(const Duration(days: 1));
  }
  return count;
}

/// 存钱率 =（收入 - 支出）/ 收入。收入为 0 时返回 0。
double savingsRate(double income, double expense) {
  if (income <= 0) return 0;
  return (income - expense) / income;
}

double sumAmounts(Iterable<MoneyRecord> records) =>
    records.fold(0.0, (sum, record) => sum + record.amount);

/// 温和的预算提示语，不责备、不制造焦虑。
String budgetHint(double spent, double budget) {
  if (budget <= 0) return '';
  if (spent <= 0) return '本周预算还没动，按自己的需要安排就好。';
  final ratio = spent / budget;
  if (ratio < 0.7) return '这周花得还好，按自己的节奏来。';
  if (ratio < 1.0) return '离本周预算不远了，后面可以稍微留意一下。';
  if (ratio <= 1.0 + 0.0001) return '本周预算刚好用完，接下来的花销可以等到下周再安排。';
  return '这周预算超了一点，不用自责，下周重新安排就好。';
}
