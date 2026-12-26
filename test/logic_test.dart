import 'package:flutter_test/flutter_test.dart';
import 'package:pocket/core/format.dart';
import 'package:pocket/core/logic.dart';
import 'package:pocket/data/models.dart';
import 'package:pocket/ui/nav/dock_core.dart';

MoneyRecord recordAt(DateTime time, {double amount = 10}) => MoneyRecord(
  id: 'test-${time.microsecondsSinceEpoch}',
  type: RecordType.expense,
  amount: amount,
  category: '零食饮品',
  note: '',
  createdAt: time,
);

void main() {
  group('金额格式', () {
    test('千分位与两位小数', () {
      expect(amount(1234.5), '1,234.50');
      expect(amount(0), '0.00');
      expect(amount(9876543.2), '9,876,543.20');
    });

    test('人民币符号与负数', () {
      expect(yuan(12.5), '¥ 12.50');
      expect(yuan(-12.5), '-¥ 12.50');
      expect(yuan(12.5, sign: true), '+¥ 12.50');
    });

    test('百分比四舍五入', () {
      expect(percent(0.236), '24%');
      expect(percent(1), '100%');
    });
  });

  group('连续记账天数', () {
    final now = DateTime(2026, 12, 13, 10);

    test('今天、昨天、前天都记了，是 3 天', () {
      final records = [
        recordAt(DateTime(2026, 12, 13, 8)),
        recordAt(DateTime(2026, 12, 12, 20)),
        recordAt(DateTime(2026, 12, 11, 19)),
      ];
      expect(streakDays(records, now: now), 3);
    });

    test('今天还没记，从昨天开始数', () {
      final records = [
        recordAt(DateTime(2026, 12, 12, 20)),
        recordAt(DateTime(2026, 12, 11, 19)),
      ];
      expect(streakDays(records, now: now), 2);
    });

    test('中间断了一天，只算最近的一段', () {
      final records = [
        recordAt(DateTime(2026, 12, 13, 8)),
        recordAt(DateTime(2026, 12, 11, 19)),
      ];
      expect(streakDays(records, now: now), 1);
    });

    test('完全没有记录时是 0', () {
      expect(streakDays(const [], now: now), 0);
    });
  });

  group('存钱率', () {
    test('收入 100 支出 70，存钱率 30%', () {
      expect(savingsRate(100, 70), closeTo(0.3, 0.0001));
    });

    test('收入为 0 时返回 0，不会除零', () {
      expect(savingsRate(0, 20), 0);
    });
  });

  group('数据模型', () {
    test('一笔记录可以完整地存取', () {
      final time = DateTime(2026, 12, 13, 9, 30);
      final record = MoneyRecord(
        id: 'r-1',
        type: RecordType.income,
        amount: 50,
        category: '家务奖励',
        note: '扫地',
        createdAt: time,
      );
      final copy = MoneyRecord.fromMap(record.toMap());
      expect(copy.id, 'r-1');
      expect(copy.type, RecordType.income);
      expect(copy.amount, 50);
      expect(copy.category, '家务奖励');
      expect(copy.note, '扫地');
      expect(copy.createdAt, time);
    });

    test('目标进度被限制在 0 到 1，剩余金额不会变负', () {
      final goal = SavingGoal(
        id: 'g-1',
        name: '新球鞋',
        targetAmount: 300,
        savedAmount: 180,
        createdAt: DateTime(2026, 12, 1),
      );
      expect(goal.progress, closeTo(0.6, 0.0001));
      expect(goal.remaining, 120);
      expect(goal.isCompleted, isFalse);

      final done = goal.copyWith(
        savedAmount: 320,
        completedAt: DateTime(2026, 12, 13),
      );
      expect(done.progress, 1);
      expect(done.remaining, 0);
      expect(done.isCompleted, isTrue);
    });

    test('设置里的金额会被限制在合理范围', () {
      final settings = AppSettings.fromMap({
        'weeklyBudget': -5,
        'largeExpenseThreshold': 9999999,
      });
      expect(settings.weeklyBudget, 1);
      expect(settings.largeExpenseThreshold, 100000);
    });

    test('冷静清单条目能算出剩余天数和到期状态', () {
      final now = DateTime.now();
      final item = CoolingItem(
        id: 'c-1',
        name: '想买的鼠标垫',
        amount: 89,
        category: '游戏',
        note: '',
        createdAt: now,
        decideAt: now.add(const Duration(days: 3)),
      );
      expect(item.daysLeft, 3);
      expect(item.isDue, isFalse);

      final due = item.copyWith(
        decideAt: now.subtract(const Duration(minutes: 1)),
      );
      expect(due.isDue, isTrue);
      expect(due.daysLeft, 0);
    });

    test('更新地址和收手记录可以完整存取', () {
      final settings = AppSettings(
        updateUrl: '  https://github.com/example/repo/releases  ',
        urgeLog: const [100, 200],
      );
      final copy = AppSettings.fromMap(settings.toMap());
      expect(copy.updateUrl, 'https://github.com/example/repo/releases');
      expect(copy.urgeLog, [100, 200]);
    });

    test('底栏风格默认是磨砂透镜，选择可以保存，乱填会回退', () {
      expect(AppSettings.fromMap(null).dockStyle, 'lens');
      expect(dockStyleOf(null), DockStyle.lens);
      expect(dockStyleOf('not-a-style'), DockStyle.lens);

      final settings = AppSettings().copyWith(dockStyle: 'ink');
      final copy = AppSettings.fromMap(settings.toMap());
      expect(copy.dockStyle, 'ink');
      expect(dockStyleOf(copy.dockStyle), DockStyle.ink);
      expect(DockStyle.values.length, 10);
    });
  });

  group('每周战绩', () {
    test('没有记录时是 —', () {
      expect(weeklyGrade(recordDays: 0, savingsRate: 0, snackRatio: 0), '—');
    });

    test('出勤和存钱率都达标是 S', () {
      expect(
        weeklyGrade(recordDays: 5, savingsRate: 0.5, snackRatio: 0.8),
        'S',
      );
    });

    test('存钱率高但出勤差一点是 A', () {
      expect(
        weeklyGrade(recordDays: 4, savingsRate: 0.3, snackRatio: 1.2),
        'A',
      );
    });

    test('存钱率一般时按档位给 B / C', () {
      expect(weeklyGrade(recordDays: 3, savingsRate: 0.15, snackRatio: 2), 'B');
      expect(weeklyGrade(recordDays: 3, savingsRate: 0.05, snackRatio: 2), 'C');
    });
  });
}
