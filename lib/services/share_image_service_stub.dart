import 'dart:typed_data';

/// 网页预览不提供图片分享。
Future<void> sharePngBytes(
  Uint8List bytes, {
  required String name,
  required String text,
}) async {
  throw UnsupportedError('网页预览暂不支持分享图片');
}
