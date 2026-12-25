import 'package:flutter/material.dart';

import '../app_scope.dart';
import '../core/format.dart';
import '../core/logic.dart';
import '../core/theme.dart';
import '../data/catalog.dart';
import '../data/models.dart';
import 'widgets/add_record_sheet.dart';
import 'widgets/badge_dialogs.dart';
import 'widgets/common.dart';
import 'widgets/dialogs.dart';
import 'widgets/record_tile.dart';
import 'widgets/soft_card.dart';
import 'widgets/liquid_glass.dart';

/// 全部流水。只做浏览、筛选、删除，不做复杂筛选器。
class RecordsPage extends StatefulWidget {
  const RecordsPage({super.key});

  @override
  State<RecordsPage> createState() => _RecordsPageState();
}

class _RecordsPageState extends State<RecordsPage> {
  RecordType? _filter;

  Future<void> _addRecord() async {
    final added = await showAddRecordSheet(context);
    if (!mounted || added != true) return;
    await showPendingBadges(context);
  }

  Future<void> _delete(MoneyRecord record, {bool confirm = true}) async {
    if (confirm) {
      final ok = await showConfirmDialog(
        context,
        title: '删掉这条？',
        message: '“${record.category} ${yuan(record.amount)}”会从流水里消失 删了就找不回来',
        confirmLabel: '删掉',
        danger: true,
      );
      if (!ok || !mounted) return;
    }
    await AppScope.of(context).deleteRecord(record.id);
    if (!mounted) return;
    ScaffoldMessenger.of(context)
        .showSnackBar(const SnackBar(content: Text('删掉了 下次花之前多想一秒')));
  }

  Future<void> _openDetail(MoneyRecord record) async {
    final shouldDelete = await showGlassSheet<bool>(
      context: context,
      isScrollControlled: true,
      useSafeArea: true,
      constraints: const BoxConstraints(maxWidth: 560),
      builder: (_) => _RecordDetailSheet(record: record),
    );
    if (shouldDelete == true && mounted) {
      await _delete(record, confirm: false);
    }
  }

  @override
  Widget build(BuildContext context) {
    final store = AppScope.of(context);
    final all = store.records;
    final filtered = _filter == null
        ? all
        : all.where((record) => record.type == _filter).toList();
    final income = filtered
        .where((record) => record.isIncome)
        .fold(0.0, (sum, record) => sum + record.amount);
    final expense = filtered
        .where((record) => !record.isIncome)
        .fold(0.0, (sum, record) => sum + record.amount);

    final groups = <DateTime, List<MoneyRecord>>{};
    for (final record in filtered) {
      groups.putIfAbsent(dayStart(record.createdAt), () => []).add(record);
    }
    final days = groups.keys.toList();

    return SafeArea(
      bottom: false,
      child: CustomScrollView(
        slivers: [
          SliverToBoxAdapter(
            child: PageHeader(
              title: '流水',
              subtitle: '一共 ${all.length} 笔 都是你自己记的',
              padding: const EdgeInsets.fromLTRB(20, 16, 20, 6),
            ),
          ),
          SliverToBoxAdapter(
            child: Padding(
              padding: const EdgeInsets.fromLTRB(20, 8, 20, 0),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Wrap(
                    spacing: 8,
                    runSpacing: 8,
                    children: [
                      _FilterChip(
                        label: '全部',
                        selected: _filter == null,
                        onTap: () => setState(() => _filter = null),
                      ),
                      _FilterChip(
                        label: '收入',
                        selected: _filter == RecordType.income,
                        onTap: () =>
                            setState(() => _filter = RecordType.income),
                      ),
                      _FilterChip(
                        label: '支出',
                        selected: _filter == RecordType.expense,
                        onTap: () =>
                            setState(() => _filter = RecordType.expense),
                      ),
                    ],
                  ),
                  const SizedBox(height: 12),
                  Wrap(
                    spacing: 7,
                    runSpacing: 7,
                    children: [
                      Pill(
                        text: '${filtered.length} 笔',
                        icon: Icons.receipt_long_rounded,
                      ),
                      Pill(
                        text: '收入 ${yuan(income)}',
                        color: AppColors.mintInk,
                        background: AppColors.mintSoft,
                        icon: Icons.south_west_rounded,
                      ),
                      Pill(
                        text: '支出 ${yuan(expense)}',
                        color: AppColors.coralInk,
                        background: AppColors.coralSoft,
                        icon: Icons.north_east_rounded,
                      ),
                    ],
                  ),
                ],
              ),
            ),
          ),
          if (filtered.isEmpty)
            SliverFillRemaining(
              hasScrollBody: false,
              child: EmptyState(
                icon: _filter == null
                    ? Icons.receipt_long_outlined
                    : Icons.filter_alt_off_outlined,
                title: _filter == null ? '还没有流水' : '这里还是空的',
                message: _filter == null ? '从第一笔开始 慢慢就知道钱去哪了' : '换个筛选看看 或者去记一笔',
                actionLabel: '记一笔',
                onAction: _addRecord,
              ),
            )
          else
            SliverPadding(
              padding: const EdgeInsets.fromLTRB(20, 0, 20, 150),
              sliver: SliverList.builder(
                itemCount: days.length,
                itemBuilder: (context, index) {
                  final day = days[index];
                  final records = groups[day]!;
                  return _DayGroup(
                    day: day,
                    records: records,
                    onTapRecord: _openDetail,
                    onLongPressRecord: _delete,
                  );
                },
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
    return GestureDetector(
      onTap: onTap,
      behavior: HitTestBehavior.opaque,
      child: AnimatedContainer(
        duration: const Duration(milliseconds: 150),
        padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 9),
        decoration: BoxDecoration(
          color: selected
              ? AppColors.navy.withValues(alpha: 0.94)
              : Colors.white.withValues(alpha: 0.52),
          borderRadius: BorderRadius.circular(999),
          border: Border.all(
            color: selected
                ? Colors.white.withValues(alpha: 0.20)
                : Colors.white.withValues(alpha: 0.72),
          ),
          boxShadow: [
            BoxShadow(
              color: AppColors.navy.withValues(alpha: selected ? 0.14 : 0.05),
              blurRadius: 14,
              offset: const Offset(0, 5),
            ),
          ],
        ),
        child: Text(
          label,
          style: TextStyle(
            fontSize: 12.5,
            fontWeight: FontWeight.w700,
            color: selected ? AppColors.surface : AppColors.inkSoft,
          ),
        ),
      ),
    );
  }
}

class _DayGroup extends StatelessWidget {
  const _DayGroup({
    required this.day,
    required this.records,
    required this.onTapRecord,
    required this.onLongPressRecord,
  });

  final DateTime day;
  final List<MoneyRecord> records;
  final ValueChanged<MoneyRecord> onTapRecord;
  final ValueChanged<MoneyRecord> onLongPressRecord;

  @override
  Widget build(BuildContext context) {
    final expense = records
        .where((record) => !record.isIncome)
        .fold(0.0, (sum, record) => sum + record.amount);
    final income = records
        .where((record) => record.isIncome)
        .fold(0.0, (sum, record) => sum + record.amount);

    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Padding(
          padding: const EdgeInsets.fromLTRB(4, 20, 4, 8),
          child: Row(
            children: [
              Text(
                dateHeading(day),
                style: const TextStyle(
                  fontSize: 13,
                  fontWeight: FontWeight.w800,
                  color: AppColors.ink,
                ),
              ),
              const Spacer(),
              if (expense > 0.005)
                Text(
                  '支出 ${yuan(expense)}',
                  style: const TextStyle(
                    fontSize: 11,
                    fontWeight: FontWeight.w600,
                    color: AppColors.coralInk,
                  ),
                ),
              if (expense > 0.005 && income > 0.005) const SizedBox(width: 8),
              if (income > 0.005)
                Text(
                  '收入 ${yuan(income)}',
                  style: const TextStyle(
                    fontSize: 11,
                    fontWeight: FontWeight.w600,
                    color: AppColors.mintInk,
                  ),
                ),
            ],
          ),
        ),
        SoftCard(
          padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 4),
          child: Column(
            children: [
              for (var i = 0; i < records.length; i++) ...[
                RecordTile(
                  record: records[i],
                  onTap: () => onTapRecord(records[i]),
                  onLongPress: () => onLongPressRecord(records[i]),
                  padding: const EdgeInsets.symmetric(
                    horizontal: 2,
                    vertical: 10,
                  ),
                ),
                if (i != records.length - 1)
                  const Divider(height: 1, indent: 54),
              ],
            ],
          ),
        ),
      ],
    );
  }
}

class _RecordDetailSheet extends StatelessWidget {
  const _RecordDetailSheet({required this.record});

  final MoneyRecord record;

  @override
  Widget build(BuildContext context) {
    final category = categoryFor(record.category, record.type);
    final note = record.note.trim();

    return SafeArea(
      top: false,
      child: SingleChildScrollView(
        padding: const EdgeInsets.fromLTRB(22, 0, 22, 22),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          mainAxisSize: MainAxisSize.min,
          children: [
            const SheetHandle(),
            Row(
              children: [
                CategoryAvatar(category: category, size: 46),
                const SizedBox(width: 12),
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(
                        record.category,
                        style: const TextStyle(
                          fontSize: 17,
                          fontWeight: FontWeight.w800,
                          color: AppColors.ink,
                        ),
                      ),
                      const SizedBox(height: 3),
                      Text(
                        '${record.type.label} · ${fullDate(record.createdAt)} ${timeLabel(record.createdAt)}',
                        style: const TextStyle(
                          fontSize: 11.5,
                          color: AppColors.hint,
                        ),
                      ),
                    ],
                  ),
                ),
                IconButton(
                  onPressed: () => Navigator.of(context).pop(),
                  icon: const Icon(Icons.close_rounded),
                  tooltip: '关闭',
                ),
              ],
            ),
            const SizedBox(height: 18),
            Center(
              child: Text(
                '${record.isIncome ? '+' : '-'}¥ ${amount(record.amount)}',
                style: TextStyle(
                  fontSize: 38,
                  fontWeight: FontWeight.w800,
                  letterSpacing: -0.6,
                  color: record.isIncome
                      ? AppColors.mintInk
                      : AppColors.coralInk,
                ),
              ),
            ),
            const SizedBox(height: 20),
            SoftCard(
              color: AppColors.surfaceAlt,
              borderColor: Colors.transparent,
              padding: const EdgeInsets.all(15),
              child: Column(
                children: [
                  Row(
                    children: [
                      const Text(
                        '备注',
                        style: TextStyle(
                          fontSize: 12,
                          fontWeight: FontWeight.w700,
                          color: AppColors.hint,
                        ),
                      ),
                      const SizedBox(width: 12),
                      Expanded(
                        child: Text(
                          note.isEmpty ? '没写备注' : note,
                          textAlign: TextAlign.right,
                          style: TextStyle(
                            fontSize: 13,
                            height: 1.4,
                            fontWeight: FontWeight.w600,
                            color: note.isEmpty
                                ? AppColors.hint
                                : AppColors.ink,
                          ),
                        ),
                      ),
                    ],
                  ),
                  const SizedBox(height: 11),
                  const Divider(height: 1),
                  const SizedBox(height: 11),
                  Row(
                    children: [
                      const Text(
                        '记录时间',
                        style: TextStyle(
                          fontSize: 12,
                          fontWeight: FontWeight.w700,
                          color: AppColors.hint,
                        ),
                      ),
                      const Spacer(),
                      Text(
                        dateTimeLabel(record.createdAt),
                        style: const TextStyle(
                          fontSize: 12.5,
                          fontWeight: FontWeight.w600,
                          color: AppColors.inkSoft,
                        ),
                      ),
                    ],
                  ),
                ],
              ),
            ),
            const SizedBox(height: 22),
            SizedBox(
              width: double.infinity,
              child: OutlinedButton.icon(
                onPressed: () => Navigator.of(context).pop(true),
                style: OutlinedButton.styleFrom(
                  foregroundColor: AppColors.coralInk,
                  side: const BorderSide(color: AppColors.coralSoft),
                ),
                icon: const Icon(Icons.delete_outline_rounded, size: 19),
                label: const Text('删除这条'),
              ),
            ),
            const SizedBox(height: 4),
            const Center(
              child: Text(
                '删掉就真的没了 想清楚再点',
                style: TextStyle(fontSize: 11, color: AppColors.hint),
              ),
            ),
          ],
        ),
      ),
    );
  }
}
