import 'dart:convert';

import 'package:flutter/foundation.dart';
import 'package:flutter/services.dart';

import '../core/widget_snapshot.dart';
import '../data/store.dart';

/// 把首页概览写入系统桌面小部件。
///
/// 小组件本身是原生 AppWidgetProvider，Flutter 只负责在数据变化时
/// 把一份 JSON 快照交给它，不依赖第三方插件。
class DesktopWidgetService {
  DesktopWidgetService._();

  static const MethodChannel _channel =
      MethodChannel('com.xiaojinku.ledger/widget');

  static Future<void> sync(AppStore store) async {
    if (kIsWeb || defaultTargetPlatform != TargetPlatform.android) return;
    try {
      final settings = store.settings;
      final goal = store.activeGoals.isEmpty ? null : store.activeGoals.first;
      final snapshot = buildWidgetSnapshot(
        style: settings.desktopWidgetStyle,
        privacyMode: settings.privacyMode,
        availableBalance: store.availableBalance,
        monthIncome: store.monthIncome,
        monthExpense: store.monthExpense,
        monthSavingsRate: store.monthSavingsRate,
        goalName: goal?.name,
        goalSaved: goal?.savedAmount ?? 0,
        goalTarget: goal?.targetAmount ?? 0,
        goalProgress: goal?.progress ?? 0,
        goalRemaining: goal?.remaining ?? 0,
        budgetCategory: settings.budgetCategory,
        weekBudget: settings.weeklyBudget,
        weekSpent: store.weekBudgetSpent,
        weekLeft: store.weekBudgetLeft,
        weekProgress: store.weekBudgetRatio,
      );
      await _channel.invokeMethod<void>('sync', jsonEncode(snapshot));
    } catch (_) {
      // 桌面没有空间、系统限制或预览环境里，小部件失败不应该影响记账。
    }
  }
}
