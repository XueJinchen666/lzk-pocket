import 'package:flutter/material.dart';

import '../app_scope.dart';
import '../core/format.dart';
import '../core/theme.dart';
import '../data/models.dart';
import 'widgets/dialogs.dart';
import 'widgets/soft_card.dart';

/// 最近删除：删除的流水保留 30 天，可以恢复或彻底删除。
class TrashPage extends StatelessWidget {
  TrashPage({super.key});

  Future<void> _restore(BuildContext context, TrashRecord item) async {
    final store = AppScope.of(context);
    final ok = await store.restoreRecord(item.record.id);
    if (!context.mounted) return;
    ScaffoldMessenger.of(context).showSnackBar(
      SnackBar(content: Text(ok ? '已经恢复到流水里了' : '恢复失败，可能原账本已经不存在')),
    );
  }

  Future<void> _purge(BuildContext context, TrashRecord item) async {
    final store = AppScope.of(context);
    final ok = await showConfirmDialog(
      context,
      title: '彻底删除这一笔？',
      message: '删除后就再也找不回来了。',
      cancelLabel: '取消',
      confirmLabel: '彻底删除',
      danger: true,
    );
    if (!ok) return;
    await store.deleteForever(item.record.id);
  }

  Future<void> _empty(BuildContext context) async {
    final store = AppScope.of(context);
    final ok = await showConfirmDialog(
      context,
      title: '清空最近删除？',
      message: '里面的所有记录都会被彻底删除，无法恢复。',
      cancelLabel: '取消',
      confirmLabel: '全部清空',
      danger: true,
    );
    if (!ok) return;
    await store.emptyTrash();
  }

  @override
  Widget build(BuildContext context) {
    final store = AppScope.of(context);
    final items = store.trashRecords;
    return Scaffold(
      appBar: AppBar(
        title: Text('最近删除'),
        actions: [
          if (items.isNotEmpty)
            TextButton(
              onPressed: () => _empty(context),
              child: Text('清空', style: TextStyle(color: AppColors.red)),
            ),
        ],
      ),
      body: items.isEmpty
          ? Center(
              child: Padding(
                padding: EdgeInsets.all(32),
                child: Column(
                  mainAxisSize: MainAxisSize.min,
                  children: [
                    Icon(Icons.delete_outline_rounded, size: 48, color: AppColors.hint),
                    SizedBox(height: 12),
                    Text('没有最近删除的记录', style: TextStyle(fontSize: 16, fontWeight: FontWeight.w600, color: AppColors.ink)),
                    SizedBox(height: 6),
                    Text(
                      '删掉的流水会先放在这里，30 天后自动清除。',
                      textAlign: TextAlign.center,
                      style: TextStyle(fontSize: 13, color: AppColors.hint, height: 1.6),
                    ),
                  ],
                ),
              ),
            )
          : ListView(
              padding: EdgeInsets.fromLTRB(20, 8, 20, 30 + MediaQuery.paddingOf(context).bottom),
              children: [
                Text(
                  '删掉的流水会在这里保留 30 天，到期自动清除。',
                  style: TextStyle(fontSize: 13, color: AppColors.hint, height: 1.6),
                ),
                SizedBox(height: 14),
                for (final item in items)
                  Padding(
                    padding: EdgeInsets.only(bottom: 12),
                    child: SoftCard(
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Row(
                            children: [
                              Expanded(
                                child: Text(
                                  item.record.category,
                                  style: TextStyle(fontSize: 15, fontWeight: FontWeight.w600, color: AppColors.ink),
                                ),
                              ),
                              Text(
                                yuanRaw(item.record.amount, sign: item.record.isIncome),
                                style: TextStyle(
                                  fontSize: 15,
                                  fontWeight: FontWeight.w700,
                                  color: item.record.isIncome ? AppColors.green : AppColors.ink,
                                ),
                              ),
                            ],
                          ),
                          SizedBox(height: 5),
                          Text(
                            '${item.record.note.isEmpty ? '没有备注' : item.record.note} · ${dateTimeLabel(item.record.createdAt)}',
                            maxLines: 2,
                            overflow: TextOverflow.ellipsis,
                            style: TextStyle(fontSize: 12, color: AppColors.hint, height: 1.5),
                          ),
                          SizedBox(height: 10),
                          Row(
                            children: [
                              Expanded(
                                child: Text(
                                  '还剩 ${item.daysLeft} 天',
                                  style: TextStyle(fontSize: 12, color: AppColors.inkSoft),
                                ),
                              ),
                              TextButton(
                                onPressed: () => _purge(context, item),
                                child: Text('彻底删除', style: TextStyle(color: AppColors.red)),
                              ),
                              SizedBox(width: 4),
                              FilledButton(
                                onPressed: () => _restore(context, item),
                                style: FilledButton.styleFrom(
                                  minimumSize: Size(0, 38),
                                  padding: EdgeInsets.symmetric(horizontal: 16),
                                ),
                                child: Text('恢复'),
                              ),
                            ],
                          ),
                        ],
                      ),
                    ),
                  ),
              ],
            ),
    );
  }
}
