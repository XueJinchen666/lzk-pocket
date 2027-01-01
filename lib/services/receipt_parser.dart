/// 从 OCR 文本里猜出消费金额和一条简短备注，纯本地处理。
class ReceiptResult {
  const ReceiptResult({this.amount, this.note = '', this.raw = ''});

  final double? amount;
  final String note;
  final String raw;
}

ReceiptResult parseReceipt(String raw) {
  final lines = raw
      .split(RegExp(r'[\r\n]+'))
      .map((e) => e.trim())
      .where((e) => e.isNotEmpty)
      .toList();

  // 优先找“实付 / 合计 / 总计 / 应付 / 金额”附近带小数的数字。
  final strong = <double>[];
  final all = <double>[];
  for (final line in lines) {
    for (final m in RegExp(
      r'(?:[-+]?\s*[¥￥]?\s*)(\d{1,7}(?:[.,]\d{1,2})?)',
    ).allMatches(line)) {
      final value = double.tryParse(m.group(1)!.replaceAll(',', '.'));
      if (value == null || value <= 0 || value > 999999) continue;
      all.add(value);
      final hasDecimal = m.group(1)!.contains('.') || m.group(1)!.contains(',');
      final isMoney = hasDecimal || line.contains('¥') || line.contains('￥');
      if (isMoney &&
          RegExp(
            r'实付|合计|总计|应付|金额|付款|支付|消费|小计|total',
            caseSensitive: false,
          ).hasMatch(line)) {
        strong.add(value);
      }
    }
  }

  double? amount;
  if (strong.isNotEmpty) {
    amount = strong.reduce((a, b) => a > b ? a : b);
  } else if (all.isNotEmpty) {
    // 没有关键字时，取带小数的最大金额；退化时取最大数字。
    final decimals = <double>[];
    for (final line in lines) {
      for (final m in RegExp(r'(\d{1,7}[.,]\d{1,2})').allMatches(line)) {
        final v = double.tryParse(m.group(1)!.replaceAll(',', '.'));
        if (v != null && v <= 999999) decimals.add(v);
      }
    }
    amount = decimals.isNotEmpty
        ? decimals.reduce((a, b) => a > b ? a : b)
        : all.reduce((a, b) => a > b ? a : b);
  }

  String note = '';
  for (final line in lines) {
    if (RegExp(r'店|超市|餐厅|餐|咖啡|便利|商场|药|医院|公司|商行|中心|酒|茶|食府|饭店').hasMatch(line) &&
        !RegExp(r'^\s*[\d¥￥.,\s]+$').hasMatch(line) &&
        !RegExp(r'实付|合计|总计|应付|金额|付款|支付|找零|优惠|地址|电话').hasMatch(line)) {
      note = line.length > 18 ? line.substring(0, 18) : line;
      break;
    }
  }
  return ReceiptResult(amount: amount, note: note, raw: raw);
}
