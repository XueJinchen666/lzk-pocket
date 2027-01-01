import 'package:flutter/material.dart';

import 'dart:convert';

import 'package:url_launcher/url_launcher.dart';

import '../../app_scope.dart';
import '../../core/format.dart';
import '../../core/theme.dart';
import '../../data/catalog.dart';
import '../../data/models.dart';
import 'common.dart';
import 'dialogs.dart';

/// 一条流水的详情，可在这里删除。
Future<void> showRecordDetailSheet(BuildContext context, MoneyRecord record) {
  return showModalBottomSheet<void>(
    context: context,
    builder: (sheetContext) => _RecordDetailSheet(record: record),
  );
}

class _RecordDetailSheet extends StatelessWidget {
  const _RecordDetailSheet({required this.record});

  final MoneyRecord record;

  Future<void> _delete(BuildContext context) async {
    final store = AppScope.of(context);
    final ok = await showConfirmDialog(
      context,
      title: '删除这条记录？',
      message: '删除后无法恢复。',
      confirmLabel: '删除',
      danger: true,
    );
    if (!ok || !context.mounted) return;
    await store.deleteRecord(record.id);
    if (!context.mounted) return;
    Navigator.of(context).pop();
    ScaffoldMessenger.of(context)
        .showSnackBar(const SnackBar(content: Text('已删除这条记录')));
  }

  @override
  Widget build(BuildContext context) {
    final category = categoryFor(record.category, record.isIncome);
    final note = record.note.trim();
    return SafeArea(
      top: false,
      child: Padding(
        padding: const EdgeInsets.fromLTRB(22, 0, 22, 20),
        child: Column(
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
                          fontWeight: FontWeight.w700,
                          color: AppColors.ink,
                        ),
                      ),
                      const SizedBox(height: 3),
                      Text(
                        '${record.type.label} · ${dateTimeLabel(record.createdAt)}',
                        style: const TextStyle(
                          fontSize: 12.5,
                          color: AppColors.inkSoft,
                        ),
                      ),
                    ],
                  ),
                ),
                IconButton(
                  tooltip: '关闭',
                  onPressed: () => Navigator.of(context).pop(),
                  icon: const Icon(
                    Icons.close_rounded,
                    color: AppColors.inkSoft,
                  ),
                ),
              ],
            ),
            const SizedBox(height: 20),
            Text(
              '${record.isIncome ? '+' : '-'}${yuan(record.amount)}',
              style: TextStyle(
                fontSize: 34,
                fontWeight: FontWeight.w700,
                color: record.isIncome ? AppColors.green : AppColors.ink,
              ),
            ),
            const SizedBox(height: 22),
            Container(
              padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 4),
              decoration: BoxDecoration(
                color: AppColors.surfaceAlt,
                borderRadius: BorderRadius.circular(14),
              ),
              child: Column(
                children: [
                  _row('备注', note.isEmpty ? '没有备注' : note),
                  const Divider(height: 1),
                  _row('记录时间', dateTimeLabel(record.createdAt)),
                  if (record.location.trim().isNotEmpty)
                    _row('地点', record.location.trim()),
                ],
              ),
            ),
            if (record.photoBase64.isNotEmpty) ...[
              const SizedBox(height: 14),
              ClipRRect(
                borderRadius: BorderRadius.circular(14),
                child: Image.memory(
                  base64Decode(record.photoBase64),
                  height: 180,
                  width: double.infinity,
                  fit: BoxFit.cover,
                ),
              ),
            ],
            if (AppScope.of(context).settings.enableMap &&
                record.location.trim().isNotEmpty) ...[
              const SizedBox(height: 10),
              OutlinedButton.icon(
                onPressed: () => launchUrl(
                  Uri.parse(
                    'https://uri.amap.com/search?keyword=${Uri.encodeComponent(record.location.trim())}',
                  ),
                  mode: LaunchMode.externalApplication,
                ),
                icon: const Icon(Icons.map_outlined, size: 18),
                label: const Text('在地图中查看'),
              ),
            ],
            const SizedBox(height: 20),
            OutlinedButton.icon(
              onPressed: () => _delete(context),
              style: OutlinedButton.styleFrom(
                foregroundColor: AppColors.red,
                side: const BorderSide(color: AppColors.redSoft),
              ),
              icon: const Icon(Icons.delete_outline_rounded, size: 19),
              label: const Text('删除这条'),
            ),
            const SizedBox(height: 8),
            const Text(
              '删除后无法恢复',
              style: TextStyle(fontSize: 12, color: AppColors.hint),
            ),
          ],
        ),
      ),
    );
  }

  Widget _row(String label, String value) {
    return Padding(
      padding: const EdgeInsets.symmetric(vertical: 14),
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          SizedBox(
            width: 76,
            child: Text(
              label,
              style: const TextStyle(fontSize: 13, color: AppColors.hint),
            ),
          ),
          Expanded(
            child: Text(
              value,
              textAlign: TextAlign.right,
              style: const TextStyle(
                fontSize: 13.5,
                color: AppColors.ink,
                height: 1.45,
              ),
            ),
          ),
        ],
      ),
    );
  }
}
