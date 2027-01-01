/// 数据模型：只描述本地账本里存的东西。
library;

enum RecordType { income, expense }

extension RecordTypeLabel on RecordType {
  String get label => this == RecordType.income ? '收入' : '支出';
}

/// 一笔收支。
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

  Map<String, dynamic> toMap() => {
    'id': id,
    'type': type.name,
    'amount': amount,
    'category': category,
    'note': note,
    'createdAt': createdAt.toIso8601String(),
  };

  factory MoneyRecord.fromMap(Map<dynamic, dynamic> map) => MoneyRecord(
    id: map['id']?.toString() ?? '',
    type: map['type']?.toString() == RecordType.income.name
        ? RecordType.income
        : RecordType.expense,
    amount: (map['amount'] as num?)?.toDouble() ?? 0,
    category: map['category']?.toString() ?? '其他',
    note: map['note']?.toString() ?? '',
    createdAt:
        DateTime.tryParse(map['createdAt']?.toString() ?? '') ?? DateTime.now(),
  );
}

/// 存钱目标。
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
  final DateTime? completedAt;

  bool get isCompleted => completedAt != null || savedAmount >= targetAmount;
  double get progress =>
      targetAmount <= 0 ? 0 : (savedAmount / targetAmount).clamp(0.0, 1.0);
  double get remaining =>
      (targetAmount - savedAmount).clamp(0.0, double.infinity);

  SavingGoal copyWith({
    String? name,
    double? targetAmount,
    double? savedAmount,
    DateTime? completedAt,
  }) => SavingGoal(
    id: id,
    name: name ?? this.name,
    targetAmount: targetAmount ?? this.targetAmount,
    savedAmount: savedAmount ?? this.savedAmount,
    createdAt: createdAt,
    completedAt: completedAt ?? this.completedAt,
  );

  Map<String, dynamic> toMap() => {
    'id': id,
    'name': name,
    'targetAmount': targetAmount,
    'savedAmount': savedAmount,
    'createdAt': createdAt.toIso8601String(),
    'completedAt': completedAt?.toIso8601String(),
  };

  factory SavingGoal.fromMap(Map<dynamic, dynamic> map) => SavingGoal(
    id: map['id']?.toString() ?? '',
    name: map['name']?.toString() ?? '存钱目标',
    targetAmount: (map['targetAmount'] as num?)?.toDouble() ?? 0,
    savedAmount: (map['savedAmount'] as num?)?.toDouble() ?? 0,
    createdAt:
        DateTime.tryParse(map['createdAt']?.toString() ?? '') ?? DateTime.now(),
    completedAt: DateTime.tryParse(map['completedAt']?.toString() ?? ''),
  );
}

/// 设置。
class AppSettings {
  const AppSettings({
    this.weeklyBudget = 300,
    this.budgetCategory = '餐饮',
    this.largeExpenseThreshold = 200,
    this.hasSeenWelcome = false,
    this.updateUrl = '',
    this.displayName = '',
    this.avatarBase64 = '',
    this.autoCheckUpdate = true,
  });

  final double weeklyBudget;
  final String budgetCategory;
  final double largeExpenseThreshold;
  final bool hasSeenWelcome;
  final String updateUrl;
  final String displayName;
  final String avatarBase64;
  final bool autoCheckUpdate;

  AppSettings copyWith({
    double? weeklyBudget,
    String? budgetCategory,
    double? largeExpenseThreshold,
    bool? hasSeenWelcome,
    String? updateUrl,
    String? displayName,
    String? avatarBase64,
    bool? autoCheckUpdate,
  }) => AppSettings(
    weeklyBudget: weeklyBudget ?? this.weeklyBudget,
    budgetCategory: budgetCategory ?? this.budgetCategory,
    largeExpenseThreshold: largeExpenseThreshold ?? this.largeExpenseThreshold,
    hasSeenWelcome: hasSeenWelcome ?? this.hasSeenWelcome,
    updateUrl: updateUrl ?? this.updateUrl,
    displayName: displayName ?? this.displayName,
    avatarBase64: avatarBase64 ?? this.avatarBase64,
    autoCheckUpdate: autoCheckUpdate ?? this.autoCheckUpdate,
  );

  Map<String, dynamic> toMap() => {
    'weeklyBudget': weeklyBudget,
    'budgetCategory': budgetCategory,
    'largeExpenseThreshold': largeExpenseThreshold,
    'hasSeenWelcome': hasSeenWelcome,
    'updateUrl': updateUrl,
    'displayName': displayName,
    'avatarBase64': avatarBase64,
    'autoCheckUpdate': autoCheckUpdate,
  };

  factory AppSettings.fromMap(Map<dynamic, dynamic> map) => AppSettings(
    weeklyBudget: ((map['weeklyBudget'] as num?)?.toDouble() ?? 300)
        .clamp(1, 10000)
        .toDouble(),
    budgetCategory:
        (map['budgetCategory'] as String?)?.trim().isNotEmpty == true
        ? (map['budgetCategory'] as String).trim()
        : '餐饮',
    largeExpenseThreshold:
        ((map['largeExpenseThreshold'] as num?)?.toDouble() ?? 200)
            .clamp(1, 100000)
            .toDouble(),
    hasSeenWelcome: map['hasSeenWelcome'] as bool? ?? false,
    updateUrl: (map['updateUrl']?.toString() ?? '').trim(),
    displayName: (map['displayName']?.toString() ?? '').trim(),
    avatarBase64: map['avatarBase64']?.toString() ?? '',
    autoCheckUpdate: map['autoCheckUpdate'] as bool? ?? true,
  );
}
