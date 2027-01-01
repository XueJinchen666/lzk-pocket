/// 金额、日期、星期的中文展示工具。
/// 不依赖 intl，避免为一个格式化功能多引一个包。
library;

/// 隐私模式：打开后所有面向界面的金额显示都会变成圆点。
abstract final class PrivacyMode {
  static bool active = false;
}

List<String> _weekdays = ['周一', '周二', '周三', '周四', '周五', '周六', '周日'];

String twoDigits(int n) => n.toString().padLeft(2, '0');

/// 把 1234.5 变成 "1,234.50"。
String amount(double value, {bool sign = false}) {
  final negative = value < 0;
  final fixed = value.abs().toStringAsFixed(2);
  final parts = fixed.split('.');
  final integer = parts[0];
  final buffer = StringBuffer();
  for (var i = 0; i < integer.length; i++) {
    if (i > 0 && (integer.length - i) % 3 == 0) buffer.write(',');
    buffer.write(integer[i]);
  }
  final body = '${buffer.toString()}.${parts[1]}';
  if (sign) {
    if (negative) return '-$body';
    return '+$body';
  }
  return negative ? '-$body' : body;
}

/// 带人民币符号的展示，例如 "¥ 12.50"。
/// 负数统一显示成 "-¥ 12.50"，避免出现 "¥ -12.50" 这种别扭写法。
String yuan(double value, {bool sign = false}) {
  if (PrivacyMode.active) return '¥ ••••';
  return yuanRaw(value, sign: sign);
}

/// 不经过隐私遮罩的金额格式，用于分享卡片、导出和输入框。
String yuanRaw(double value, {bool sign = false}) {
  if (value < 0) return '-¥ ${amount(value.abs())}';
  if (sign) return '+¥ ${amount(value)}';
  return '¥ ${amount(value)}';
}

String percent(double value) => '${(value * 100).round()}%';

String weekday(DateTime date) => _weekdays[date.weekday - 1];

/// "今天" / "昨天" / "12月11日 周四"。
String dateLabel(DateTime date, {DateTime? now}) {
  final current = now ?? DateTime.now();
  final today = DateTime(current.year, current.month, current.day);
  final target = DateTime(date.year, date.month, date.day);
  final diff = today.difference(target).inDays;
  if (diff == 0) return '今天';
  if (diff == 1) return '昨天';
  if (date.year == current.year) {
    return '${date.month}月${date.day}日 ${weekday(date)}';
  }
  return '${date.year}年${date.month}月${date.day}日 ${weekday(date)}';
}

/// 流水分组的标题："今天 · 周六"。
String dateHeading(DateTime date, {DateTime? now}) {
  final label = dateLabel(date, now: now);
  if (label == '今天' || label == '昨天') return '$label · ${weekday(date)}';
  return label;
}

String timeLabel(DateTime date) =>
    '${twoDigits(date.hour)}:${twoDigits(date.minute)}';

String dateTimeLabel(DateTime date) => '${dateLabel(date)} ${timeLabel(date)}';

String fullDate(DateTime date) =>
    '${date.year}年${date.month}月${date.day}日 ${weekday(date)}';

String monthLabel(DateTime date) => '${date.year}年${date.month}月';

String greeting(DateTime now) {
  final hour = now.hour;
  if (hour < 6) return '夜深了';
  if (hour < 11) return '早上好';
  if (hour < 14) return '中午好';
  if (hour < 18) return '下午好';
  return '晚上好';
}

String shortMonthDay(DateTime date) => '${date.month}.${date.day}';
