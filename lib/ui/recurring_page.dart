import 'package:flutter/material.dart';

import '../app_scope.dart';
import '../core/format.dart';
import '../core/theme.dart';
import '../data/catalog.dart';
import '../data/models.dart';
import 'widgets/common.dart';
import 'widgets/soft_card.dart';

/// 周期记账：房租、订阅、工资等可以设置一次，到期自动生成流水。
class RecurringPage extends StatelessWidget {
  RecurringPage({super.key});

  Future<void> _add(BuildContext context) async {
    final store = AppScope.of(context);
    final controller = TextEditingController();
    var type = RecordType.expense;
    var frequency = 'monthly';
    var category = store.categoriesForType(type).first.label;
    var nextRun = DateTime.now().add(const Duration(days: 1));
    var error = '';
    String? note;

    final ok = await showDialog<bool>(
      context: context,
      builder: (dialogContext) => StatefulBuilder(
        builder: (context, setLocal) {
          final categories = store.categoriesForType(type);
          if (!categories.any((c) => c.label == category)) {
            category = categories.first.label;
          }
          return AlertDialog(
            title: const Text('添加周期记账'),
            content: SingleChildScrollView(
              child: Column(
                mainAxisSize: MainAxisSize.min,
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  SegmentedButton<RecordType>(
                    segments: const [
                      ButtonSegment(
                        value: RecordType.expense,
                        label: Text('支出'),
                      ),
                      ButtonSegment(
                        value: RecordType.income,
                        label: Text('收入'),
                      ),
                    ],
                    selected: {type},
                    onSelectionChanged: (value) =>
                        setLocal(() => type = value.first),
                  ),
                  const SizedBox(height: 12),
                  TextField(
                    controller: controller,
                    keyboardType: const TextInputType.numberWithOptions(
                      decimal: true,
                    ),
                    decoration: const InputDecoration(
                      labelText: '每期金额',
                      prefixText: '¥ ',
                    ),
                  ),
                  const SizedBox(height: 12),
                  DropdownButtonFormField<String>(
                    initialValue: category,
                    items: [
                      for (final c in categories)
                        DropdownMenuItem(value: c.label, child: Text(c.label)),
                    ],
                    onChanged: (value) =>
                        setLocal(() => category = value ?? category),
                    decoration: const InputDecoration(labelText: '分类'),
                  ),
                  const SizedBox(height: 12),
                  SegmentedButton<String>(
                    segments: const [
                      ButtonSegment(value: 'monthly', label: Text('每月')),
                      ButtonSegment(value: 'weekly', label: Text('每周')),
                    ],
                    selected: {frequency},
                    onSelectionChanged: (value) =>
                        setLocal(() => frequency = value.first),
                  ),
                  const SizedBox(height: 12),
                  TextField(
                    onChanged: (value) => note = value,
                    decoration: const InputDecoration(
                      labelText: '备注（可不填）',
                      hintText: '例如：房租、视频会员',
                    ),
                  ),
                  const SizedBox(height: 12),
                  Row(
                    children: [
                      Expanded(
                        child: Text(
                          '下次记账：${nextRun.year}年${nextRun.month}月${nextRun.day}日',
                          style: TextStyle(fontSize: 12.5, color: AppColors.hint),
                        ),
                      ),
                      TextButton(
                        onPressed: () async {
                          final picked = await showDatePicker(
                            context: context,
                            firstDate: DateTime(2020),
                            lastDate: DateTime(2100),
                            initialDate: nextRun,
                          );
                          if (picked != null) {
                            final now = DateTime.now();
                            setLocal(
                              () => nextRun = DateTime(
                                picked.year,
                                picked.month,
                                picked.day,
                                now.hour,
                                now.minute,
                              ),
                            );
                          }
                        },
                        child: const Text('选择日期'),
                      ),
                    ],
                  ),
                  if (error.isNotEmpty)
                    Text(
                      error,
                      style: TextStyle(fontSize: 12.5, color: AppColors.red),
                    ),
                ],
              ),
            ),
            actions: [
              TextButton(
                onPressed: () => Navigator.of(dialogContext).pop(false),
                child: const Text('取消'),
              ),
              FilledButton(
                style: FilledButton.styleFrom(minimumSize: const Size(0, 44), padding: const EdgeInsets.symmetric(horizontal: 18)),
                onPressed: () {
                  final value = double.tryParse(controller.text.trim());
                  if (value == null || value <= 0) {
                    setLocal(() => error = '请输入大于 0 的金额');
                    return;
                  }
                  Navigator.of(dialogContext).pop(true);
                },
                child: const Text('保存'),
              ),
            ],
          );
        },
      ),
    );
    if (ok == true) {
      await store.addRecurring(
        type: type,
        amount: double.parse(controller.text.trim()),
        category: category,
        note: note ?? '',
        frequency: frequency,
        nextRunAt: nextRun,
      );
    }
  }

  @override
  Widget build(BuildContext context) {
    final store = AppScope.of(context);
    final rules = store.recurringRules;
    return Scaffold(
      appBar: AppBar(
        title: const Text('周期记账'),
        actions: [
          IconButton(
            tooltip: '添加周期记账',
            onPressed: () => _add(context),
            icon: const Icon(Icons.add_rounded),
          ),
        ],
      ),
      body: ListView(
        padding: const EdgeInsets.fromLTRB(20, 8, 20, 30),
        children: [
          Text(
            '设置一次，到期自动记一笔。每周和每月都可以；只会提前生成一次，不会重复。',
            style: TextStyle(fontSize: 12.5, color: AppColors.hint),
          ),
          const SizedBox(height: 14),
          if (rules.isEmpty)
            SoftCard(
              child: EmptyState(
                icon: Icons.event_repeat_rounded,
                title: '还没有周期记账',
                message: '房租、话费、会员订阅都可以交给它。',
                actionLabel: '添加一条',
                onAction: () => _add(context),
                padding: const EdgeInsets.symmetric(vertical: 16),
              ),
            )
          else
            for (final rule in rules) ...[
              SoftCard(
                padding: const EdgeInsets.fromLTRB(14, 12, 8, 12),
                child: Row(
                  children: [
                    CategoryAvatar(
                      category: SpendCategory(
                        rule.category,
                        rule.type == RecordType.income
                            ? Icons.south_west_rounded
                            : Icons.north_east_rounded,
                        rule.type == RecordType.income
                            ? AppColors.green
                            : AppColors.orange,
                        rule.type == RecordType.income
                            ? AppColors.greenSoft
                            : AppColors.orangeSoft,
                      ),
                      size: 40,
                    ),
                    const SizedBox(width: 12),
                    Expanded(
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Text(
                            '${rule.category}  ${yuan(rule.amount)}',
                            style: TextStyle(
                              fontSize: 15,
                              fontWeight: FontWeight.w600,
                              color: AppColors.ink,
                            ),
                          ),
                          const SizedBox(height: 3),
                          Text(
                            '${rule.frequencyLabel} · 下次 ${rule.nextRunAt.month}月${rule.nextRunAt.day}日${rule.note.isEmpty ? '' : ' · ${rule.note}'}',
                            style: TextStyle(
                              fontSize: 12,
                              color: AppColors.hint,
                            ),
                          ),
                        ],
                      ),
                    ),
                    Switch(
                      value: rule.enabled,
                      onChanged: (on) => store.toggleRecurring(rule.id, on),
                    ),
                    IconButton(
                      tooltip: '删除',
                      icon: Icon(
                        Icons.delete_outline_rounded,
                        color: AppColors.hint,
                      ),
                      onPressed: () => store.deleteRecurring(rule.id),
                    ),
                  ],
                ),
              ),
              const SizedBox(height: 10),
            ],
        ],
      ),
    );
  }
}
