import 'package:flutter/material.dart';

import '../app_scope.dart';
import '../core/format.dart';
import '../core/theme.dart';
import '../data/catalog.dart';
import '../services/export_service.dart';
import 'compound_page.dart';
import 'monthly_share.dart';
import 'widgets/charts.dart';
import 'widgets/common.dart';
import 'widgets/soft_card.dart';

/// 统计：只做本月收支汇总和分类饼图，不堆复杂报表。
class StatsPage extends StatefulWidget {
  StatsPage({super.key});

  @override
  State<StatsPage> createState() => _StatsPageState();
}

class _StatsPageState extends State<StatsPage> {
  /// false 对比上月，true 对比昨天；点卡片标题右侧即可切换。
  bool _compareYesterday = false;

  Future<void> _export(BuildContext context, {required bool excel}) async {
    final store = AppScope.of(context);
    final now = DateTime.now();
    var range = DateTimeRange(start: DateTime(now.year, now.month), end: now);
    var includePhotos = true;
    final ok = await showDialog<bool>(
      context: context,
      builder: (dialogContext) => StatefulBuilder(
        builder: (context, setLocal) => AlertDialog(
          title: Text(excel ? '导出 Excel' : '导出 PDF'),
          content: Column(
            mainAxisSize: MainAxisSize.min,
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              Text('${dateLabel(range.start)} 至 ${dateLabel(range.end)}'),
              SizedBox(height: 8),
              OutlinedButton.icon(
                onPressed: () async {
                  final picked = await showDateRangePicker(
                    context: context,
                    firstDate: DateTime(2020),
                    lastDate: now.add(Duration(days: 1)),
                    initialDateRange: range,
                  );
                  if (picked != null) setLocal(() => range = picked);
                },
                icon: Icon(Icons.date_range_outlined, size: 18),
                label: Text('选择日期范围'),
              ),
              SizedBox(height: 4),
              CheckboxListTile(
                dense: true,
                contentPadding: EdgeInsets.zero,
                value: includePhotos,
                onChanged: (v) => setLocal(() => includePhotos = v ?? true),
                title: Text('包含照片'),
              ),
            ],
          ),
          actions: [
            TextButton(
              onPressed: () => Navigator.of(dialogContext).pop(false),
              child: Text('取消'),
            ),
            FilledButton(
              onPressed: () => Navigator.of(dialogContext).pop(true),
              child: Text('导出'),
            ),
          ],
        ),
      ),
    );
    if (ok != true || !context.mounted) return;
    final from = DateTime(range.start.year, range.start.month, range.start.day);
    final to = DateTime(
      range.end.year,
      range.end.month,
      range.end.day,
    ).add(Duration(days: 1));
    final records = store.rangeRecords(from, to);
    if (records.isEmpty) {
      ScaffoldMessenger.of(context)
          .showSnackBar(SnackBar(content: Text('这个日期范围内没有记录')));
      return;
    }
    try {
      if (excel) {
        await exportRecordsToExcel(records, includePhotos: includePhotos);
      } else {
        await exportRecordsToPdf(records, includePhotos: includePhotos);
      }
    } catch (_) {
      if (context.mounted) {
        ScaffoldMessenger.of(context)
            .showSnackBar(SnackBar(content: Text('导出没有成功，请稍后再试')));
      }
    }
  }

  /// 导出和分享合并成一个入口，点开后再选格式。
  Future<void> _openExport(BuildContext context) async {
    final store = AppScope.of(context);
    await showModalBottomSheet<void>(
      context: context,
      showDragHandle: true,
      builder: (sheetContext) => SafeArea(
        child: Padding(
          padding: EdgeInsets.fromLTRB(20, 0, 20, 24),
          child: Column(
            mainAxisSize: MainAxisSize.min,
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Text(
                '导出',
                style: TextStyle(
                  fontSize: 19,
                  fontWeight: FontWeight.w700,
                  color: AppColors.ink,
                ),
              ),
              SizedBox(height: 4),
              Text(
                '选一种格式，再选日期范围',
                style: TextStyle(fontSize: 12.5, color: AppColors.hint),
              ),
              SizedBox(height: 12),
              ListTile(
                contentPadding: EdgeInsets.zero,
                leading: Icon(Icons.table_chart_outlined),
                title: Text('Excel 表格'),
                subtitle: Text('适合自己整理和筛选'),
                onTap: () {
                  Navigator.of(sheetContext).pop();
                  _export(context, excel: true);
                },
              ),
              Divider(height: 1),
              ListTile(
                contentPadding: EdgeInsets.zero,
                leading: Icon(Icons.picture_as_pdf_outlined),
                title: Text('PDF 账单'),
                subtitle: Text('带照片的账单文件'),
                onTap: () {
                  Navigator.of(sheetContext).pop();
                  _export(context, excel: false);
                },
              ),
              Divider(height: 1),
              ListTile(
                contentPadding: EdgeInsets.zero,
                leading: Icon(Icons.ios_share_rounded),
                title: Text('本月账单图片'),
                subtitle: Text('生成一张干净的小图，留着自己看或分享'),
                onTap: () {
                  Navigator.of(sheetContext).pop();
                  showMonthlyShareDialog(context, store);
                },
              ),
            ],
          ),
        ),
      ),
    );
  }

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
    // 对比上月：直接从流水里按自然月汇总，不额外存报表。
    final prevStart = DateTime(now.year, now.month - 1, 1);
    final thisStart = DateTime(now.year, now.month, 1);
    var prevIncome = 0.0;
    var prevExpense = 0.0;
    for (final record in store.records) {
      if (record.createdAt.isBefore(prevStart) ||
          !record.createdAt.isBefore(thisStart)) {
        continue;
      }
      if (record.isIncome) {
        prevIncome += record.amount;
      } else {
        prevExpense += record.amount;
      }
    }
    final prevHasRecords = store.records.any(
      (r) => !r.createdAt.isBefore(prevStart) && r.createdAt.isBefore(thisStart),
    );
    // 对比“昨天”时，今天和昨天都按自然日汇总，和上面的本月汇总互不影响。
    final todayStart = DateTime(now.year, now.month, now.day);
    final tomorrowStart = todayStart.add(Duration(days: 1));
    final yesterdayStart = todayStart.subtract(Duration(days: 1));
    var todayIncome = 0.0;
    var todayExpense = 0.0;
    var yesterdayIncome = 0.0;
    var yesterdayExpense = 0.0;
    var yesterdayHasRecords = false;
    for (final record in store.records) {
      final at = record.createdAt;
      if (!at.isBefore(todayStart) && at.isBefore(tomorrowStart)) {
        if (record.isIncome) {
          todayIncome += record.amount;
        } else {
          todayExpense += record.amount;
        }
      } else if (!at.isBefore(yesterdayStart) && at.isBefore(todayStart)) {
        yesterdayHasRecords = true;
        if (record.isIncome) {
          yesterdayIncome += record.amount;
        } else {
          yesterdayExpense += record.amount;
        }
      }
    }
    final compareIncome = _compareYesterday ? todayIncome : monthIncome;
    final compareExpense = _compareYesterday ? todayExpense : monthExpense;
    final compareBalance = compareIncome - compareExpense;
    final beforeIncome = _compareYesterday ? yesterdayIncome : prevIncome;
    final beforeExpense = _compareYesterday ? yesterdayExpense : prevExpense;
    final beforeBalance = beforeIncome - beforeExpense;
    final compareHasBefore = _compareYesterday ? yesterdayHasRecords : prevHasRecords;
    final beforeLabel = _compareYesterday ? '昨天' : '上月';

    return SingleChildScrollView(
      padding: EdgeInsets.only(bottom: 120),
      child: SafeArea(
        bottom: false,
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            PageHeader(title: '统计', subtitle: monthLabel(now)),
            Padding(
              padding: EdgeInsets.symmetric(horizontal: 20),
              child: SoftCard(
                padding: EdgeInsets.fromLTRB(16, 16, 16, 14),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Row(
                      children: [
                        Expanded(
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
                          padding: EdgeInsets.symmetric(
                            horizontal: 9,
                            vertical: 5,
                          ),
                          decoration: BoxDecoration(
                            color: AppColors.surfaceAlt,
                            borderRadius: BorderRadius.circular(99),
                          ),
                          child: Text(
                            monthLabel(now),
                            style: TextStyle(
                              fontSize: 11.5,
                              color: AppColors.inkSoft,
                            ),
                          ),
                        ),
                      ],
                    ),
                    SizedBox(height: 16),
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
                        SizedBox(width: 18),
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
                    SizedBox(height: 16),
                    Divider(height: 1),
                    SizedBox(height: 12),
                    Row(
                      children: [
                        Icon(
                          Icons.savings_outlined,
                          size: 18,
                          color: AppColors.primary,
                        ),
                        SizedBox(width: 7),
                        Text(
                          '这个月结余',
                          style: TextStyle(
                            fontSize: 13.5,
                            color: AppColors.inkSoft,
                          ),
                        ),
                        Spacer(),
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
                    SizedBox(height: 5),
                    Text(
                      '存钱率 ${percent(rate.clamp(0.0, 1.0))}，存下来的每一块都算数。',
                      style: TextStyle(
                        fontSize: 12,
                        color: AppColors.hint,
                      ),
                    ),
                  ],
                ),
              ),
            ),
            SectionHeader(
              title: _compareYesterday ? '和昨天比' : '和上个月比',
              actionLabel: _compareYesterday ? '换成上月' : '换成昨天',
              onAction: () => setState(
                () => _compareYesterday = !_compareYesterday,
              ),
            ),
            Padding(
              padding: EdgeInsets.symmetric(horizontal: 20),
              child: SoftCard(
                padding: EdgeInsets.fromLTRB(16, 14, 16, 12),
                child: !compareHasBefore
                    ? Row(
                        children: [
                          Icon(
                            Icons.compare_arrows_rounded,
                            size: 18,
                            color: AppColors.hint,
                          ),
                          SizedBox(width: 8),
                          Expanded(
                            child: Text(
                              _compareYesterday
                                  ? '昨天还没有记录，今天记一笔后就能对比了。'
                                  : '上个月还没有记录，下个月这时候就能对比了。',
                              style: TextStyle(
                                fontSize: 12.5,
                                color: AppColors.hint,
                              ),
                            ),
                          ),
                        ],
                      )
                    : Column(
                        children: [
                          _CompareRow(
                            label: '收入',
                            now: compareIncome,
                            before: beforeIncome,
                            upIsGood: true,
                            beforeLabel: beforeLabel,
                          ),
                          Divider(height: 18),
                          _CompareRow(
                            label: '支出',
                            now: compareExpense,
                            before: beforeExpense,
                            upIsGood: false,
                            beforeLabel: beforeLabel,
                          ),
                          Divider(height: 18),
                          _CompareRow(
                            label: '结余',
                            now: compareBalance,
                            before: beforeBalance,
                            upIsGood: true,
                            beforeLabel: beforeLabel,
                          ),
                        ],
                      ),
              ),
            ),
            SectionHeader(title: '小工具'),
            Padding(
              padding: EdgeInsets.symmetric(horizontal: 20),
              child: SoftCard(
                padding: EdgeInsets.symmetric(horizontal: 4, vertical: 2),
                child: Column(
                  children: [
                    ListTile(
                      leading: Icon(Icons.file_download_outlined),
                      title: Text('导出'),
                      subtitle: Text('Excel、PDF 或本月账单图片，点开后选一种'),
                      trailing: Icon(
                        Icons.chevron_right_rounded,
                        color: AppColors.hint,
                      ),
                      onTap: () => _openExport(context),
                    ),
                    Divider(height: 1, indent: 16),
                    ListTile(
                      leading: Icon(Icons.calculate_outlined),
                      title: Text('复利计算器'),
                      subtitle: Text('估算长期积累的效果，只是数学演示'),
                      trailing: Icon(
                        Icons.chevron_right_rounded,
                        color: AppColors.hint,
                      ),
                      onTap: () => Navigator.of(context).push(
                        MaterialPageRoute<void>(builder: (_) => CompoundPage()),
                      ),
                    ),
                  ],
                ),
              ),
            ),
            SectionHeader(title: '钱花在哪里'),
            Padding(
              padding: EdgeInsets.symmetric(horizontal: 20),
              child: SoftCard(
                padding: EdgeInsets.fromLTRB(16, 18, 16, 12),
                child: monthExpense <= 0 || slices.isEmpty
                    ? EmptyState(
                        icon: Icons.pie_chart_outline_rounded,
                        title: '这个月还没有支出',
                        message: '记下第一笔支出后，这里会显示各个分类的比例。',
                        padding: EdgeInsets.symmetric(vertical: 28),
                      )
                    : Column(
                        children: [
                          SpendingDonut(slices: slices, total: monthExpense),
                          SizedBox(height: 18),
                          Divider(height: 1),
                          for (final entry in sorted)
                            Padding(
                              padding: EdgeInsets.symmetric(vertical: 9),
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
  _MoneyColumn({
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
            SizedBox(width: 5),
            Text(
              label,
              style: TextStyle(fontSize: 12.5, color: AppColors.inkSoft),
            ),
          ],
        ),
        SizedBox(height: 5),
        FittedBox(
          fit: BoxFit.scaleDown,
          alignment: Alignment.centerLeft,
          child: Text(
            value,
            style: TextStyle(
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

class _CompareRow extends StatelessWidget {
  const _CompareRow({
    required this.label,
    required this.now,
    required this.before,
    required this.upIsGood,
    required this.beforeLabel,
  });

  final String label;
  final double now;
  final double before;
  final bool upIsGood;
  final String beforeLabel;

  @override
  Widget build(BuildContext context) {
    final diff = now - before;
    final good = diff >= 0 ? upIsGood : !upIsGood;
    final color = diff == 0
        ? AppColors.hint
        : (good ? AppColors.green : AppColors.red);
    String change;
    if (PrivacyMode.active) {
      change = '金额已隐藏';
    } else if (diff.abs() < 0.005) {
      change = '和$beforeLabel一样';
    } else {
      final word = diff > 0 ? '多了' : '少了';
      change = '$word ${yuan(diff.abs())}';
      if (before != 0 && before.abs() > 0.005) {
        final rate = (diff.abs() / before.abs() * 100).round();
        change = '$change（$rate%）';
      }
    }
    return Row(
      children: [
        SizedBox(
          width: 38,
          child: Text(
            label,
            style: TextStyle(
              fontSize: 12.5,
              color: AppColors.inkSoft,
              fontWeight: FontWeight.w500,
            ),
          ),
        ),
        Expanded(
          child: Text(
            yuan(now),
            style: TextStyle(
              fontSize: 14.5,
              fontWeight: FontWeight.w700,
              color: AppColors.ink,
            ),
          ),
        ),
        Column(
          crossAxisAlignment: CrossAxisAlignment.end,
          children: [
            Text(
              change,
              style: TextStyle(
                fontSize: 11.5,
                color: color,
                fontWeight: FontWeight.w600,
              ),
            ),
            SizedBox(height: 2),
            Text(
              '$beforeLabel ${yuan(before)}',
              style: TextStyle(fontSize: 10.5, color: AppColors.hint),
            ),
          ],
        ),
      ],
    );
  }
}

class _LegendRow extends StatelessWidget {
  _LegendRow({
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
        SizedBox(width: 10),
        Expanded(
          child: Text(
            category,
            maxLines: 1,
            overflow: TextOverflow.ellipsis,
            style: TextStyle(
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
            style: TextStyle(fontSize: 12, color: AppColors.hint),
          ),
        ),
        SizedBox(width: 12),
        SizedBox(
          width: 76,
          child: Text(
            yuan(amount),
            textAlign: TextAlign.right,
            style: TextStyle(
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
