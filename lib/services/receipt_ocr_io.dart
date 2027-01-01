import 'dart:io';

import 'package:google_mlkit_text_recognition/google_mlkit_text_recognition.dart';

/// 用系统自带/随包的 ML Kit 识别票据文字，不联网。
Future<String> recognizeReceiptText(String path) async {
  if (!Platform.isAndroid && !Platform.isIOS) return '';
  // 中文模型同时能识别票据上的数字和拉丁字母，适合中文小票。
  final recognizer = TextRecognizer(script: TextRecognitionScript.chinese);
  try {
    final result = await recognizer.processImage(InputImage.fromFilePath(path));
    return result.text;
  } finally {
    await recognizer.close();
  }
}
