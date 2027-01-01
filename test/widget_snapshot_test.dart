import 'package:flutter_test/flutter_test.dart';

import 'package:pocket/core/widget_snapshot.dart';
import 'package:pocket/data/models.dart';

Map<String, Object> _snapshot({
  int style = 0,
  bool privacy = false,
}) {
  return buildWidgetSnapshot(
    style: style,
    privacyMode: privacy,
    availableBalance: 471,
    monthIncome: 800,
    monthExpense: 149,
    monthSavingsRate: 0.81,
    goalName: '旅行基金',
    goalSaved: 1200,
    goalTarget: 3000,
    goalProgress: 0.4,
    goalRemaining: 1800,
    budgetCategory: '餐饮',
    weekBudget: 300,
    weekSpent: 32,
    weekLeft: 268,
    weekProgress: 32 / 300,
  );
}

void main() {
  test('小组件四种样式都能生成固定字段', () {
    final ink = _snapshot(style: 0);
    expect(ink['title'], '现在能用的钱');
    expect(ink['value'], '¥ 471.00');
    expect(ink['showProgress'], isFalse);

    final paper = _snapshot(style: 1);
    expect(paper['title'], '本月结余');
    expect(paper['value'], '¥ 651.00');
    expect(paper['footer'], '存钱率 81%');

    final green = _snapshot(style: 2);
    expect(green['title'], '旅行基金');
    expect(green['value'], '已存 ¥ 1,200.00');
    expect(green['progress'], 40);
    expect(green['showProgress'], isTrue);

    final cream = _snapshot(style: 3);
    expect(cream['title'], '本周餐饮预算');
    expect(cream['value'], '已花 ¥ 32.00');
    expect(cream['progress'], 11);
  });

  test('隐私模式不会把金额写进小组件', () {
    for (var style = 0; style < 4; style++) {
      final data = _snapshot(style: style, privacy: true);
      expect(data['value'].toString(), contains('••••'));
      expect(data['leftValue'].toString(), anyOf('—', contains('••••')));
      expect(data['rightValue'].toString(), anyOf('—', contains('••••')));
      expect(data.values.join(' '), isNot(contains('471')));
      expect(data.values.join(' '), isNot(contains('800')));
    }
  });

  test('样式编号越界会被收回到 0..3，空目标有兜底', () {
    final data = buildWidgetSnapshot(
      style: 99,
      privacyMode: false,
      availableBalance: 0,
      monthIncome: 0,
      monthExpense: 0,
      monthSavingsRate: 0,
      goalName: null,
      goalSaved: 0,
      goalTarget: 0,
      goalProgress: 0,
      goalRemaining: 0,
      budgetCategory: '餐饮',
      weekBudget: 0,
      weekSpent: 0,
      weekLeft: 0,
      weekProgress: 0,
    );
    expect(data['style'], 3);
    final emptyGoal = buildWidgetSnapshot(
      style: 2,
      privacyMode: false,
      availableBalance: 0,
      monthIncome: 0,
      monthExpense: 0,
      monthSavingsRate: 0,
      goalName: '',
      goalSaved: 0,
      goalTarget: 0,
      goalProgress: 0,
      goalRemaining: 0,
      budgetCategory: '餐饮',
      weekBudget: 0,
      weekSpent: 0,
      weekLeft: 0,
      weekProgress: 0,
    );
    expect(emptyGoal['title'], '还没有存钱目标');
  });

  test('我的卡片常驻设置和小组件样式默认值', () {
    final defaults = AppSettings();
    expect(defaults.desktopWidgetStyle, 0);
    expect(defaults.feedbackEmail, isEmpty);
    expect(AppSettings.fromMap({'desktopWidgetStyle': 9}).desktopWidgetStyle, 3);
    expect(AppSettings.fromMap({'desktopWidgetStyle': -1}).desktopWidgetStyle, 0);
    expect(
      defaults.copyWith(desktopWidgetStyle: 2).desktopWidgetStyle,
      2,
    );
  });
}
