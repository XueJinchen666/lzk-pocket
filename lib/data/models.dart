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
    this.photoBase64 = '',
    this.photoName = '',
    this.location = '',
  });

  final String id;
  final RecordType type;
  final double amount;
  final String category;
  final String note;
  final DateTime createdAt;
  final String photoBase64;
  final String photoName;
  final String location;

  bool get isIncome => type == RecordType.income;

  Map<String, dynamic> toMap() => {
    'id': id,
    'type': type.name,
    'amount': amount,
    'category': category,
    'note': note,
    'createdAt': createdAt.toIso8601String(),
    'photoBase64': photoBase64,
    'photoName': photoName,
    'location': location,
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
    photoBase64: map['photoBase64']?.toString() ?? '',
    photoName: map['photoName']?.toString() ?? '',
    location: map['location']?.toString() ?? '',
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
    this.photoBase64 = '',
    this.photoName = '',
  });

  final String id;
  final String name;
  final double targetAmount;
  final double savedAmount;
  final DateTime createdAt;
  final DateTime? completedAt;
  final String photoBase64;
  final String photoName;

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
    String? photoBase64,
    String? photoName,
  }) => SavingGoal(
    id: id,
    name: name ?? this.name,
    targetAmount: targetAmount ?? this.targetAmount,
    savedAmount: savedAmount ?? this.savedAmount,
    createdAt: createdAt,
    completedAt: completedAt ?? this.completedAt,
    photoBase64: photoBase64 ?? this.photoBase64,
    photoName: photoName ?? this.photoName,
  );

  Map<String, dynamic> toMap() => {
    'id': id,
    'name': name,
    'targetAmount': targetAmount,
    'savedAmount': savedAmount,
    'createdAt': createdAt.toIso8601String(),
    'completedAt': completedAt?.toIso8601String(),
    'photoBase64': photoBase64,
    'photoName': photoName,
  };

  factory SavingGoal.fromMap(Map<dynamic, dynamic> map) => SavingGoal(
    id: map['id']?.toString() ?? '',
    name: map['name']?.toString() ?? '存钱目标',
    targetAmount: (map['targetAmount'] as num?)?.toDouble() ?? 0,
    savedAmount: (map['savedAmount'] as num?)?.toDouble() ?? 0,
    createdAt:
        DateTime.tryParse(map['createdAt']?.toString() ?? '') ?? DateTime.now(),
    completedAt: DateTime.tryParse(map['completedAt']?.toString() ?? ''),
    photoBase64: map['photoBase64']?.toString() ?? '',
    photoName: map['photoName']?.toString() ?? '',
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
    this.passwordHash = '',
    this.receiptScanEnabled = true,
    this.enableMap = false,
    this.enableExcel = false,
    this.enablePdf = false,
    this.enableTheme = false,
    this.enableFont = false,
    this.themeSeed = 0,
    this.fontScale = 1.0,
    this.fontFamily = 'system',
  });

  final double weeklyBudget;
  final String budgetCategory;
  final double largeExpenseThreshold;
  final bool hasSeenWelcome;
  final String updateUrl;
  final String displayName;
  final String avatarBase64;
  final bool autoCheckUpdate;
  final String passwordHash;
  final bool receiptScanEnabled;
  final bool enableMap;
  final bool enableExcel;
  final bool enablePdf;
  final bool enableTheme;
  final bool enableFont;
  final int themeSeed;
  final double fontScale;
  final String fontFamily;

  AppSettings copyWith({
    double? weeklyBudget,
    String? budgetCategory,
    double? largeExpenseThreshold,
    bool? hasSeenWelcome,
    String? updateUrl,
    String? displayName,
    String? avatarBase64,
    bool? autoCheckUpdate,
    String? passwordHash,
    bool? receiptScanEnabled,
    bool? enableMap,
    bool? enableExcel,
    bool? enablePdf,
    bool? enableTheme,
    bool? enableFont,
    int? themeSeed,
    double? fontScale,
    String? fontFamily,
  }) => AppSettings(
    weeklyBudget: weeklyBudget ?? this.weeklyBudget,
    budgetCategory: budgetCategory ?? this.budgetCategory,
    largeExpenseThreshold: largeExpenseThreshold ?? this.largeExpenseThreshold,
    hasSeenWelcome: hasSeenWelcome ?? this.hasSeenWelcome,
    updateUrl: updateUrl ?? this.updateUrl,
    displayName: displayName ?? this.displayName,
    avatarBase64: avatarBase64 ?? this.avatarBase64,
    autoCheckUpdate: autoCheckUpdate ?? this.autoCheckUpdate,
    passwordHash: passwordHash ?? this.passwordHash,
    receiptScanEnabled: receiptScanEnabled ?? this.receiptScanEnabled,
    enableMap: enableMap ?? this.enableMap,
    enableExcel: enableExcel ?? this.enableExcel,
    enablePdf: enablePdf ?? this.enablePdf,
    enableTheme: enableTheme ?? this.enableTheme,
    enableFont: enableFont ?? this.enableFont,
    themeSeed: themeSeed ?? this.themeSeed,
    fontScale: fontScale ?? this.fontScale,
    fontFamily: fontFamily ?? this.fontFamily,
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
    'passwordHash': passwordHash,
    'receiptScanEnabled': receiptScanEnabled,
    'enableMap': enableMap,
    'enableExcel': enableExcel,
    'enablePdf': enablePdf,
    'enableTheme': enableTheme,
    'enableFont': enableFont,
    'themeSeed': themeSeed,
    'fontScale': fontScale,
    'fontFamily': fontFamily,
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
    passwordHash: map['passwordHash']?.toString() ?? '',
    receiptScanEnabled: map['receiptScanEnabled'] as bool? ?? true,
    enableMap: map['enableMap'] as bool? ?? false,
    enableExcel: map['enableExcel'] as bool? ?? false,
    enablePdf: map['enablePdf'] as bool? ?? false,
    enableTheme: map['enableTheme'] as bool? ?? false,
    enableFont: map['enableFont'] as bool? ?? false,
    themeSeed: (map['themeSeed'] as num?)?.toInt() ?? 0,
    fontScale: ((map['fontScale'] as num?)?.toDouble() ?? 1.0)
        .clamp(0.85, 1.35)
        .toDouble(),
    fontFamily: map['fontFamily']?.toString() ?? 'system',
  );
}

/// App 相册里的一张图片：只保存在本机。
class PhotoItem {
  const PhotoItem({
    required this.id,
    required this.name,
    required this.base64,
    required this.createdAt,
  });

  final String id;
  final String name;
  final String base64;
  final DateTime createdAt;

  Map<String, dynamic> toMap() => {
    'id': id,
    'name': name,
    'base64': base64,
    'createdAt': createdAt.toIso8601String(),
  };

  factory PhotoItem.fromMap(Map<dynamic, dynamic> map) => PhotoItem(
    id: map['id']?.toString() ?? '',
    name: map['name']?.toString() ?? '图片',
    base64: map['base64']?.toString() ?? '',
    createdAt:
        DateTime.tryParse(map['createdAt']?.toString() ?? '') ?? DateTime.now(),
  );
}
