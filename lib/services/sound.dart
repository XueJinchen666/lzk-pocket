import 'package:flutter/services.dart';

/// 音效桥：调用 Android 原生 SoundPool，读取 res/raw 里的 wav。
///
/// 不用 audioplayers 之类的插件，少一个依赖，也避免插件和 AGP 版本打架。
/// 在 Web / 测试环境里没有这个 MethodChannel，静默忽略即可。
class AppSounds {
  static const MethodChannel _channel = MethodChannel(
    'com.lizhengkun.pocket/sound',
  );

  static bool enabled = true;

  static Future<void> play(String name) async {
    if (!enabled) return;
    try {
      await _channel.invokeMethod<bool>('play', {'name': name});
    } on MissingPluginException {
      // Web 预览没有原生通道。
    } on PlatformException {
      // 音效失败不影响记账。
    }
  }

  static Future<void> coin() => play('coin');

  static Future<void> pop() => play('pop');

  static Future<void> alert() => play('alert');

  static Future<void> ace() => play('ace');

  /// v1.1 的原创音效。
  static Future<void> bang() => play('bang');

  static Future<void> yay() => play('yay');

  static Future<void> economy() => play('economy');

  static Future<void> full() => play('full');

  static Future<void> hold() => play('hold');
}
