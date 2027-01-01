import 'dart:convert';

import 'package:flutter/material.dart';

import '../app_scope.dart';
import '../core/format.dart';
import '../core/theme.dart';
import '../services/backup_service.dart';
import 'widgets/soft_card.dart';

/// 本地备份与恢复：导出一个 JSON 文件，或从 JSON 恢复全部数据。
class BackupPage extends StatelessWidget {
  BackupPage({super.key});

  Future<void> _export(BuildContext context) async {
    final store = AppScope.of(context);
    final messenger = ScaffoldMessenger.of(context);
    try {
      final text = JsonEncoder.withIndent('  ')
          .convert(store.exportBackup());
      await shareBackupFile(text);
      await store.updateSettings(
        store.settings.copyWith(
          lastBackupAt: DateTime.now().toIso8601String(),
        ),
      );
      messenger.showSnackBar(
        const SnackBar(content: Text('备份文件已生成，记得把它保存到安全的地方')),
      );
    } catch (e) {
      messenger.showSnackBar(
        SnackBar(content: Text('备份没有成功：$e')),
      );
    }
  }

  Future<void> _import(BuildContext context) async {
    final store = AppScope.of(context);
    final messenger = ScaffoldMessenger.of(context);
    String? raw;
    try {
      raw = await pickBackupFile();
    } catch (e) {
      messenger.showSnackBar(SnackBar(content: Text('读取失败：$e')));
      return;
    }
    if (raw == null || !context.mounted) return;
    Map<dynamic, dynamic> data;
    try {
      final decoded = jsonDecode(raw);
      if (decoded is! Map) throw const FormatException('备份格式不对');
      data = decoded;
    } catch (_) {
      messenger.showSnackBar(const SnackBar(content: Text('这个文件不是小金库备份')));
      return;
    }
    final ok = await showDialog<bool>(
      context: context,
      builder: (dialogContext) => AlertDialog(
        title: const Text('恢复这个备份？'),
        content: const Text(
          '当前的流水、目标、照片、账本和设置都会被备份里的内容替换，恢复后无法撤回。',
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.of(dialogContext).pop(false),
            child: const Text('取消'),
          ),
          FilledButton(
            style: FilledButton.styleFrom(minimumSize: const Size(0, 44), padding: const EdgeInsets.symmetric(horizontal: 18)),
            onPressed: () => Navigator.of(dialogContext).pop(true),
            child: const Text('恢复'),
          ),
        ],
      ),
    );
    if (ok != true || !context.mounted) return;
    try {
      await store.restoreBackup(data);
      messenger.showSnackBar(const SnackBar(content: Text('备份已恢复')));
    } catch (e) {
      messenger.showSnackBar(SnackBar(content: Text('恢复失败：$e')));
    }
  }

  @override
  Widget build(BuildContext context) {
    final settings = AppScope.of(context).settings;
    final last = DateTime.tryParse(settings.lastBackupAt);
    final backupLabel = last == null
        ? '还没有备份过，建议现在导出一次'
        : '上次备份：${dateTimeLabel(last)}';
    return Scaffold(
      appBar: AppBar(title: const Text('备份与恢复')),
      body: ListView(
        padding: const EdgeInsets.fromLTRB(20, 10, 20, 30),
        children: [
          Text(
            backupLabel,
            style: TextStyle(
              fontSize: 13,
              color: last == null ? AppColors.orange : AppColors.hint,
              height: 1.6,
              fontWeight: last == null ? FontWeight.w600 : FontWeight.w400,
            ),
          ),
          SizedBox(height: 6),
          Text(
            '小金库不会自动上传数据。换手机或重装前，可以手动备份成一个文件，妥善保存。',
            style: TextStyle(fontSize: 13, color: AppColors.hint, height: 1.6),
          ),
          const SizedBox(height: 16),
          SoftCard(
            child: Column(
              children: [
                ListTile(
                  contentPadding: EdgeInsets.zero,
                  leading: Icon(Icons.upload_file_rounded, color: AppColors.ink),
                  title: const Text('导出备份'),
                  subtitle: const Text('生成 JSON 备份文件，包含流水、目标、相册和设置'),
                  trailing: const Icon(Icons.chevron_right_rounded),
                  onTap: () => _export(context),
                ),
                Divider(height: 1),
                ListTile(
                  contentPadding: EdgeInsets.zero,
                  leading: Icon(Icons.restore_rounded, color: AppColors.ink),
                  title: const Text('从备份恢复'),
                  subtitle: const Text('选择之前导出的 JSON 文件，恢复全部本地数据'),
                  trailing: const Icon(Icons.chevron_right_rounded),
                  onTap: () => _import(context),
                ),
              ],
            ),
          ),
          const SizedBox(height: 16),
          SoftCard(
            color: AppColors.surfaceAlt,
            child: Row(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Icon(Icons.info_outline_rounded, size: 18, color: AppColors.inkSoft),
                const SizedBox(width: 10),
                Expanded(
                  child: Text(
                    '备份文件里有完整的账目和照片，请不要发给不信任的人。恢复会覆盖当前数据，建议先导出一份当前备份。',
                    style: TextStyle(fontSize: 12.5, color: AppColors.inkSoft, height: 1.6),
                  ),
                ),
              ],
            ),
          ),
        ],
      ),
    );
  }
}
