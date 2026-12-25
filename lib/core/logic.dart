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

/// 计算连续记账天数。
///
/// 今天还没记的话，从昨天往前数，避免早上打开 App 就显示“断了”。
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

/// 本周战绩评级。
///
/// 不只看存了多少钱，也看有没有坚持记、有没有守住零食预算。
String weeklyGrade({
  required int recordDays,
  required double savingsRate,
  required double snackRatio,
}) {
  if (recordDays <= 0) return '—';
  if (savingsRate >= 0.40 && snackRatio <= 1 && recordDays >= 5) return 'S';
  if (savingsRate >= 0.25 && recordDays >= 4) return 'A';
  if (savingsRate >= 0.10) return 'B';
  return 'C';
}

String weeklyGradeComment(String grade) {
  switch (grade) {
    case 'S':
      return '这周打得干净 记得勤 存得住 零食也没超';
    case 'A':
      return '这周很稳 离 ACE 只差一点';
    case 'B':
      return '有在认真打 下周出勤再拉满';
    case 'C':
      return '这周有点逆风 没关系 下回合重新起枪';
    default:
      return '这周还没开局 先记一笔';
  }
}

/// 给首页“今日小提示”用：每天固定一句，不会每次重建都乱跳。
String tipForDay(int dayIndex, List<String> tips) {
  if (tips.isEmpty) return '';
  return tips[dayIndex.abs() % tips.length];
}
