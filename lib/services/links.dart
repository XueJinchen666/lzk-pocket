import 'package:flutter/foundation.dart';
import 'package:flutter/services.dart';

/// 用 Android 原生 Intent 打开系统浏览器。
///
/// App 本身不申请 INTERNET 权限，也不发网络请求；这里只是把
/// GitHub Releases 的网址交给手机浏览器，下载和安装都由系统负责。
class AppLinks {
  AppLinks._();

  static const MethodChannel _channel = MethodChannel(
    'com.xiaojinku.ledger/links',
  );

  static bool isHttpUrl(String value) {
    final uri = Uri.tryParse(value.trim());
    return uri != null &&
        (uri.scheme == 'https' || uri.scheme == 'http') &&
        uri.host.isNotEmpty;
  }

  static Future<bool> openExternal(String url) async {
    if (kIsWeb || !isHttpUrl(url)) return false;
    try {
      final result = await _channel.invokeMethod<bool>('open', {'url': url});
      return result == true;
    } on MissingPluginException {
      return false;
    } on PlatformException {
      return false;
    }
  }

  /// 调起系统邮件应用，把收件人和正文预先填好；不会在后台偷偷发送。
  static Future<bool> openFeedbackEmail({
    required String email,
    required String subject,
    required String body,
  }) async {
    final address = email.trim();
    if (kIsWeb || !address.contains('@')) return false;
    try {
      final result = await _channel.invokeMethod<bool>('openFeedback', {
        'email': address,
        'subject': subject,
        'body': body,
      });
      return result == true;
    } on MissingPluginException {
      return false;
    } on PlatformException {
      return false;
    }
  }
}
