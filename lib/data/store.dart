import 'dart:math';

import 'package:flutter/foundation.dart';
import 'package:hive/hive.dart';

import '../core/logic.dart';
import 'models.dart';

/// 存钱目标存入后的结果，页面靠它决定要不要弹完成提示。
class GoalDepositOutcome {
  const GoalDepositOutcome(this.goal, this.deposited, this.justCompleted);

  final SavingGoal goal;
  final double deposited;
  final bool justCompleted;
}

/// 本地账本：所有数据都在 Hive 的 boxes 里，不上传、不联网。
class AppStore extends ChangeNotifier {
  AppStore._(this._records, this._goals, this._settings, this._photos);

  final Box<dynamic> _records;
  final Box<dynamic> _goals;
  final Box<dynamic> _settings;
  final Box<dynamic> _photos;

  static Future<AppStore> open() async {
    return AppStore._(
      await Hive.openBox<dynamic>('records'),
      await Hive.openBox<dynamic>('goals'),
      await Hive.openBox<dynamic>('settings'),
      await Hive.openBox<dynamic>('photos'),
    );
  }

  // ---------------------------------------------------------------------------
  // 读取
  // ---------------------------------------------------------------------------

  List<MoneyRecord> get records {
    final list =
        _records.values
            .map(
              (e) => MoneyRecord.fromMap(Map<dynamic, dynamic>.from(e as Map)),
            )
            .toList()
          ..sort((a, b) => b.createdAt.compareTo(a.createdAt));
    return list;
  }

  List<SavingGoal> get goals {
    final list =
        _goals.values
            .map(
              (e) => SavingGoal.fromMap(Map<dynamic, dynamic>.from(e as Map)),
            )
            .toList()
          ..sort((a, b) => b.createdAt.compareTo(a.createdAt));
    return list;
  }

  List<SavingGoal> get activeGoals =>
      goals.where((g) => !g.isCompleted).toList();

  List<SavingGoal> get completedGoals =>
      goals.where((g) => g.isCompleted).toList();

  AppSettings get settings => _settings.get('default') is Map
      ? AppSettings.fromMap(
          Map<dynamic, dynamic>.from(_settings.get('default') as Map),
        )
      : const AppSettings();

  List<PhotoItem> get photos {
    final list =
        _photos.values
            .map((e) => PhotoItem.fromMap(Map<dynamic, dynamic>.from(e as Map)))
            .where((p) => p.base64.isNotEmpty)
            .toList()
          ..sort((a, b) => b.createdAt.compareTo(a.createdAt));
    return list;
  }

  // ---------------------------------------------------------------------------
  // 汇总
  // ---------------------------------------------------------------------------

  double get totalIncome =>
      records.where((r) => r.isIncome).fold(0.0, (s, r) => s + r.amount);

  double get totalExpense =>
      records.where((r) => !r.isIncome).fold(0.0, (s, r) => s + r.amount);

  double get reservedInGoals => activeGoals.fold(
    0.0,
    (sum, g) => sum + g.savedAmount.clamp(0.0, g.targetAmount),
  );

  /// 账本里扣掉本月支出和存钱目标预留后，剩下可自由看的余额。
  /// 数字可以是负数，页面会如实提示，不藏账。
  double get availableBalance => totalIncome - totalExpense - reservedInGoals;

  List<MoneyRecord> rangeRecords(DateTime start, DateTime endExclusive) =>
      records.where((r) => inRange(r.createdAt, start, endExclusive)).toList();

  List<MoneyRecord> get monthRecords =>
      rangeRecords(monthStart(DateTime.now()), nextMonthStart(DateTime.now()));

  double get monthIncome =>
      monthRecords.where((r) => r.isIncome).fold(0.0, (s, r) => s + r.amount);

  double get monthExpense =>
      monthRecords.where((r) => !r.isIncome).fold(0.0, (s, r) => s + r.amount);

  double get monthSavingsRate => savingsRate(monthIncome, monthExpense);

  List<MoneyRecord> get todayRecords =>
      records.where((r) => sameDay(r.createdAt, DateTime.now())).toList();

  double get todayExpense =>
      todayRecords.where((r) => !r.isIncome).fold(0.0, (s, r) => s + r.amount);

  /// 本周所选预算分类的支出。
  double get weekBudgetSpent => records
      .where(
        (r) =>
            !r.isIncome &&
            r.category == settings.budgetCategory &&
            inRange(
              r.createdAt,
              weekStart(DateTime.now()),
              weekEnd(DateTime.now()),
            ),
      )
      .fold(0.0, (s, r) => s + r.amount);

  double get weekBudgetLeft =>
      (settings.weeklyBudget - weekBudgetSpent).clamp(0.0, double.infinity);

  double get weekBudgetRatio => settings.weeklyBudget <= 0
      ? 0
      : (weekBudgetSpent / settings.weeklyBudget).clamp(0.0, 1.0);

  String get weeklyBudgetHint =>
      budgetHint(weekBudgetSpent, settings.weeklyBudget);

  int get currentStreak => streakDays(records);

  /// 首页图表数据：本月支出按分类汇总。
  Map<String, double> get monthExpenseByCategory {
    final totals = <String, double>{};
    for (final r in monthRecords.where((r) => !r.isIncome)) {
      totals[r.category] = (totals[r.category] ?? 0) + r.amount;
    }
    return totals;
  }

  // ---------------------------------------------------------------------------
  // 写入
  // ---------------------------------------------------------------------------

  Future<void> addRecord({
    required RecordType type,
    required double amount,
    required String category,
    String note = '',
    String photoBase64 = '',
    String photoName = '',
    String location = '',
  }) async {
    final now = DateTime.now();
    final record = MoneyRecord(
      id: '${now.microsecondsSinceEpoch}-${Random().nextInt(9999)}',
      type: type,
      amount: amount,
      category: category,
      note: note.trim(),
      createdAt: now,
      photoBase64: photoBase64,
      photoName: photoName,
      location: location.trim(),
    );
    await _records.put(record.id, record.toMap());
    notifyListeners();
  }

  Future<void> deleteRecord(String id) async {
    await _records.delete(id);
    notifyListeners();
  }

  Future<void> addGoal({
    required String name,
    required double targetAmount,
    String photoBase64 = '',
    String photoName = '',
  }) async {
    final now = DateTime.now();
    final goal = SavingGoal(
      id: '${now.microsecondsSinceEpoch}-${Random().nextInt(9999)}',
      name: name.trim(),
      targetAmount: targetAmount,
      savedAmount: 0,
      createdAt: now,
      photoBase64: photoBase64,
      photoName: photoName,
    );
    await _goals.put(goal.id, goal.toMap());
    notifyListeners();
  }

  /// 把“能自由用的钱”预留进目标。金额不能超过余额，也不能超过目标还差的部分。
  Future<GoalDepositOutcome?> depositToGoal(String id, double amount) async {
    final goal = goals.where((g) => g.id == id).firstOrNull;
    if (goal == null || goal.isCompleted || amount <= 0) return null;
    final available = availableBalance;
    if (amount > available + 0.001 || amount > goal.remaining + 0.001) {
      return null;
    }
    final newSaved = goal.savedAmount + amount;
    final completed = newSaved >= goal.targetAmount - 0.001;
    final updated = goal.copyWith(
      savedAmount: newSaved,
      completedAt: completed ? DateTime.now() : null,
    );
    await _goals.put(updated.id, updated.toMap());
    notifyListeners();
    return GoalDepositOutcome(updated, amount, completed);
  }

  Future<void> deleteGoal(String id) async {
    await _goals.delete(id);
    notifyListeners();
  }

  Future<void> updateSettings(AppSettings next) async {
    await _settings.put('default', next.toMap());
    notifyListeners();
  }

  // ---------------------------------------------------------------------------
  // App 相册：图片只存在本机 Hive 里，与系统相册相互独立。
  // ---------------------------------------------------------------------------

  Future<PhotoItem> addPhoto({
    required String name,
    required String base64,
  }) async {
    final now = DateTime.now();
    final item = PhotoItem(
      id: '${now.microsecondsSinceEpoch}-${Random().nextInt(9999)}',
      name: name.trim().isEmpty ? '未命名图片' : name.trim(),
      base64: base64,
      createdAt: now,
    );
    await _photos.put(item.id, item.toMap());
    notifyListeners();
    return item;
  }

  Future<void> renamePhoto(String id, String name) async {
    final old = _photos.get(id);
    if (old is! Map) return;
    final item = PhotoItem.fromMap(Map<dynamic, dynamic>.from(old));
    await _photos.put(
      id,
      PhotoItem(
        id: item.id,
        name: name.trim().isEmpty ? '未命名图片' : name.trim(),
        base64: item.base64,
        createdAt: item.createdAt,
      ).toMap(),
    );
    notifyListeners();
  }

  Future<void> deletePhoto(String id) async {
    await _photos.delete(id);
    notifyListeners();
  }

  Future<void> markWelcomeSeen() async {
    await updateSettings(settings.copyWith(hasSeenWelcome: true));
  }

  Future<void> clearAllData() async {
    await _records.clear();
    await _goals.clear();
    await _settings.clear();
    await _photos.clear();
    await _settings.put(
      'default',
      const AppSettings(hasSeenWelcome: true).toMap(),
    );
    notifyListeners();
  }

  /// 仅 Web 预览构建使用，用来展示完整界面。正式 APK 不会调用。
  Future<void> seedDemoIfEmpty() async {
    if (_records.isNotEmpty || _goals.isNotEmpty) return;
    final now = DateTime.now();
    final seed = [
      (
        RecordType.income,
        6500.0,
        '工资',
        '本月工资',
        now.subtract(const Duration(days: 9, hours: 2)),
      ),
      (
        RecordType.income,
        1200.0,
        '奖金',
        '季度奖金',
        now.subtract(const Duration(days: 8, hours: 4)),
      ),
      (
        RecordType.expense,
        32.0,
        '餐饮',
        '工作午餐',
        now.subtract(const Duration(hours: 5)),
      ),
      (
        RecordType.expense,
        46.0,
        '购物',
        '日用品',
        now.subtract(const Duration(hours: 7)),
      ),
      (
        RecordType.expense,
        18.0,
        '交通',
        '地铁',
        now.subtract(const Duration(days: 1, hours: 2)),
      ),
      (
        RecordType.expense,
        128.0,
        '购物',
        '超市采购',
        now.subtract(const Duration(days: 2, hours: 3)),
      ),
      (
        RecordType.expense,
        68.0,
        '娱乐',
        '电影票',
        now.subtract(const Duration(days: 3, hours: 4)),
      ),
      (
        RecordType.expense,
        45.0,
        '通讯',
        '话费充值',
        now.subtract(const Duration(days: 4, hours: 5)),
      ),
      (
        RecordType.expense,
        58.0,
        '餐饮',
        '朋友聚餐',
        now.subtract(const Duration(days: 5, hours: 1)),
      ),
      (
        RecordType.expense,
        26.0,
        '医疗健康',
        '药店',
        now.subtract(const Duration(days: 6, hours: 2)),
      ),
    ];
    for (final item in seed) {
      final id = '${item.$5.microsecondsSinceEpoch}-${item.$3.hashCode}';
      await _records.put(
        id,
        MoneyRecord(
          id: id,
          type: item.$1,
          amount: item.$2,
          category: item.$3,
          note: item.$4,
          createdAt: item.$5,
        ).toMap(),
      );
    }
    final active = SavingGoal(
      id: 'demo-goal-1',
      name: '旅行基金',
      targetAmount: 3000,
      savedAmount: 1200,
      createdAt: now.subtract(const Duration(days: 12)),
    );
    final done = SavingGoal(
      id: 'demo-goal-2',
      name: '新手机',
      targetAmount: 5000,
      savedAmount: 5000,
      createdAt: now.subtract(const Duration(days: 30)),
      completedAt: now.subtract(const Duration(days: 2)),
    );
    await _goals.put(active.id, active.toMap());
    await _goals.put(done.id, done.toMap());
    await _settings.put(
      'default',
      const AppSettings(hasSeenWelcome: true).toMap(),
    );
    notifyListeners();
  }
}
