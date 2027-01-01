import 'dart:io';

import 'package:flutter/services.dart';

import '../data/models.dart';
import '../data/store.dart';

/// 记账提醒：调用 Android 原生通知通道；所有内容只在本机生成。
class AppNotifications {
  static const MethodChannel _channel = MethodChannel(
    'com.xiaojinku.ledger/notify',
  );

  static bool get _supported => Platform.isAndroid;

  static Future<bool> requestPermission() async {
    if (!_supported) return false;
    try {
      return await _channel.invokeMethod<bool>('requestPermission') ?? false;
    } catch (_) {
      return false;
    }
  }

  /// 用户拒绝过通知权限时，直接打开系统的通知设置页，省得层层去翻。
  static Future<void> openSettings() async {
    if (!_supported) return;
    try {
      await _channel.invokeMethod<void>('openSettings');
    } catch (_) {
      // 个别定制系统没有这个页面时安静结束。
    }
  }

  /// 把开关、提醒时间、当前账本的每日收支汇总同步给原生，原生负责定时发通知。
  static Future<void> sync(AppStore store) async {
    if (!_supported) return;
    final settings = store.settings;
    try {
      await _channel.invokeMethod<void>('sync', {
        'dailyEnabled': settings.dailyNotifyEnabled,
        'recordEnabled': settings.recordNotifyEnabled,
        'hour': settings.dailyNotifyMinutes ~/ 60,
        'minute': settings.dailyNotifyMinutes % 60,
        'privacy': settings.privacyMode,
        'summaries': store.dailyTotals,
      });
    } catch (_) {
      // 通知失败不能影响记账本身。
    }
  }

  static Future<void> notifyRecord(AppStore store, MoneyRecord record) async {
    if (!_supported || !store.settings.recordNotifyEnabled) return;
    final settings = store.settings;
    final amount = settings.privacyMode
        ? '¥••••'
        : '¥${record.amount.toStringAsFixed(2)}';
    final kind = record.isIncome ? '收入' : '支出';
    final title = record.isIncome ? '刚刚记了一笔收入' : '刚刚记了一笔支出';
    final body = '$kind $amount · ${record.category}';
    try {
      await _channel.invokeMethod<void>('notifyRecord', {
        'title': title,
        'body': body,
      });
    } catch (_) {
      // 系统关闭通知时也不打断记账。
    }
  }
}
