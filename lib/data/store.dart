import 'dart:math';

import 'package:flutter/material.dart';
import 'package:hive/hive.dart';

import '../core/logic.dart';
import '../core/theme.dart';
import 'catalog.dart';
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
  AppStore._(
    this._records,
    this._goals,
    this._settings,
    this._photos,
    this._books,
    this._categories,
    this._recurring,
    this._trash,
  );

  final Box<dynamic> _records;
  final Box<dynamic> _goals;
  final Box<dynamic> _settings;
  final Box<dynamic> _photos;
  final Box<dynamic> _books;
  final Box<dynamic> _categories;
  final Box<dynamic> _recurring;
  final Box<dynamic> _trash;

  static Future<AppStore> open() async {
    final store = AppStore._(
      await Hive.openBox<dynamic>('records'),
      await Hive.openBox<dynamic>('goals'),
      await Hive.openBox<dynamic>('settings'),
      await Hive.openBox<dynamic>('photos'),
      await Hive.openBox<dynamic>('books'),
      await Hive.openBox<dynamic>('categories'),
      await Hive.openBox<dynamic>('recurring'),
      await Hive.openBox<dynamic>('trash'),
    );
    await store._migrate();
    return store;
  }

  /// 从旧版本升级：给没有 bookId 的记录/目标补上默认账本，并确保默认账本存在。
  Future<void> _migrate() async {
    if (_books.isEmpty) {
      await _books.put(
        'default',
        LedgerBook(
          id: 'default',
          name: '默认账本',
          createdAt: DateTime.now(),
        ).toMap(),
      );
    }
    for (final key in _records.keys.toList()) {
      final raw = _records.get(key);
      if (raw is Map && raw['bookId'] == null) {
        final map = Map<dynamic, dynamic>.from(raw)..['bookId'] = 'default';
        await _records.put(key, map);
      }
    }
    for (final key in _goals.keys.toList()) {
      final raw = _goals.get(key);
      if (raw is Map && raw['bookId'] == null) {
        final map = Map<dynamic, dynamic>.from(raw)..['bookId'] = 'default';
        await _goals.put(key, map);
      }
    }
    await _purgeTrash();
  }

  String get _currentBookId {
    final id = settings.currentBookId;
    return _books.containsKey(id) ? id : 'default';
  }

  // ---------------------------------------------------------------------------
  // 读取
  // ---------------------------------------------------------------------------

  List<MoneyRecord> get records {
    final book = _currentBookId;
    final list =
        _records.values
            .map(
              (e) => MoneyRecord.fromMap(Map<dynamic, dynamic>.from(e as Map)),
            )
            .where((r) => r.bookId == book)
            .toList()
          ..sort((a, b) => b.createdAt.compareTo(a.createdAt));
    return list;
  }

  List<SavingGoal> get goals {
    final book = _currentBookId;
    final list =
        _goals.values
            .map(
              (e) => SavingGoal.fromMap(Map<dynamic, dynamic>.from(e as Map)),
            )
            .where((g) => g.bookId == book)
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

  List<LedgerBook> get books {
    final list = _books.values
        .map((e) => LedgerBook.fromMap(Map<dynamic, dynamic>.from(e as Map)))
        .toList()
      ..sort((a, b) => a.createdAt.compareTo(b.createdAt));
    return list;
  }

  String get currentBookName => books
      .firstWhere(
        (b) => b.id == _currentBookId,
        orElse: () => LedgerBook(
          id: 'default',
          name: '默认账本',
          createdAt: DateTime.now(),
        ),
      )
      .name;

  List<CustomCategory> get customCategories {
    final list = _categories.values
        .map(
          (e) => CustomCategory.fromMap(
            Map<dynamic, dynamic>.from(e as Map),
          ),
        )
        .toList()
      ..sort((a, b) => a.createdAt.compareTo(b.createdAt));
    return list;
  }

  List<SpendCategory> categoriesForType(RecordType type) {
    final base = List<SpendCategory>.from(categoriesFor(type));
    for (final c in customCategories.where((c) => c.type == type)) {
      base.add(
        SpendCategory(
          c.name,
          type == RecordType.income
              ? Icons.savings_outlined
              : Icons.label_outline_rounded,
          AppColors.grey,
          AppColors.greySoft,
        ),
      );
    }
    return base;
  }

  List<RecurringRule> get recurringRules {
    final list = _recurring.values
        .map((e) => RecurringRule.fromMap(Map<dynamic, dynamic>.from(e as Map)))
        .where((r) => r.bookId == _currentBookId)
        .toList()
      ..sort((a, b) => a.nextRunAt.compareTo(b.nextRunAt));
    return list;
  }

  /// 最近删除：只显示当前账本里 30 天内删掉的记录。
  List<TrashRecord> get trashRecords {
    final book = _currentBookId;
    final list =
        _trash.values
            .map(
              (e) => TrashRecord.fromMap(
                Map<dynamic, dynamic>.from(e as Map),
              ),
            )
            .where((t) => t.record.bookId == book)
            .toList()
          ..sort((a, b) => b.deletedAt.compareTo(a.deletedAt));
    return list;
  }

  /// 按日期汇总当前账本的收支，供原生每日通知读取（日期格式 yyyy-MM-dd）。
  Map<String, Map<String, double>> get dailyTotals {
    final result = <String, Map<String, double>>{};
    String key(DateTime date) =>
        '${date.year.toString().padLeft(4, '0')}-'
        '${date.month.toString().padLeft(2, '0')}-'
        '${date.day.toString().padLeft(2, '0')}';
    for (final r in records) {
      final day = result.putIfAbsent(
        key(r.createdAt),
        () => {'income': 0.0, 'expense': 0.0},
      );
      day[r.isIncome ? 'income' : 'expense'] =
          (day[r.isIncome ? 'income' : 'expense'] ?? 0) + r.amount;
    }
    return result;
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

  Future<MoneyRecord> addRecord({
    required RecordType type,
    required double amount,
    required String category,
    String note = '',
    String photoBase64 = '',
    String photoName = '',
    String location = '',
    String? bookId,
    DateTime? createdAt,
  }) async {
    final now = createdAt ?? DateTime.now();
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
      bookId: bookId ?? _currentBookId,
    );
    await _records.put(record.id, record.toMap());
    notifyListeners();
    return record;
  }

  /// 删除先放进「最近删除」，30 天内可以恢复。
  Future<void> deleteRecord(String id) async {
    final raw = _records.get(id);
    if (raw is Map) {
      final trash = Map<String, dynamic>.from(
        Map<dynamic, dynamic>.from(raw),
      )..['deletedAt'] = DateTime.now().toIso8601String();
      await _trash.put(id, trash);
    }
    await _records.delete(id);
    notifyListeners();
  }

  Future<bool> restoreRecord(String id) async {
    final raw = _trash.get(id);
    if (raw is! Map) return false;
    final trash = TrashRecord.fromMap(Map<dynamic, dynamic>.from(raw));
    await _records.put(id, trash.record.toMap());
    await _trash.delete(id);
    notifyListeners();
    return true;
  }

  Future<void> deleteForever(String id) async {
    await _trash.delete(id);
    notifyListeners();
  }

  Future<void> emptyTrash() async {
    final ids = _trash.keys.toList();
    await _trash.clear();
    if (ids.isNotEmpty) notifyListeners();
  }

  Future<void> _purgeTrash() async {
    final now = DateTime.now();
    for (final key in _trash.keys.toList()) {
      final raw = _trash.get(key);
      if (raw is! Map) {
        await _trash.delete(key);
        continue;
      }
      final trash = TrashRecord.fromMap(Map<dynamic, dynamic>.from(raw));
      if (now.difference(trash.deletedAt).inDays >= TrashRecord.keepDays) {
        await _trash.delete(key);
      }
    }
  }

  Future<void> addGoal({
    required String name,
    required double targetAmount,
    String photoBase64 = '',
    String photoName = '',
    String? bookId,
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
      bookId: bookId ?? _currentBookId,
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

  // ---------------------------------------------------------------------------
  // 多账本
  // ---------------------------------------------------------------------------

  Future<void> addBook(String name) async {
    final clean = name.trim();
    if (clean.isEmpty) return;
    final now = DateTime.now();
    final book = LedgerBook(
      id: '${now.microsecondsSinceEpoch}-${Random().nextInt(9999)}',
      name: clean,
      createdAt: now,
    );
    await _books.put(book.id, book.toMap());
    await updateSettings(settings.copyWith(currentBookId: book.id));
  }

  Future<void> renameBook(String id, String name) async {
    final current = _books.get(id);
    final clean = name.trim();
    if (current is! Map || clean.isEmpty) return;
    final old = LedgerBook.fromMap(Map<dynamic, dynamic>.from(current));
    await _books.put(
      id,
      LedgerBook(id: old.id, name: clean, createdAt: old.createdAt).toMap(),
    );
    notifyListeners();
  }

  Future<void> switchBook(String id) async {
    if (!_books.containsKey(id) || id == _currentBookId) return;
    await updateSettings(settings.copyWith(currentBookId: id));
  }

  Future<bool> deleteBook(String id) async {
    if (id == 'default' || _books.length <= 1) return false;
    for (final key in _records.keys.toList()) {
      final raw = _records.get(key);
      if (raw is Map &&
          (raw['bookId']?.toString() ?? 'default') == id) {
        await _records.delete(key);
      }
    }
    for (final key in _goals.keys.toList()) {
      final raw = _goals.get(key);
      if (raw is Map &&
          (raw['bookId']?.toString() ?? 'default') == id) {
        await _goals.delete(key);
      }
    }
    for (final key in _recurring.keys.toList()) {
      final raw = _recurring.get(key);
      if (raw is Map &&
          (raw['bookId']?.toString() ?? 'default') == id) {
        await _recurring.delete(key);
      }
    }
    for (final key in _trash.keys.toList()) {
      final raw = _trash.get(key);
      if (raw is Map &&
          (raw['bookId']?.toString() ?? 'default') == id) {
        await _trash.delete(key);
      }
    }
    await _books.delete(id);
    if (_currentBookId == id) {
      await updateSettings(settings.copyWith(currentBookId: 'default'));
    } else {
      notifyListeners();
    }
    return true;
  }

  // ---------------------------------------------------------------------------
  // 自定义分类
  // ---------------------------------------------------------------------------

  Future<void> addCategory(String name, RecordType type) async {
    final clean = name.trim();
    if (clean.isEmpty) return;
    final exists = categoriesForType(type).any((c) => c.label == clean);
    if (exists) return;
    final now = DateTime.now();
    final item = CustomCategory(
      id: '${now.microsecondsSinceEpoch}-${Random().nextInt(9999)}',
      name: clean,
      type: type,
      createdAt: now,
    );
    await _categories.put(item.id, item.toMap());
    notifyListeners();
  }

  Future<void> deleteCategory(String id) async {
    await _categories.delete(id);
    notifyListeners();
  }

  // ---------------------------------------------------------------------------
  // 周期记账
  // ---------------------------------------------------------------------------

  Future<void> addRecurring({
    required RecordType type,
    required double amount,
    required String category,
    String note = '',
    required String frequency,
    required DateTime nextRunAt,
  }) async {
    final now = DateTime.now();
    final rule = RecurringRule(
      id: '${now.microsecondsSinceEpoch}-${Random().nextInt(9999)}',
      type: type,
      amount: amount,
      category: category,
      note: note.trim(),
      frequency: frequency,
      nextRunAt: nextRunAt,
      bookId: _currentBookId,
    );
    await _recurring.put(rule.id, rule.toMap());
    notifyListeners();
  }

  Future<void> toggleRecurring(String id, bool enabled) async {
    final raw = _recurring.get(id);
    if (raw is! Map) return;
    final rule = RecurringRule.fromMap(Map<dynamic, dynamic>.from(raw));
    await _recurring.put(id, rule.copyWith(enabled: enabled).toMap());
    notifyListeners();
  }

  Future<void> deleteRecurring(String id) async {
    await _recurring.delete(id);
    notifyListeners();
  }

  DateTime _advance(DateTime date, String frequency) {
    if (frequency == 'weekly') {
      return date.add(const Duration(days: 7));
    }
    var month = date.month + 1;
    var year = date.year;
    if (month > 12) {
      month = 1;
      year++;
    }
    final lastDay = DateTime(year, month + 1, 0).day;
    return DateTime(
      year,
      month,
      min(date.day, lastDay),
      date.hour,
      date.minute,
    );
  }

  /// 启动时调用：把已经到期的周期规则生成成记录，并把下次日期往后推。
  Future<int> processRecurring() async {
    final now = DateTime.now();
    var created = 0;
    for (final key in _recurring.keys.toList()) {
      final raw = _recurring.get(key);
      if (raw is! Map) continue;
      var rule = RecurringRule.fromMap(Map<dynamic, dynamic>.from(raw));
      if (!rule.enabled || rule.amount <= 0) continue;
      var guard = 0;
      var changed = false;
      while (!rule.nextRunAt.isAfter(now) && guard < 120) {
        final due = rule.nextRunAt;
        final id = '${due.microsecondsSinceEpoch}-r${Random().nextInt(9999)}';
        await _records.put(
          id,
          MoneyRecord(
            id: id,
            type: rule.type,
            amount: rule.amount,
            category: rule.category,
            note: rule.note,
            createdAt: due,
            bookId: rule.bookId,
          ).toMap(),
        );
        rule = rule.copyWith(
          nextRunAt: _advance(due, rule.frequency),
        );
        changed = true;
        created++;
        guard++;
      }
      if (changed) {
        await _recurring.put(rule.id, rule.toMap());
      }
    }
    if (created > 0) notifyListeners();
    return created;
  }

  // ---------------------------------------------------------------------------
  // 备份与恢复
  // ---------------------------------------------------------------------------

  Map<String, dynamic> exportBackup() => {
    'app': 'xiaojinku',
    'schema': 4,
    'exportedAt': DateTime.now().toIso8601String(),
    'records': _records.values.toList(),
    'goals': _goals.values.toList(),
    'photos': _photos.values.toList(),
    'books': _books.values.toList(),
    'categories': _categories.values.toList(),
    'recurring': _recurring.values.toList(),
    'trash': _trash.values.toList(),
    'settings': settings.toMap(),
  };

  static List<Map<dynamic, dynamic>> _mapsFrom(dynamic value) {
    if (value is! List) return [];
    return value
        .whereType<Map>()
        .map((e) => Map<dynamic, dynamic>.from(e))
        .toList();
  }

  Future<void> restoreBackup(Map<dynamic, dynamic> data) async {
    if (data['app'] != 'xiaojinku' || data['schema'] is! int) {
      throw const FormatException('不是小金库的备份文件');
    }
    final records = _mapsFrom(data['records']);
    final goals = _mapsFrom(data['goals']);
    final photos = _mapsFrom(data['photos']);
    final books = _mapsFrom(data['books']);
    final categories = _mapsFrom(data['categories']);
    final recurring = _mapsFrom(data['recurring']);
    final trash = _mapsFrom(data['trash']);
    final rawSettings = data['settings'];
    await _records.clear();
    await _goals.clear();
    await _photos.clear();
    await _books.clear();
    await _categories.clear();
    await _recurring.clear();
    await _trash.clear();
    await _settings.clear();
    for (final m in records) {
      final id = m['id']?.toString() ?? '';
      if (id.isNotEmpty) await _records.put(id, m);
    }
    for (final m in goals) {
      final id = m['id']?.toString() ?? '';
      if (id.isNotEmpty) await _goals.put(id, m);
    }
    for (final m in photos) {
      final id = m['id']?.toString() ?? '';
      if (id.isNotEmpty) await _photos.put(id, m);
    }
    for (final m in books) {
      final id = m['id']?.toString() ?? '';
      if (id.isNotEmpty) await _books.put(id, m);
    }
    for (final m in categories) {
      final id = m['id']?.toString() ?? '';
      if (id.isNotEmpty) await _categories.put(id, m);
    }
    for (final m in recurring) {
      final id = m['id']?.toString() ?? '';
      if (id.isNotEmpty) await _recurring.put(id, m);
    }
    for (final m in trash) {
      final id = m['id']?.toString() ?? '';
      if (id.isNotEmpty) await _trash.put(id, m);
    }
    if (!_books.containsKey('default')) {
      await _books.put(
        'default',
        LedgerBook(
          id: 'default',
          name: '默认账本',
          createdAt: DateTime.now(),
        ).toMap(),
      );
    }
    final restored = rawSettings is Map
        ? AppSettings.fromMap(Map<dynamic, dynamic>.from(rawSettings))
        : const AppSettings();
    final safeSettings = _books.containsKey(restored.currentBookId)
        ? restored
        : restored.copyWith(currentBookId: 'default');
    await _settings.put('default', safeSettings.toMap());
    await _migrate();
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
    await _books.clear();
    await _categories.clear();
    await _recurring.clear();
    await _trash.clear();
    await _books.put(
      'default',
      LedgerBook(
        id: 'default',
        name: '默认账本',
        createdAt: DateTime.now(),
      ).toMap(),
    );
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
