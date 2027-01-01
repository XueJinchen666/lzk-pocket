import 'package:flutter/material.dart';

import '../app_scope.dart';
import '../core/format.dart';
import '../core/theme.dart';
import '../data/models.dart';
import 'widgets/common.dart';
import 'widgets/record_detail.dart';
import 'widgets/record_tile.dart';
import 'widgets/soft_card.dart';

enum _RecordFilter { all, income, expense }

/// 全部流水，支持按收支类型、日期筛选，以及按时间正序/倒序排列。
class RecordsPage extends StatefulWidget {
  const RecordsPage({super.key});

  @override
  State<RecordsPage> createState() => _RecordsPageState();
}

class _RecordsPageState extends State<RecordsPage> {
  _RecordFilter _filter = _RecordFilter.all;
  bool _newestFirst = true;
  DateTime? _pickedDate;
  final _searchController = TextEditingController();
  String _query = '';

  @override
  void dispose() {
    _searchController.dispose();
    super.dispose();
  }

  Future<void> _pickDate() async {
    final now = DateTime.now();
    final picked = await showDatePicker(
      context: context,
      initialDate: _pickedDate ?? now,
      firstDate: DateTime(2000),
      lastDate: DateTime(2100),
      helpText: '选择要查看的日期',
    );
    if (picked == null || !mounted) return;
    setState(
      () => _pickedDate = DateTime(picked.year, picked.month, picked.day),
    );
  }

  static bool _sameDay(DateTime a, DateTime b) =>
      a.year == b.year && a.month == b.month && a.day == b.day;

  static String _dateLabel(DateTime d) => '${d.year}年${d.month}月${d.day}日';

  @override
  Widget build(BuildContext context) {
    final store = AppScope.of(context);
    final all = store.records;
    final filtered =
        all.where((r) {
          final typeOk = switch (_filter) {
            _RecordFilter.all => true,
            _RecordFilter.income => r.isIncome,
            _RecordFilter.expense => !r.isIncome,
          };
          final dateOk =
              _pickedDate == null || _sameDay(r.createdAt, _pickedDate!);
          final q = _query.trim().toLowerCase();
          final queryOk =
              q.isEmpty ||
              r.category.toLowerCase().contains(q) ||
              r.note.toLowerCase().contains(q) ||
              r.amount.toStringAsFixed(2).contains(q) ||
              r.location.toLowerCase().contains(q);
          return typeOk && dateOk && queryOk;
        }).toList()..sort(
          (a, b) => _newestFirst
              ? b.createdAt.compareTo(a.createdAt)
              : a.createdAt.compareTo(b.createdAt),
        );
    final totalIncome = filtered
        .where((r) => r.isIncome)
        .fold<double>(0, (s, r) => s + r.amount);
    final totalExpense = filtered
        .where((r) => !r.isIncome)
        .fold<double>(0, (s, r) => s + r.amount);
    final groups = <DateTime, List<MoneyRecord>>{};
    for (final record in filtered) {
      final key = DateTime(
        record.createdAt.year,
        record.createdAt.month,
        record.createdAt.day,
      );
      groups.putIfAbsent(key, () => []).add(record);
    }
    final days = groups.keys.toList()
      ..sort((a, b) => _newestFirst ? b.compareTo(a) : a.compareTo(b));

    return SingleChildScrollView(
      padding: const EdgeInsets.only(bottom: 120),
      child: SafeArea(
        bottom: false,
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            PageHeader(
              title: '流水',
              subtitle: all.isEmpty ? '每一笔都会记在这里' : '一共 ${all.length} 笔',
            ),
            Padding(
              padding: const EdgeInsets.fromLTRB(20, 0, 20, 14),
              child: TextField(
                controller: _searchController,
                onChanged: (value) => setState(() => _query = value),
                textInputAction: TextInputAction.search,
                decoration: InputDecoration(
                  hintText: '搜索分类、备注、金额或地点',
                  prefixIcon: const Icon(Icons.search_rounded),
                  suffixIcon: _query.isEmpty
                      ? null
                      : IconButton(
                          tooltip: '清空搜索',
                          onPressed: () {
                            _searchController.clear();
                            setState(() => _query = '');
                          },
                          icon: const Icon(Icons.close_rounded),
                        ),
                ),
              ),
            ),
            Padding(
              padding: const EdgeInsets.fromLTRB(20, 0, 20, 0),
              child: Wrap(
                spacing: 8,
                runSpacing: 8,
                crossAxisAlignment: WrapCrossAlignment.center,
                children: [
                  const Text(
                    '类型',
                    style: TextStyle(fontSize: 12.5, color: AppColors.hint),
                  ),
                  _FilterChip(
                    label: '全部',
                    selected: _filter == _RecordFilter.all,
                    onTap: () => setState(() => _filter = _RecordFilter.all),
                  ),
                  _FilterChip(
                    label: '收入',
                    selected: _filter == _RecordFilter.income,
                    onTap: () => setState(() => _filter = _RecordFilter.income),
                  ),
                  _FilterChip(
                    label: '支出',
                    selected: _filter == _RecordFilter.expense,
                    onTap: () =>
                        setState(() => _filter = _RecordFilter.expense),
                  ),
                ],
              ),
            ),
            const SizedBox(height: 10),
            Padding(
              padding: const EdgeInsets.fromLTRB(20, 0, 20, 0),
              child: Wrap(
                spacing: 8,
                runSpacing: 8,
                crossAxisAlignment: WrapCrossAlignment.center,
                children: [
                  const Text(
                    '排序',
                    style: TextStyle(fontSize: 12.5, color: AppColors.hint),
                  ),
                  _FilterChip(
                    label: '最新在前',
                    selected: _newestFirst,
                    onTap: () => setState(() => _newestFirst = true),
                  ),
                  _FilterChip(
                    label: '最早在前',
                    selected: !_newestFirst,
                    onTap: () => setState(() => _newestFirst = false),
                  ),
                  OutlinedButton.icon(
                    onPressed: _pickDate,
                    icon: const Icon(Icons.calendar_today_outlined, size: 15),
                    label: Text(
                      _pickedDate == null ? '选择日期' : _dateLabel(_pickedDate!),
                    ),
                    style: OutlinedButton.styleFrom(
                      foregroundColor: AppColors.ink,
                      side: BorderSide(
                        color: _pickedDate == null
                            ? AppColors.line
                            : AppColors.ink,
                      ),
                      padding: const EdgeInsets.symmetric(horizontal: 12),
                      minimumSize: const Size(0, 36),
                      textStyle: const TextStyle(fontSize: 13),
                    ),
                  ),
                  if (_pickedDate != null)
                    IconButton(
                      tooltip: '清除日期',
                      onPressed: () => setState(() => _pickedDate = null),
                      visualDensity: VisualDensity.compact,
                      icon: const Icon(Icons.close_rounded, size: 18),
                    ),
                ],
              ),
            ),
            const SizedBox(height: 12),
            Padding(
              padding: const EdgeInsets.symmetric(horizontal: 20),
              child: Container(
                padding: const EdgeInsets.symmetric(
                  horizontal: 14,
                  vertical: 11,
                ),
                decoration: BoxDecoration(
                  color: AppColors.surface,
                  borderRadius: BorderRadius.circular(14),
                  border: Border.all(color: AppColors.line),
                ),
                child: Row(
                  children: [
                    _Summary(
                      label: '笔数',
                      value: '${filtered.length} 笔',
                      color: AppColors.inkSoft,
                    ),
                    Expanded(
                      child: _Summary(
                        label: '收入',
                        value: yuan(totalIncome),
                        color: AppColors.green,
                      ),
                    ),
                    Expanded(
                      child: _Summary(
                        label: '支出',
                        value: yuan(totalExpense),
                        color: AppColors.orange,
                      ),
                    ),
                  ],
                ),
              ),
            ),
            const SizedBox(height: 4),
            if (days.isEmpty)
              EmptyState(
                icon: Icons.receipt_long_outlined,
                title: '这里还是空的',
                message: _query.trim().isNotEmpty
                    ? '没有找到包含“${_query.trim()}”的记录。'
                    : _pickedDate != null
                    ? '这天没有符合条件的记录，可以换个日期或类型。'
                    : '换个筛选看看，或者点右下角记一笔。',
                padding: const EdgeInsets.symmetric(
                  horizontal: 24,
                  vertical: 56,
                ),
              )
            else
              for (final day in days)
                _DayGroup(day: day, records: groups[day]!),
          ],
        ),
      ),
    );
  }
}

class _Summary extends StatelessWidget {
  const _Summary({
    required this.label,
    required this.value,
    required this.color,
  });

  final String label;
  final String value;
  final Color color;

  @override
  Widget build(BuildContext context) {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Text(
          label,
          style: const TextStyle(fontSize: 11.5, color: AppColors.hint),
        ),
        const SizedBox(height: 3),
        Text(
          value,
          maxLines: 1,
          overflow: TextOverflow.ellipsis,
          style: TextStyle(
            fontSize: 13.5,
            fontWeight: FontWeight.w600,
            color: color,
          ),
        ),
      ],
    );
  }
}

class _DayGroup extends StatelessWidget {
  const _DayGroup({required this.day, required this.records});

  final DateTime day;
  final List<MoneyRecord> records;

  @override
  Widget build(BuildContext context) {
    final expense = records
        .where((r) => !r.isIncome)
        .fold<double>(0, (s, r) => s + r.amount);
    final income = records
        .where((r) => r.isIncome)
        .fold<double>(0, (s, r) => s + r.amount);
    final parts = <String>[
      if (income > 0) '收入 ${yuan(income)}',
      if (expense > 0) '支出 ${yuan(expense)}',
    ];
    return Padding(
      padding: const EdgeInsets.fromLTRB(20, 18, 20, 0),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Padding(
            padding: const EdgeInsets.only(bottom: 8, left: 2, right: 2),
            child: Row(
              children: [
                Expanded(
                  child: Text(
                    dateHeading(day),
                    style: const TextStyle(
                      fontSize: 13,
                      fontWeight: FontWeight.w600,
                      color: AppColors.ink,
                    ),
                  ),
                ),
                Text(
                  parts.join(' · '),
                  style: const TextStyle(fontSize: 12, color: AppColors.hint),
                ),
              ],
            ),
          ),
          SoftCard(
            padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 4),
            child: Column(
              children: [
                for (var i = 0; i < records.length; i++) ...[
                  RecordTile(
                    record: records[i],
                    onTap: () => showRecordDetailSheet(context, records[i]),
                  ),
                  if (i != records.length - 1) const Divider(height: 1),
                ],
              ],
            ),
          ),
        ],
      ),
    );
  }
}

class _FilterChip extends StatelessWidget {
  const _FilterChip({
    required this.label,
    required this.selected,
    required this.onTap,
  });

  final String label;
  final bool selected;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    final accent = Theme.of(context).colorScheme.primary;
    return GestureDetector(
      onTap: onTap,
      child: AnimatedContainer(
        duration: const Duration(milliseconds: 140),
        padding: const EdgeInsets.symmetric(horizontal: 15, vertical: 7),
        decoration: BoxDecoration(
          color: selected ? accent : AppColors.surface,
          borderRadius: BorderRadius.circular(99),
          border: Border.all(color: selected ? accent : AppColors.line),
        ),
        child: Text(
          label,
          style: TextStyle(
            fontSize: 13.5,
            fontWeight: selected ? FontWeight.w600 : FontWeight.w500,
            color: selected ? Colors.white : AppColors.inkSoft,
          ),
        ),
      ),
    );
  }
}
