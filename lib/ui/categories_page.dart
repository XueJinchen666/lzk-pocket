import 'package:flutter/material.dart';

import '../app_scope.dart';
import '../core/theme.dart';
import '../data/catalog.dart';
import '../data/models.dart';
import 'widgets/common.dart';
import 'widgets/soft_card.dart';

/// 自定义收支分类：内置分类保持不变，这里管理用户自己加的分类。
class CategoriesPage extends StatelessWidget {
  CategoriesPage({super.key});

  Future<void> _add(BuildContext context) async {
    final store = AppScope.of(context);
    final controller = TextEditingController();
    var type = RecordType.expense;
    final ok = await showDialog<bool>(
      context: context,
      builder: (dialogContext) => StatefulBuilder(
        builder: (context, setLocal) => AlertDialog(
          title: const Text('添加分类'),
          content: Column(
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
              const SizedBox(height: 14),
              TextField(
                controller: controller,
                autofocus: true,
                maxLength: 12,
                decoration: const InputDecoration(hintText: '分类名称，如：宠物'),
                onSubmitted: (v) => Navigator.of(dialogContext).pop(true),
              ),
            ],
          ),
          actions: [
            TextButton(
              onPressed: () => Navigator.of(dialogContext).pop(false),
              child: const Text('取消'),
            ),
            FilledButton(
              style: FilledButton.styleFrom(minimumSize: const Size(0, 44), padding: const EdgeInsets.symmetric(horizontal: 18)),
              onPressed: () => Navigator.of(dialogContext).pop(true),
              child: const Text('添加'),
            ),
          ],
        ),
      ),
    );
    if (ok == true) {
      await store.addCategory(controller.text, type);
    }
  }

  @override
  Widget build(BuildContext context) {
    final store = AppScope.of(context);
    final custom = store.customCategories;
    return Scaffold(
      appBar: AppBar(
        title: const Text('分类管理'),
        actions: [
          IconButton(
            tooltip: '添加分类',
            onPressed: () => _add(context),
            icon: const Icon(Icons.add_rounded),
          ),
        ],
      ),
      body: ListView(
        padding: const EdgeInsets.fromLTRB(20, 8, 20, 30),
        children: [
          Text(
            '自定义分类会出现在记一笔的分类列表里，也会出现在统计中。',
            style: TextStyle(fontSize: 12.5, color: AppColors.hint),
          ),
          const SizedBox(height: 14),
          SectionHeader(
            title: '我的分类',
            padding: const EdgeInsets.only(bottom: 8),
          ),
          if (custom.isEmpty)
            SoftCard(
              child: Text(
                '还没有自定义分类。点右上角“+”添加一个吧。',
                style: TextStyle(color: AppColors.inkSoft),
              ),
            )
          else
            SoftCard(
              padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 4),
              child: Column(
                children: [
                  for (var i = 0; i < custom.length; i++) ...[
                    if (i > 0) Divider(height: 1, indent: 44),
                    ListTile(
                      contentPadding: EdgeInsets.zero,
                      leading: CategoryAvatar(
                        category: SpendCategory(
                          custom[i].name,
                          Icons.label_outline_rounded,
                          AppColors.grey,
                          AppColors.greySoft,
                        ),
                        size: 36,
                      ),
                      title: Text(custom[i].name),
                      subtitle: Text(
                        custom[i].type == RecordType.income ? '收入' : '支出',
                      ),
                      trailing: IconButton(
                        tooltip: '删除分类',
                        icon: Icon(
                          Icons.delete_outline_rounded,
                          color: AppColors.hint,
                        ),
                        onPressed: () async {
                          final ok = await showDialog<bool>(
                            context: context,
                            builder: (ctx) => AlertDialog(
                              title: const Text('删除这个分类？'),
                              content: const Text('已经记下的流水不会受影响。'),
                              actions: [
                                TextButton(
                                  onPressed: () =>
                                      Navigator.of(ctx).pop(false),
                                  child: const Text('取消'),
                                ),
                                FilledButton(
                                  style: FilledButton.styleFrom(minimumSize: const Size(0, 44), padding: const EdgeInsets.symmetric(horizontal: 18)),
                                  onPressed: () =>
                                      Navigator.of(ctx).pop(true),
                                  child: const Text('删除'),
                                ),
                              ],
                            ),
                          );
                          if (ok == true) {
                            await store.deleteCategory(custom[i].id);
                          }
                        },
                      ),
                    ),
                  ],
                ],
              ),
            ),
          const SizedBox(height: 22),
          SectionHeader(
            title: '内置分类',
            padding: const EdgeInsets.only(bottom: 8),
          ),
          SoftCard(
            padding: const EdgeInsets.all(14),
            child: Wrap(
              spacing: 8,
              runSpacing: 8,
              children: [
                for (final c in [...incomeCategories, ...expenseCategories])
                  Chip(
                    avatar: Icon(c.icon, size: 16, color: c.color),
                    label: Text(c.label),
                  ),
              ],
            ),
          ),
        ],
      ),
    );
  }
}
