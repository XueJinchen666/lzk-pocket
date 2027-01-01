import 'package:flutter_test/flutter_test.dart';
import 'package:pocket/core/format.dart';
import 'package:pocket/core/logic.dart';
import 'package:pocket/data/models.dart';
import 'package:pocket/services/receipt_parser.dart';
import 'package:pocket/services/security.dart';
import 'package:pocket/services/update_models.dart';

MoneyRecord recordAt(DateTime time, {double amount = 10}) => MoneyRecord(
  id: 'test-${time.microsecondsSinceEpoch}',
  type: RecordType.expense,
  amount: amount,
  category: '餐饮',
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

    test('日期标签', () {
      final now = DateTime(2026, 12, 13, 10);
      expect(dateLabel(DateTime(2026, 12, 13), now: now), '今天');
      expect(dateLabel(DateTime(2026, 12, 12), now: now), '昨天');
      expect(dateLabel(DateTime(2026, 12, 11), now: now), '12月11日 周五');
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
        category: '兼职',
        note: '整理书架',
        createdAt: time,
      );
      final copy = MoneyRecord.fromMap(record.toMap());
      expect(copy.id, 'r-1');
      expect(copy.type, RecordType.income);
      expect(copy.amount, 50);
      expect(copy.category, '兼职');
      expect(copy.note, '整理书架');
      expect(copy.createdAt, time);
      expect(copy.isIncome, isTrue);
    });

    test('目标进度被限制在 0 到 1，剩余金额不会变负', () {
      final goal = SavingGoal(
        id: 'g-1',
        name: '新耳机',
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
      final capped = AppSettings.fromMap({'weeklyBudget': 999999});
      expect(capped.weeklyBudget, 10000);
    });

    test('设置可以完整存取，预算分类默认是餐饮', () {
      final settings = AppSettings(
        updateUrl: '  https://github.com/example/repo/releases  ',
        weeklyBudget: 120,
        budgetCategory: '交通',
      );
      final copy = AppSettings.fromMap(settings.toMap());
      expect(copy.updateUrl, 'https://github.com/example/repo/releases');
      expect(copy.weeklyBudget, 120);
      expect(copy.budgetCategory, '交通');
      expect(AppSettings.fromMap(const {}).budgetCategory, '餐饮');
      expect(AppSettings.fromMap(const {}).autoCheckUpdate, isTrue);
      expect(AppSettings.fromMap(const {}).displayName, isEmpty);
      final profile = settings.copyWith(
        displayName: '小周',
        avatarBase64: 'aGVsbG8=',
        autoCheckUpdate: false,
      );
      final restored = AppSettings.fromMap(profile.toMap());
      expect(restored.displayName, '小周');
      expect(restored.avatarBase64, 'aGVsbG8=');
      expect(restored.autoCheckUpdate, isFalse);
    });

    test('旧版本遗留的底栏字段不会影响读取', () {
      final settings = AppSettings.fromMap({
        'dockStyle': 'lens',
        'weeklyBudget': 80,
      });
      expect(settings.weeklyBudget, 80);
      final copy = AppSettings.fromMap(settings.toMap());
      expect(copy.weeklyBudget, 80);
    });
  });

  group('预算提示', () {
    test('不同花销比例给不同提示', () {
      expect(budgetHint(0, 30), contains('还没动'));
      expect(budgetHint(10, 30), contains('还好'));
      expect(budgetHint(25, 30), contains('不远'));
      expect(budgetHint(30, 30), contains('刚好用完'));
      expect(budgetHint(40, 30), contains('超了一点'));
      expect(budgetHint(10, 0), '');
    });
  });

  group('版本与更新', () {
    test('版本号比较', () {
      expect(compareVersions('v1.10.0', '1.9.9'), greaterThan(0));
      expect(compareVersions('1.2.0+3', '1.2.0'), 0);
      expect(compareVersions('1.2.0-beta', '1.2.0'), 0);
      expect(compareVersions('1.2.0', '1.2.1'), lessThan(0));
    });

    test('GitHub 仓库地址解析', () {
      expect(parseGithubRepo('owner/repo'), 'owner/repo');
      expect(parseGithubRepo('https://github.com/owner/repo'), 'owner/repo');
      expect(
        parseGithubRepo('https://github.com/owner/repo/releases/latest'),
        'owner/repo',
      );
      expect(parseGithubRepo('github.com/owner/repo.git'), 'owner/repo');
      expect(parseGithubRepo('https://example.com/owner/repo'), isNull);
      expect(parseGithubRepo('not a repo'), isNull);
    });

    test('下载源只在有 SHA-256 时加镜像', () {
      const url = 'https://github.com/owner/repo/releases/download/v1/app.apk';
      expect(buildDownloadSources(url).length, 1);
      expect(buildDownloadSources(url, sha256: 'abc').length, 1);
      expect(
        buildDownloadSources(url, sha256: 'a' * 64).length,
        githubMirrorPrefixes.length + 1,
      );
    });

    test('Release 构建号解析', () {
      expect(parseBuildNumber('更新说明\n<!-- xiaojinku-build: 12 -->'), 12);
      expect(cleanReleaseNotes('更新说明\n<!-- xiaojinku-build: 12 -->'), '更新说明');
      expect(parseBuildNumber('普通说明'), 0);
    });
  });

  group('密码与账单识别', () {
    test('密码只保存哈希，旧密码校验正确', () {
      final hash = hashPassword('1234');
      expect(hash, isNot('1234'));
      expect(hash.length, 64);
      expect(verifyPassword('1234', hash), isTrue);
      expect(verifyPassword('1235', hash), isFalse);
      expect(verifyPassword('1234', ''), isFalse);
    });

    test('新密码长度和首尾空格校验', () {
      expect(validateNewPassword('123'), isNotNull);
      expect(validateNewPassword(' 1234'), isNotNull);
      expect(validateNewPassword('1234'), isNull);
      expect(validateNewPassword('1234567890123'), isNotNull);
    });

    test('从购物小票里提取实付金额和店名', () {
      const raw = '好邻居便利店\n矿泉水 2.00\n面包 8.50\n合计 10.50\n实付 ¥10.50';
      final result = parseReceipt(raw);
      expect(result.amount, 10.50);
      expect(result.note, contains('便利店'));
    });

    test('没有关键字时取带小数的最大金额', () {
      final result = parseReceipt('咖啡 18.00\n蛋糕 25.50\n数量 2');
      expect(result.amount, 25.50);
    });

    test('新增功能的设置默认关闭，OCR 默认开启', () {
      const settings = AppSettings();
      expect(settings.receiptScanEnabled, isTrue);
      expect(settings.enableMap, isFalse);
      expect(settings.enableExcel, isFalse);
      expect(settings.enablePdf, isFalse);
      expect(settings.enableTheme, isFalse);
      expect(settings.enableFont, isFalse);
      expect(settings.fontScale, 1.0);
      expect(settings.fontFamily, 'system');
    });
  });
}
