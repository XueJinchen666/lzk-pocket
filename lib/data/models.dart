/// 小金库的数据模型。
///
/// 只使用 Dart 原生类型，存进 Hive 的是普通 Map / List，
/// 这样以后改字段、迁移数据都不用写 Hive TypeAdapter，也不怕版本升级。
library;

enum RecordType {
  income('收入'),
  expense('支出');

  const RecordType(this.label);

  final String label;

  static RecordType fromName(String? value) =>
      value == income.name ? income : expense;
}

/// 一笔收支记录。
class MoneyRecord {
  const MoneyRecord({
    required this.id,
    required this.type,
    required this.amount,
    required this.category,
    required this.note,
    required this.createdAt,
  });

  final String id;
  final RecordType type;
  final double amount;
  final String category;
  final String note;
  final DateTime createdAt;

  bool get isIncome => type == RecordType.income;

  factory MoneyRecord.fromMap(Map<dynamic, dynamic> map) {
    final rawAmount = map['amount'];
    final amount = rawAmount is num ? rawAmount.toDouble() : 0.0;
    final note = map['note']?.toString() ?? '';
    final category = map['category']?.toString();
    return MoneyRecord(
      id:
          map['id']?.toString() ??
          'record-${DateTime.now().microsecondsSinceEpoch}',
      type: RecordType.fromName(map['type']?.toString()),
      amount: amount.isFinite && amount > 0 ? amount : 0,
      category: (category == null || category.isEmpty) ? '其他' : category,
      note: note,
      createdAt:
          DateTime.tryParse(map['createdAt']?.toString() ?? '') ??
          DateTime.now(),
    );
  }

  Map<String, dynamic> toMap() => {
    'id': id,
    'type': type.name,
    'amount': amount,
    'category': category,
    'note': note,
    'createdAt': createdAt.toIso8601String(),
  };
}

/// 一个存钱目标。
class SavingGoal {
  const SavingGoal({
    required this.id,
    required this.name,
    required this.targetAmount,
    required this.savedAmount,
    required this.createdAt,
    this.completedAt,
  });

  final String id;
  final String name;
  final double targetAmount;
  final double savedAmount;
  final DateTime createdAt;

  /// 存满的时间；null 表示还在进行中。
  final DateTime? completedAt;

  bool get isCompleted => completedAt != null;

  /// 进度限制在 0～1，存超了进度条也不会溢出。
  double get progress {
    if (targetAmount <= 0) return 0;
    return (savedAmount / targetAmount).clamp(0.0, 1.0);
  }

  double get remaining {
    final left = targetAmount - savedAmount;
    return left > 0 ? left : 0;
  }

  SavingGoal copyWith({double? savedAmount, DateTime? completedAt}) =>
      SavingGoal(
        id: id,
        name: name,
        targetAmount: targetAmount,
        savedAmount: savedAmount ?? this.savedAmount,
        createdAt: createdAt,
        completedAt: completedAt ?? this.completedAt,
      );

  factory SavingGoal.fromMap(Map<dynamic, dynamic> map) {
    final rawTarget = map['targetAmount'];
    final rawSaved = map['savedAmount'];
    final target = rawTarget is num ? rawTarget.toDouble() : 0.0;
    final saved = rawSaved is num ? rawSaved.toDouble() : 0.0;
    return SavingGoal(
      id:
          map['id']?.toString() ??
          'goal-${DateTime.now().microsecondsSinceEpoch}',
      name: map['name']?.toString() ?? '存钱目标',
      targetAmount: target.isFinite && target > 0 ? target : 0.01,
      savedAmount: saved.isFinite && saved > 0 ? saved : 0,
      createdAt:
          DateTime.tryParse(map['createdAt']?.toString() ?? '') ??
          DateTime.now(),
      completedAt: DateTime.tryParse(map['completedAt']?.toString() ?? ''),
    );
  }

  Map<String, dynamic> toMap() => {
    'id': id,
    'name': name,
    'targetAmount': targetAmount,
    'savedAmount': savedAmount,
    'createdAt': createdAt.toIso8601String(),
    'completedAt': completedAt?.toIso8601String(),
  };
}

/// 冷静清单里的一件东西：先放 3 天，到期再决定买不买。
class CoolingItem {
  const CoolingItem({
    required this.id,
    required this.name,
    required this.amount,
    required this.category,
    required this.note,
    required this.createdAt,
    required this.decideAt,
  });

  final String id;
  final String name;
  final double amount;
  final String category;
  final String note;
  final DateTime createdAt;
  final DateTime decideAt;

  bool get isDue => !DateTime.now().isBefore(decideAt);

  /// 向上取整，刚放进去时显示 3 天，过一天变 2 天。
  int get daysLeft {
    final left = decideAt.difference(DateTime.now()).inMilliseconds;
    if (left <= 0) return 0;
    return (left / Duration.millisecondsPerDay).ceil();
  }

  CoolingItem copyWith({DateTime? decideAt}) => CoolingItem(
    id: id,
    name: name,
    amount: amount,
    category: category,
    note: note,
    createdAt: createdAt,
    decideAt: decideAt ?? this.decideAt,
  );

  factory CoolingItem.fromMap(Map<dynamic, dynamic> map) {
    final rawAmount = map['amount'];
    final amount = rawAmount is num ? rawAmount.toDouble() : 0.0;
    final createdAt =
        DateTime.tryParse(map['createdAt']?.toString() ?? '') ?? DateTime.now();
    final decideAt =
        DateTime.tryParse(map['decideAt']?.toString() ?? '') ??
        createdAt.add(const Duration(days: 3));
    return CoolingItem(
      id:
          map['id']?.toString() ??
          'cooling-${DateTime.now().microsecondsSinceEpoch}',
      name: map['name']?.toString().trim().isNotEmpty == true
          ? map['name'].toString().trim()
          : '想买的东西',
      amount: amount.isFinite && amount > 0 ? amount : 0.01,
      category: map['category']?.toString() ?? '其他',
      note: map['note']?.toString() ?? '',
      createdAt: createdAt,
      decideAt: decideAt,
    );
  }

  Map<String, dynamic> toMap() => {
    'id': id,
    'name': name,
    'amount': amount,
    'category': category,
    'note': note,
    'createdAt': createdAt.toIso8601String(),
    'decideAt': decideAt.toIso8601String(),
  };
}

/// App 设置。金额都做了范围限制，避免 Hive 里出现坏数据把界面撑爆。
class AppSettings {
  const AppSettings({
    this.weeklyBudget = 30,
    this.largeExpenseThreshold = 50,
    this.showTips = true,
    this.soundEnabled = true,
    this.dockStyle = 'lens',
    this.hasSeenWelcome = false,
    this.unlockedBadges = const {},
    this.updateUrl = '',
    this.urgeLog = const [],
  });

  final double weeklyBudget;
  final double largeExpenseThreshold;
  final bool showTips;
  final bool soundEnabled;

  /// 底栏风格名，对应 DockStyle.name；存成字符串，数据层不依赖界面代码。
  final String dockStyle;
  final bool hasSeenWelcome;

  /// badgeId -> 解锁时间（ISO8601 字符串）。
  final Map<String, String> unlockedBadges;

  /// GitHub 仓库地址（owner/repo 或仓库链接），留空则设置页提示家长填写。
  final String updateUrl;

  /// 每次在大额提醒里点“收手”的时间（毫秒时间戳），用于每周战绩。
  final List<int> urgeLog;

  AppSettings copyWith({
    double? weeklyBudget,
    double? largeExpenseThreshold,
    bool? showTips,
    bool? soundEnabled,
    String? dockStyle,
    bool? hasSeenWelcome,
    Map<String, String>? unlockedBadges,
    String? updateUrl,
    List<int>? urgeLog,
  }) => AppSettings(
    weeklyBudget: weeklyBudget ?? this.weeklyBudget,
    largeExpenseThreshold: largeExpenseThreshold ?? this.largeExpenseThreshold,
    showTips: showTips ?? this.showTips,
    soundEnabled: soundEnabled ?? this.soundEnabled,
    dockStyle: dockStyle ?? this.dockStyle,
    hasSeenWelcome: hasSeenWelcome ?? this.hasSeenWelcome,
    unlockedBadges: unlockedBadges ?? this.unlockedBadges,
    updateUrl: updateUrl ?? this.updateUrl,
    urgeLog: urgeLog ?? this.urgeLog,
  );

  factory AppSettings.fromMap(Map<dynamic, dynamic>? map) {
    if (map == null) return const AppSettings();

    final badges = <String, String>{};
    final rawBadges = map['unlockedBadges'];
    if (rawBadges is Map) {
      rawBadges.forEach((key, value) {
        if (key is String && value is String) badges[key] = value;
      });
    }

    final urges = <int>[];
    final rawUrges = map['urgeLog'];
    if (rawUrges is List) {
      for (final value in rawUrges) {
        if (value is num) {
          final millis = value.toInt();
          if (millis > 0) urges.add(millis);
        }
      }
    }

    return AppSettings(
      weeklyBudget: _clampMoney(map['weeklyBudget'], 30, 1, 100000),
      largeExpenseThreshold: _clampMoney(
        map['largeExpenseThreshold'],
        50,
        1,
        100000,
      ),
      showTips: map['showTips'] is bool ? map['showTips'] as bool : true,
      soundEnabled: map['soundEnabled'] is bool
          ? map['soundEnabled'] as bool
          : true,
      dockStyle: map['dockStyle']?.toString() ?? 'lens',
      hasSeenWelcome: map['hasSeenWelcome'] is bool
          ? map['hasSeenWelcome'] as bool
          : false,
      unlockedBadges: Map.unmodifiable(badges),
      updateUrl: map['updateUrl']?.toString().trim() ?? '',
      urgeLog: List.unmodifiable(urges),
    );
  }

  Map<String, dynamic> toMap() => {
    'weeklyBudget': weeklyBudget,
    'largeExpenseThreshold': largeExpenseThreshold,
    'showTips': showTips,
    'soundEnabled': soundEnabled,
    'dockStyle': dockStyle,
    'hasSeenWelcome': hasSeenWelcome,
    'unlockedBadges': unlockedBadges,
    'updateUrl': updateUrl,
    'urgeLog': urgeLog,
  };

  static double _clampMoney(
    dynamic value,
    double fallback,
    double min,
    double max,
  ) {
    if (value is! num) return fallback;
    final result = value.toDouble();
    if (!result.isFinite) return fallback;
    return result.clamp(min, max).toDouble();
  }
}
