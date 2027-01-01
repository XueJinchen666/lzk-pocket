import 'dart:io';
import 'dart:typed_data';

import 'package:path_provider/path_provider.dart';
import 'package:share_plus/share_plus.dart';

/// 把内存里的 PNG 写到临时目录，再调用系统分享面板。
Future<void> sharePngBytes(
  Uint8List bytes, {
  required String name,
  required String text,
}) async {
  final dir = await getTemporaryDirectory();
  final file = File('${dir.path}/$name');
  await file.writeAsBytes(bytes, flush: true);
  await SharePlus.instance.share(
    ShareParams(files: [XFile(file.path, mimeType: 'image/png')], text: text),
  );
}
