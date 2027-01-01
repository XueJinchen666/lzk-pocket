import 'dart:convert';
import 'dart:io';

import 'package:image_picker/image_picker.dart';
import 'package:path_provider/path_provider.dart';
import 'package:share_plus/share_plus.dart';

class PickedPhoto {
  const PickedPhoto({required this.name, required this.base64, this.path = ''});

  final String name;
  final String base64;
  final String path;
}

/// 从系统相册或相机取一张图，压到 70% 后以 base64 存进 App 自己的相册/账本。
Future<PickedPhoto?> pickPhoto(ImageSource source) async {
  final picker = ImagePicker();
  final file = await picker.pickImage(
    source: source,
    maxWidth: 1400,
    imageQuality: 70,
  );
  if (file == null) return null;
  final bytes = await file.readAsBytes();
  if (bytes.isEmpty) return null;
  return PickedPhoto(
    name: file.name,
    base64: base64Encode(bytes),
    path: file.path,
  );
}

/// 把 base64 解码到临时文件，用于调用系统分享面板。
Future<void> sharePhotoBase64(String base64, String name) async {
  final dir = await getTemporaryDirectory();
  final safe = name.replaceAll(RegExp(r'[\\/:*?"<>|]'), '_');
  final file = File('${dir.path}/$safe.jpg');
  await file.writeAsBytes(base64Decode(base64));
  await SharePlus.instance.share(
    ShareParams(files: [XFile(file.path, mimeType: 'image/jpeg')]),
  );
}
