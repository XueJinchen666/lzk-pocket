import 'package:flutter/material.dart';

import '../../core/format.dart';
import '../../core/logic.dart';
import '../../core/theme.dart';
import '../../data/models.dart';
import 'common.dart';
import 'record_tile.dart';
import 'soft_card.dart';
import 'liquid_glass.dart';

/// 记账日历：有记录的日子一眼能看出来，点一下看当天明细。
class RecordCalendar extends StatefulWidget {
  const RecordCalendar({super.key, required this.records});

  final List<MoneyRecord> records;

  @override
  State<RecordCalendar> createState() => _RecordCalendarState();
}

class _RecordCalendarState extends State<RecordCalendar> {
  late DateTime _month;

  @override
  void initState() {
    super.initState();
    final now = DateTime.now();
    _month = DateTime(now.year, now.month, 1);
  }

  void _shiftMonth(int delta) {
    setState(() {
      _month = DateTime(_month.year, _month.month + delta, 1);
    });
  }

  void _backToThisMonth() {
    final now = DateTime.now();
    setState(() => _month = DateTime(now.year, now.month, 1));
  }

  Map<DateTime, List<MoneyRecord>> get _byDay {
    final map = <DateTime, List<MoneyRecord>>{};
    for (final record in widget.records) {
      final key = dayStart(record.createdAt);
      map.putIfAbsent(key, () => []).add(record);
    }
    return map;
  }

  @override
  Widget build(BuildContext context) {
    final byDay = _byDay;
    final first = DateTime(_month.year, _month.month, 1);
    final offset = first.weekday - DateTime.monday;
    final days = DateTime(_month.year, _month.month + 1, 0).day;
    final now = DateTime.now();
    final isThisMonth = sameMonth(_month, now);
    final monthRecords = widget.records
        .where((record) => sameMonth(record.createdAt, _month))
        .toList();
    final recordDays = monthRecords
        .map((record) => dayStart(record.createdAt))
        .toSet()
        .length;
    final expense = monthRecords
        .where((record) => !record.isIncome)
        .fold<double>(0, (sum, record) => sum + record.amount);

    return SoftCard(
      padding: const EdgeInsets.fromLTRB(14, 13, 14, 14),
      child: Column(
        children: [
          Row(
            children: [
              IconButton(
                onPressed: () => _shiftMonth(-1),
                icon: const Icon(Icons.chevron_left_rounded),
                tooltip: '上个月',
                visualDensity: VisualDensity.compact,
              ),
              Expanded(
                child: Column(
                  children: [
                    Text(
                      monthLabel(_month),
                      style: const TextStyle(
                        fontSize: 14.5,
                        fontWeight: FontWeight.w800,
                        color: AppColors.ink,
                      ),
                    ),
                    const SizedBox(height: 2),
                    Text(
                      '记账 $recordDays 天 · 支出 ${yuan(expense)}',
                      style: const TextStyle(
                        fontSize: 10,
                        color: AppColors.hint,
                      ),
                    ),
                  ],
                ),
              ),
              IconButton(
                onPressed: () => _shiftMonth(1),
                icon: const Icon(Icons.chevron_right_rounded),
                tooltip: '下个月',
                visualDensity: VisualDensity.compact,
              ),
            ],
          ),
          if (!isThisMonth)
            TextButton(
              onPressed: _backToThisMonth,
              style: TextButton.styleFrom(
                minimumSize: const Size(0, 28),
                padding: const EdgeInsets.symmetric(horizontal: 10),
                tapTargetSize: MaterialTapTargetSize.shrinkWrap,
              ),
              child: const Text('回到本月', style: TextStyle(fontSize: 10.5)),
            ),
          const SizedBox(height: 4),
          Row(
            children: [
              for (final label in const ['一', '二', '三', '四', '五', '六', '日'])
                Expanded(
                  child: Center(
                    child: Text(
                      label,
                      style: const TextStyle(
                        fontSize: 9.5,
                        fontWeight: FontWeight.w600,
                        color: AppColors.hint,
                      ),
                    ),
                  ),
                ),
            ],
          ),
          const SizedBox(height: 5),
          GridView.builder(
            shrinkWrap: true,
            physics: const NeverScrollableScrollPhysics(),
            itemCount: offset + days,
            gridDelegate: const SliverGridDelegateWithFixedCrossAxisCount(
              crossAxisCount: 7,
              mainAxisExtent: 48,
            ),
            itemBuilder: (context, index) {
              if (index < offset) return const SizedBox.shrink();
              final day = index - offset + 1;
              final date = DateTime(_month.year, _month.month, day);
              final dayRecords = byDay[date] ?? const <MoneyRecord>[];
              final isToday = sameDay(date, now);
              return _DayCell(
                day: day,
                count: dayRecords.length,
                isToday: isToday,
                onTap: () => _showDay(context, date, dayRecords),
              );
            },
          ),
          const SizedBox(height: 6),
          Row(
            mainAxisAlignment: MainAxisAlignment.center,
            children: [
              Container(
                width: 7,
                height: 7,
                decoration: const BoxDecoration(
                  color: AppColors.coral,
                  shape: BoxShape.circle,
                ),
              ),
              const SizedBox(width: 5),
              const Text(
                '有记账的日子',
                style: TextStyle(fontSize: 9.5, color: AppColors.hint),
              ),
              const SizedBox(width: 14),
              Container(
                width: 12,
                height: 12,
                decoration: BoxDecoration(
                  shape: BoxShape.circle,
                  border: Border.all(color: AppColors.coral, width: 1.4),
                ),
              ),
              const SizedBox(width: 5),
              const Text(
                '今天',
                style: TextStyle(fontSize: 9.5, color: AppColors.hint),
              ),
            ],
          ),
        ],
      ),
    );
  }

  void _showDay(
    BuildContext context,
    DateTime date,
    List<MoneyRecord> records,
  ) {
    if (records.isEmpty) {
      ScaffoldMessenger.of(
        context,
      ).showSnackBar(SnackBar(content: Text('${shortMonthDay(date)} 这天没有记账')));
      return;
    }
    final income = records
        .where((record) => record.isIncome)
        .fold<double>(0, (sum, record) => sum + record.amount);
    final expense = records
        .where((record) => !record.isIncome)
        .fold<double>(0, (sum, record) => sum + record.amount);

    showGlassSheet<void>(
      context: context,
      useSafeArea: true,
      constraints: const BoxConstraints(maxWidth: 620),
      builder: (sheetContext) => SafeArea(
        top: false,
        child: SingleChildScrollView(
          padding: const EdgeInsets.fromLTRB(20, 0, 20, 22),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              const SheetHandle(),
              Row(
                children: [
                  Expanded(
                    child: Text(
                      dateHeading(date),
                      style: const TextStyle(
                        fontSize: 19,
                        fontWeight: FontWeight.w800,
                        color: AppColors.ink,
                      ),
                    ),
                  ),
                  IconButton(
                    onPressed: () => Navigator.of(sheetContext).pop(),
                    icon: const Icon(Icons.close_rounded),
                  ),
                ],
              ),
              Row(
                children: [
                  Pill(
                    text: '收入 ${yuan(income)}',
                    color: AppColors.mintInk,
                    background: AppColors.mintSoft,
                  ),
                  const SizedBox(width: 7),
                  Pill(
                    text: '支出 ${yuan(expense)}',
                    color: AppColors.coralInk,
                    background: AppColors.coralSoft,
                  ),
                ],
              ),
              const SizedBox(height: 12),
              SoftCard(
                padding: const EdgeInsets.symmetric(
                  horizontal: 14,
                  vertical: 4,
                ),
                child: Column(
                  children: [
                    for (var i = 0; i < records.length; i++) ...[
                      RecordTile(record: records[i]),
                      if (i != records.length - 1)
                        const Divider(height: 1, indent: 54),
                    ],
                  ],
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}

class _DayCell extends StatelessWidget {
  const _DayCell({
    required this.day,
    required this.count,
    required this.isToday,
    required this.onTap,
  });

  final int day;
  final int count;
  final bool isToday;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    final active = count > 0;
    return Padding(
      padding: const EdgeInsets.all(2),
      child: Material(
        color: active ? AppColors.coralSoft : Colors.transparent,
        borderRadius: BorderRadius.circular(11),
        child: InkWell(
          onTap: onTap,
          borderRadius: BorderRadius.circular(11),
          child: Container(
            decoration: BoxDecoration(
              borderRadius: BorderRadius.circular(11),
              border: Border.all(
                color: isToday ? AppColors.coral : Colors.transparent,
                width: 1.3,
              ),
            ),
            child: Column(
              mainAxisAlignment: MainAxisAlignment.center,
              children: [
                Text(
                  '$day',
                  style: TextStyle(
                    fontSize: 11.5,
                    fontWeight: active || isToday
                        ? FontWeight.w800
                        : FontWeight.w500,
                    color: active
                        ? AppColors.coralInk
                        : isToday
                        ? AppColors.coralInk
                        : AppColors.inkSoft,
                  ),
                ),
                if (active) ...[
                  const SizedBox(height: 2),
                  Container(
                    width: 4,
                    height: 4,
                    decoration: const BoxDecoration(
                      color: AppColors.coral,
                      shape: BoxShape.circle,
                    ),
                  ),
                ],
              ],
            ),
          ),
        ),
      ),
    );
  }
}
