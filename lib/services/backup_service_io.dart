import 'dart:io';

import 'package:file_picker/file_picker.dart';
import 'package:path_provider/path_provider.dart';
import 'package:share_plus/share_plus.dart';

/// 把备份 JSON 写入临时文件并调用系统分享，由用户选择保存位置。
Future<void> shareBackupFile(String json) async {
  final dir = await getTemporaryDirectory();
  final now = DateTime.now();
  final stamp =
      '${now.year}${now.month.toString().padLeft(2, '0')}${now.day.toString().padLeft(2, '0')}_'
      '${now.hour.toString().padLeft(2, '0')}${now.minute.toString().padLeft(2, '0')}';
  final file = File('${dir.path}/小金库备份_$stamp.json');
  await file.writeAsString(json, flush: true);
  await SharePlus.instance.share(
    ShareParams(
      files: [XFile(file.path, mimeType: 'application/json')],
      text: '小金库本地备份',
    ),
  );
}

/// 让用户选一个 .json 备份文件并返回内容；取消时返回 null。
Future<String?> pickBackupFile() async {
  final result = await FilePicker.pickFiles(
    type: FileType.custom,
    allowedExtensions: ['json'],
  );
  if (result.isEmpty) return null;
  final picked = result.first;
  final path = picked.path;
  if (path == null) return null;
  return File(path).readAsString();
}
