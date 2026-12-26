import 'dart:math';

import 'package:flutter/foundation.dart';
import 'package:hive/hive.dart';

import '../core/format.dart';
import '../core/logic.dart';
import '../services/sound.dart';
import 'catalog.dart';
import 'models.dart';
import 'texts.dart';

/// 存钱目标存满时返回的结果，页面用它决定要不要放 ACE 动画。
class GoalDepositOutcome {
  const GoalDepositOutcome({
    required this.goal,
    required this.justCompleted,
    required this.deposited,
  });

  final SavingGoal goal;
  final bool justCompleted;
  final double deposited;
}

/// 全 App 唯一的数据仓库。
///
/// 页面只读这里的数据、只调这里的方法；Hive 的读写都收在这一层，
/// 以后想换存储方式（比如 SQLite）也只需要改这个文件。
class AppStore extends ChangeNotifier {
  AppStore._({
    required Box<dynamic> recordsBox,
    required Box<dynamic> goalsBox,
    required Box<dynamic> settingsBox,
    required Box<dynamic> coolingBox,
  }) : _recordsBox = recordsBox,
       _goalsBox = goalsBox,
       _settingsBox = settingsBox,
       _coolingBox = coolingBox;

  static const String _settingsKey = 'app';

  final Box<dynamic> _recordsBox;
  final Box<dynamic> _goalsBox;
  final Box<dynamic> _settingsBox;
  final Box<dynamic> _coolingBox;

  final List<MoneyRecord> _records = [];
  final List<SavingGoal> _goals = [];
  final List<CoolingItem> _cooling = [];
  final List<BadgeDef> _newBadges = [];

  AppSettings _settings = const AppSettings();
  bool _loaded = false;

  static Future<AppStore> open() async {
    final store = AppStore._(
      recordsBox: await Hive.openBox<dynamic>('records'),
      goalsBox: await Hive.openBox<dynamic>('goals'),
      settingsBox: await Hive.openBox<dynamic>('settings'),
      coolingBox: await Hive.openBox<dynamic>('cooling'),
    );
    store._load();
    return store;
  }

  bool get isLoaded => _loaded;
  bool get isEmpty => _records.isEmpty && _goals.isEmpty;

  List<MoneyRecord> get records => List.unmodifiable(_records);
  List<SavingGoal> get goals => List.unmodifiable(_goals);
  AppSettings get settings => _settings;

  List<SavingGoal> get activeGoals =>
      _goals.where((goal) => !goal.isCompleted).toList();
  List<SavingGoal> get completedGoals =>
      _goals.where((goal) => goal.isCompleted).toList();

  List<CoolingItem> get coolingItems {
    final items = List<CoolingItem>.from(_cooling);
    items.sort((a, b) => a.decideAt.compareTo(b.decideAt));
    return List.unmodifiable(items);
  }

  List<CoolingItem> get dueCoolingItems =>
      coolingItems.where((item) => item.isDue).toList();

  // ---------- 金额汇总 ----------

  double get totalIncome => _sum(_records.where((r) => r.isIncome));
  double get totalExpense => _sum(_records.where((r) => !r.isIncome));

  /// 存钱目标里“被预留”的钱。完成的目标自动释放，不用手动退。
  /// 最多只预留到目标金额，旧数据里多存的部分不会被无限冻结。
  double get reservedInGoals =>
      _sum(activeGoals.map((goal) => min(goal.savedAmount, goal.targetAmount)));

  /// 真正还能自由支配的钱。
  double get availableBalance => totalIncome - totalExpense - reservedInGoals;

  List<MoneyRecord> get monthRecords {
    final now = DateTime.now();
    final start = monthStart(now);
    final end = nextMonthStart(now);
    return _records
        .where((record) => inRange(record.createdAt, start, end))
        .toList();
  }

  double get monthIncome => _sum(monthRecords.where((r) => r.isIncome));
  double get monthExpense => _sum(monthRecords.where((r) => !r.isIncome));
  double get monthSavingsRate => savingsRate(monthIncome, monthExpense);

  /// 本周（周一到周日）的全部流水。
  List<MoneyRecord> get weekRecords {
    final start = weekStart(DateTime.now());
    final end = weekEnd(DateTime.now());
    return _records
        .where((record) => inRange(record.createdAt, start, end))
        .toList();
  }

  double get weekIncome => _sum(weekRecords.where((r) => r.isIncome));
  double get weekExpense => _sum(weekRecords.where((r) => !r.isIncome));
  double get weekSavings => weekIncome - weekExpense;
  double get weekSavingsRate => savingsRate(weekIncome, weekExpense);

  int get weekRecordDays =>
      weekRecords.map((r) => dayStart(r.createdAt)).toSet().length;

  /// 本周点过“收手”的次数。
  int get weekResistedUrges {
    final start = weekStart(DateTime.now()).millisecondsSinceEpoch;
    final end = weekEnd(DateTime.now()).millisecondsSinceEpoch;
    return _settings.urgeLog.where((millis) {
      if (millis < start || millis >= end) return false;
      final time = DateTime.fromMillisecondsSinceEpoch(millis);
      return inRange(
        time,
        DateTime.fromMillisecondsSinceEpoch(start),
        DateTime.fromMillisecondsSinceEpoch(end),
      );
    }).length;
  }

  /// 本周战绩：S / A / B / C，没记过账时显示 —。
  String get weekGrade => weeklyGrade(
    recordDays: weekRecordDays,
    savingsRate: weekSavingsRate,
    snackRatio: weekSnackRatio,
  );

  List<MoneyRecord> get todayRecords {
    final start = dayStart(DateTime.now());
    final end = start.add(const Duration(days: 1));
    return _records
        .where((record) => inRange(record.createdAt, start, end))
        .toList();
  }

  double get todayExpense => _sum(todayRecords.where((r) => !r.isIncome));

  /// 本周（周一到周日）零食饮品花了多少。
  double get weekSnackSpent {
    final start = weekStart(DateTime.now());
    final end = start.add(const Duration(days: 7));
    return _sum(
      _records.where(
        (record) =>
            !record.isIncome &&
            record.category == '零食饮品' &&
            inRange(record.createdAt, start, end),
      ),
    );
  }

  double get weekSnackLeft {
    final left = _settings.weeklyBudget - weekSnackSpent;
    return left > 0 ? left : 0;
  }

  double get weekSnackRatio {
    if (_settings.weeklyBudget <= 0) return 0;
    return weekSnackSpent / _settings.weeklyBudget;
  }

  /// 零食预算的温和提示，不用“超支”“警告”这种词。
  String get snackBudgetHint {
    final spent = weekSnackSpent;
    final budget = _settings.weeklyBudget;
    final left = budget - spent;
    if (spent <= 0.001) {
      return '这周零食预算 ${yuan(budget)} 还没开张';
    }
    if (left <= 0) {
      return '这周零食预算用完了 剩下几天先吃点家里的';
    }
    if (left < budget * 0.2) {
      return '零食预算只剩 ${yuan(left)} 慢一点 周末还有呢';
    }
    return '这周零食花了 ${yuan(spent)} 还剩 ${yuan(left)}';
  }

  // ---------- 连续记账 / 勋章 ----------

  int get currentStreak => streakDays(_records);

  int get goalsCompletedCount => completedGoals.length;

  int get unlockedBadgeCount => _settings.unlockedBadges.length;

  bool isBadgeUnlocked(String id) => _settings.unlockedBadges.containsKey(id);

  DateTime? badgeUnlockedAt(String id) {
    final raw = _settings.unlockedBadges[id];
    if (raw == null) return null;
    return DateTime.tryParse(raw);
  }

  double badgeProgress(String id) {
    switch (id) {
      case 'first_record':
        return _records.isEmpty ? 0 : 1;
      case 'streak_7':
        return (currentStreak / 7).clamp(0.0, 1.0);
      case 'first_goal':
        return (goalsCompletedCount / 1).clamp(0.0, 1.0);
      case 'saver_20':
        if (monthIncome <= 0) return 0;
        return (monthSavingsRate / 0.2).clamp(0.0, 1.0);
      case 'three_goals':
        return (_goals.length / 3).clamp(0.0, 1.0);
      case 'three_completed':
        return (goalsCompletedCount / 3).clamp(0.0, 1.0);
      default:
        return 0;
    }
  }

  String badgeProgressLabel(String id) {
    switch (id) {
      case 'first_record':
        return _records.isEmpty ? '还差第一笔' : '已经写下第一笔';
      case 'streak_7':
        return '连续 $currentStreak / 7 天';
      case 'first_goal':
        return '已完成 $goalsCompletedCount / 1 个';
      case 'saver_20':
        final rate = monthIncome <= 0 ? 0 : (monthSavingsRate * 100).round();
        return '本月存钱率 $rate% / 20%';
      case 'three_goals':
        return '已立 ${_goals.length} / 3 个';
      case 'three_completed':
        return '已完成 $goalsCompletedCount / 3 个';
      default:
        return '';
    }
  }

  /// 取走刚刚解锁、还没给用户看过的勋章。
  List<BadgeDef> takeNewBadges() {
    if (_newBadges.isEmpty) return const [];
    final badges = List<BadgeDef>.unmodifiable(_newBadges);
    _newBadges.clear();
    return badges;
  }

  // ---------- 提示文案 ----------

  bool get showTips => _settings.showTips;

  bool isLargeExpense(double amount) =>
      amount >= _settings.largeExpenseThreshold;

  /// 每次冷启动随机一句；会话内保持不变，避免一刷新就换一句。
  final String _openingTip = randomLaunchTip();
  String get openingTip => _openingTip;

  String get todayTip {
    final now = DateTime.now();
    final index = DateTime(
      now.year,
      now.month,
      now.day,
    ).difference(DateTime(2026)).inDays;
    return tipForDay(index, launchTips);
  }

  String largeExpenseMessage(double amount) => largeExpenseLine(amount);

  // ---------- 写入 ----------

  Future<MoneyRecord> addRecord({
    required RecordType type,
    required double amount,
    required String category,
    String note = '',
    DateTime? createdAt,
  }) async {
    if (!amount.isFinite || amount <= 0) {
      throw ArgumentError('金额要大于 0');
    }
    final valid = categoriesFor(type).any((item) => item.name == category);
    final record = MoneyRecord(
      id: _newId('r'),
      type: type,
      amount: amount,
      category: valid ? category : '其他',
      note: note.trim(),
      createdAt: createdAt ?? DateTime.now(),
    );
    await _recordsBox.put(record.id, record.toMap());
    _records.add(record);
    _sortRecords();
    await _afterMutation();
    return record;
  }

  Future<void> deleteRecord(String id) async {
    await _recordsBox.delete(id);
    _records.removeWhere((record) => record.id == id);
    await _afterMutation();
  }

  Future<SavingGoal> addGoal({
    required String name,
    required double targetAmount,
  }) async {
    final trimmed = name.trim();
    if (trimmed.isEmpty) throw ArgumentError('给目标起个名字吧');
    if (!targetAmount.isFinite || targetAmount <= 0) {
      throw ArgumentError('目标金额要大于 0');
    }
    final goal = SavingGoal(
      id: _newId('g'),
      name: trimmed,
      targetAmount: targetAmount,
      savedAmount: 0,
      createdAt: DateTime.now(),
    );
    await _goalsBox.put(goal.id, goal.toMap());
    _goals.add(goal);
    _sortGoals();
    await _afterMutation();
    return goal;
  }

  /// 往目标里存钱。可存的钱不够、目标不存在或已完成时返回 null。
  Future<GoalDepositOutcome?> depositToGoal(
    String goalId,
    double amount,
  ) async {
    if (!amount.isFinite || amount <= 0) return null;
    final index = _goals.indexWhere((goal) => goal.id == goalId);
    if (index < 0) return null;
    final goal = _goals[index];
    if (goal.isCompleted) return null;
    if (amount > availableBalance + 0.001) return null;
    if (amount > goal.remaining + 0.001) return null;

    final nextSaved = goal.savedAmount + amount;
    final justCompleted = nextSaved + 0.001 >= goal.targetAmount;
    final updated = goal.copyWith(
      savedAmount: nextSaved,
      completedAt: justCompleted ? DateTime.now() : null,
    );
    await _goalsBox.put(goal.id, updated.toMap());
    _goals[index] = updated;
    _sortGoals();
    await _evaluateBadges(queue: true);
    notifyListeners();
    return GoalDepositOutcome(
      goal: updated,
      justCompleted: justCompleted,
      deposited: amount,
    );
  }

  /// 在大额提醒里点“收手”时记一笔，周末会显示拦下了几次冲动。
  Future<void> recordResistedUrge({DateTime? now}) async {
    final time = now ?? DateTime.now();
    final cutoff = time
        .subtract(const Duration(days: 180))
        .millisecondsSinceEpoch;
    final log = _settings.urgeLog.where((millis) => millis >= cutoff).toList()
      ..add(time.millisecondsSinceEpoch);
    _settings = _settings.copyWith(urgeLog: List.unmodifiable(log));
    await _saveSettings();
    notifyListeners();
  }

  Future<CoolingItem?> addCoolingItem({
    required String name,
    required double amount,
    String category = '其他',
    String note = '',
    int days = 3,
  }) async {
    final trimmed = name.trim();
    if (trimmed.isEmpty || !amount.isFinite || amount <= 0) return null;
    final now = DateTime.now();
    final item = CoolingItem(
      id: _newId('c'),
      name: trimmed,
      amount: amount,
      category: category,
      note: note.trim(),
      createdAt: now,
      decideAt: now.add(Duration(days: days.clamp(1, 30))),
    );
    await _coolingBox.put(item.id, item.toMap());
    _cooling.add(item);
    notifyListeners();
    return item;
  }

  Future<bool> postponeCoolingItem(String id, {int days = 3}) async {
    final index = _cooling.indexWhere((item) => item.id == id);
    if (index < 0) return false;
    final updated = _cooling[index].copyWith(
      decideAt: DateTime.now().add(Duration(days: days.clamp(1, 30))),
    );
    await _coolingBox.put(id, updated.toMap());
    _cooling[index] = updated;
    notifyListeners();
    return true;
  }

  Future<bool> letGoCoolingItem(String id) async {
    final index = _cooling.indexWhere((item) => item.id == id);
    if (index < 0) return false;
    await _coolingBox.delete(id);
    _cooling.removeAt(index);
    await recordResistedUrge();
    return true;
  }

  /// 冷静期结束后仍然决定买：记成支出，并从清单移除。
  Future<bool> purchaseCoolingItem(String id) async {
    final index = _cooling.indexWhere((item) => item.id == id);
    if (index < 0) return false;
    final item = _cooling[index];
    await addRecord(
      type: RecordType.expense,
      amount: item.amount,
      category: item.category,
      note: item.note.isEmpty ? item.name : item.note,
    );
    await _coolingBox.delete(id);
    _cooling.removeAt(index);
    notifyListeners();
    return true;
  }

  Future<bool> deleteGoal(String goalId) async {
    final index = _goals.indexWhere((goal) => goal.id == goalId);
    if (index < 0) return false;
    await _goalsBox.delete(goalId);
    _goals.removeAt(index);
    notifyListeners();
    return true;
  }

  Future<void> updateSettings(AppSettings next) async {
    _settings = next.copyWith(
      weeklyBudget: next.weeklyBudget.clamp(1, 100000).toDouble(),
      largeExpenseThreshold: next.largeExpenseThreshold
          .clamp(1, 100000)
          .toDouble(),
    );
    AppSounds.enabled = _settings.soundEnabled;
    await _saveSettings();
    notifyListeners();
  }

  Future<void> markWelcomeSeen() async {
    if (_settings.hasSeenWelcome) return;
    await updateSettings(_settings.copyWith(hasSeenWelcome: true));
  }

  Future<void> clearAllData() async {
    await _recordsBox.clear();
    await _goalsBox.clear();
    await _coolingBox.clear();
    _records.clear();
    _goals.clear();
    _cooling.clear();
    _newBadges.clear();
    _settings = AppSettings(
      hasSeenWelcome: true,
      soundEnabled: _settings.soundEnabled,
      dockStyle: _settings.dockStyle,
      updateUrl: _settings.updateUrl,
    );
    await _saveSettings();
    notifyListeners();
  }

  // ---------- Hive 读写 ----------

  void _load() {
    for (final value in _recordsBox.values) {
      final map = _asMap(value);
      if (map == null) continue;
      try {
        final record = MoneyRecord.fromMap(map);
        if (record.amount > 0) _records.add(record);
      } catch (_) {
        // 单条坏数据不该让整个 App 起不来，跳过就行。
      }
    }
    for (final value in _goalsBox.values) {
      final map = _asMap(value);
      if (map == null) continue;
      try {
        _goals.add(SavingGoal.fromMap(map));
      } catch (_) {
        // 同上。
      }
    }
    for (final value in _coolingBox.values) {
      final map = _asMap(value);
      if (map == null) continue;
      try {
        _cooling.add(CoolingItem.fromMap(map));
      } catch (_) {
        // 单条坏数据跳过。
      }
    }
    _sortRecords();
    _sortGoals();
    _settings = AppSettings.fromMap(_asMap(_settingsBox.get(_settingsKey)));
    AppSounds.enabled = _settings.soundEnabled;
    _loaded = true;
  }

  Future<void> _saveSettings() =>
      _settingsBox.put(_settingsKey, _settings.toMap());

  Future<void> _afterMutation() async {
    await _evaluateBadges(queue: true);
    notifyListeners();
  }

  Future<void> _evaluateBadges({required bool queue}) async {
    final unlocked = Map<String, String>.from(_settings.unlockedBadges);
    var changed = false;
    for (final badge in badgeDefs) {
      if (unlocked.containsKey(badge.id)) continue;
      if (!_badgeAchieved(badge.id)) continue;
      unlocked[badge.id] = DateTime.now().toIso8601String();
      changed = true;
      if (queue) _newBadges.add(badge);
    }
    if (!changed) return;
    _settings = _settings.copyWith(unlockedBadges: Map.unmodifiable(unlocked));
    await _saveSettings();
  }

  bool _badgeAchieved(String id) {
    switch (id) {
      case 'first_record':
        return _records.isNotEmpty;
      case 'streak_7':
        return currentStreak >= 7;
      case 'first_goal':
        return goalsCompletedCount >= 1;
      case 'saver_20':
        return monthIncome > 0 && monthSavingsRate >= 0.2;
      case 'three_goals':
        return _goals.length >= 3;
      case 'three_completed':
        return goalsCompletedCount >= 3;
      default:
        return false;
    }
  }

  static Map<dynamic, dynamic>? _asMap(dynamic value) {
    if (value is Map) return value;
    return null;
  }

  static double _sum(Iterable<Object?> values) {
    var total = 0.0;
    for (final value in values) {
      if (value is MoneyRecord) total += value.amount;
      if (value is num) total += value.toDouble();
    }
    return total;
  }

  void _sortRecords() {
    _records.sort((a, b) {
      final byTime = b.createdAt.compareTo(a.createdAt);
      return byTime != 0 ? byTime : b.id.compareTo(a.id);
    });
  }

  void _sortGoals() {
    _goals.sort((a, b) {
      if (a.isCompleted != b.isCompleted) return a.isCompleted ? 1 : -1;
      if (a.isCompleted && b.isCompleted) {
        return b.completedAt!.compareTo(a.completedAt!);
      }
      return b.createdAt.compareTo(a.createdAt);
    });
  }

  String _newId(String prefix) =>
      '$prefix-${DateTime.now().microsecondsSinceEpoch}-${Random().nextInt(1000)}';

  // ---------- 演示数据（只在 Web 预览构建里开启） ----------

  Future<void> seedDemoIfEmpty() async {
    if (_records.isNotEmpty || _goals.isNotEmpty) return;
    final now = DateTime.now();
    var counter = 0;

    DateTime at(int daysAgo, int hour, int minute) {
      final base = now.subtract(Duration(days: daysAgo));
      return DateTime(base.year, base.month, base.day, hour, minute);
    }

    Future<void> addDemo(
      RecordType type,
      double amount,
      String category,
      String note,
      DateTime when,
    ) async {
      counter++;
      final record = MoneyRecord(
        id: 'demo-$counter',
        type: type,
        amount: amount,
        category: category,
        note: note,
        createdAt: when,
      );
      await _recordsBox.put(record.id, record.toMap());
      _records.add(record);
    }

    await addDemo(RecordType.expense, 8, '零食饮品', '课间买了一瓶饮料', at(0, 15, 20));
    await addDemo(RecordType.expense, 12, '文具', '两支黑笔和一本笔记本', at(0, 9, 5));
    await addDemo(RecordType.expense, 6, '零食饮品', '放学路上', at(1, 17, 40));
    await addDemo(RecordType.expense, 45, '游戏', '月卡', at(2, 20, 10));
    await addDemo(RecordType.expense, 32, '书本资料', '数学练习册', at(3, 16, 35));
    await addDemo(RecordType.expense, 9, '零食饮品', '和同学分着吃', at(4, 12, 15));
    await addDemo(RecordType.expense, 4, '交通', '公交车', at(5, 7, 30));
    await addDemo(RecordType.income, 50, '家务奖励', '周末大扫除', at(6, 18, 0));
    await addDemo(RecordType.expense, 25, '礼物', '同学生日', at(7, 19, 20));
    await addDemo(RecordType.expense, 5, '零食饮品', '小卖部', at(8, 16, 50));
    await addDemo(RecordType.income, 500, '零花钱', '这个月的零花钱', at(8, 8, 0));
    await addDemo(RecordType.income, 200, '压岁钱红包', '存进小金库', at(9, 10, 0));
    await addDemo(RecordType.expense, 3, '其他', '临时买了个本子', at(9, 14, 30));

    final shoe = SavingGoal(
      id: 'demo-goal-1',
      name: '新球鞋',
      targetAmount: 300,
      savedAmount: 180,
      createdAt: at(20, 10, 0),
    );
    final keyboard = SavingGoal(
      id: 'demo-goal-2',
      name: '机械键盘',
      targetAmount: 500,
      savedAmount: 500,
      createdAt: at(30, 10, 0),
      completedAt: at(2, 20, 0),
    );
    final scarf = SavingGoal(
      id: 'demo-goal-3',
      name: '给妈妈买围巾',
      targetAmount: 120,
      savedAmount: 60,
      createdAt: at(10, 10, 0),
    );
    for (final goal in [shoe, keyboard, scarf]) {
      await _goalsBox.put(goal.id, goal.toMap());
      _goals.add(goal);
    }

    // 演示用的冷静清单，让 Web 预览能看到完整界面。
    final cooling = [
      CoolingItem(
        id: 'demo-cooling-1',
        name: '想买的鼠标垫',
        amount: 89,
        category: '游戏',
        note: '看到限定款，先放三天',
        createdAt: at(0, 11, 0),
        decideAt: now.add(const Duration(days: 2)),
      ),
      CoolingItem(
        id: 'demo-cooling-2',
        name: '新出的游戏皮肤',
        amount: 68,
        category: '游戏',
        note: '队友都在用，但我不缺',
        createdAt: at(0, 12, 0),
        decideAt: now.add(const Duration(days: 3)),
      ),
    ];
    for (final item in cooling) {
      await _coolingBox.put(item.id, item.toMap());
      _cooling.add(item);
    }

    _settings = _settings.copyWith(
      hasSeenWelcome: true,
      urgeLog: [
        now.subtract(const Duration(days: 1)).millisecondsSinceEpoch,
        now.subtract(const Duration(days: 2)).millisecondsSinceEpoch,
        now.subtract(const Duration(days: 4)).millisecondsSinceEpoch,
      ],
    );
    await _saveSettings();
    _sortRecords();
    _sortGoals();
    await _evaluateBadges(queue: false);
    notifyListeners();
  }
}
