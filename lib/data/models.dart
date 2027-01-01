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
    this.bookId = 'default',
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
  final String bookId;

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
    'bookId': bookId,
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
    bookId: (map['bookId']?.toString().trim().isNotEmpty ?? false)
        ? map['bookId'].toString()
        : 'default',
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
    this.bookId = 'default',
  });

  final String id;
  final String name;
  final double targetAmount;
  final double savedAmount;
  final DateTime createdAt;
  final DateTime? completedAt;
  final String photoBase64;
  final String photoName;
  final String bookId;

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
    String? bookId,
  }) => SavingGoal(
    id: id,
    name: name ?? this.name,
    targetAmount: targetAmount ?? this.targetAmount,
    savedAmount: savedAmount ?? this.savedAmount,
    createdAt: createdAt,
    completedAt: completedAt ?? this.completedAt,
    photoBase64: photoBase64 ?? this.photoBase64,
    photoName: photoName ?? this.photoName,
    bookId: bookId ?? this.bookId,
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
    'bookId': bookId,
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
    bookId: (map['bookId']?.toString().trim().isNotEmpty ?? false)
        ? map['bookId'].toString()
        : 'default',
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
    this.themeMode = 'light',
    this.privacyMode = false,
    this.currentBookId = 'default',
    this.signature = '',
    this.lastBackupAt = '',
    this.dailyNotifyEnabled = false,
    this.recordNotifyEnabled = false,
    this.dailyNotifyMinutes = 480,
    this.showCardOverview = true,
    this.showCardFootprint = true,
    this.showCardGoal = true,
    this.showCardTopCategory = true,
    this.biometricEnabled = false,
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
  /// light / dark / system
  final String themeMode;
  final bool privacyMode;
  final String currentBookId;
  /// 个人签名，显示在「我的」和分享卡片上。
  final String signature;
  /// 上次备份时间（ISO 字符串），空表示还没备份过。
  final String lastBackupAt;
  final bool dailyNotifyEnabled;
  final bool recordNotifyEnabled;
  /// 每日提醒时间，从 0 点开始的分钟数。
  final int dailyNotifyMinutes;
  final bool showCardOverview;
  final bool showCardFootprint;
  final bool showCardGoal;
  final bool showCardTopCategory;
  final bool biometricEnabled;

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
    String? themeMode,
    bool? privacyMode,
    String? currentBookId,
    String? signature,
    String? lastBackupAt,
    bool? dailyNotifyEnabled,
    bool? recordNotifyEnabled,
    int? dailyNotifyMinutes,
    bool? showCardOverview,
    bool? showCardFootprint,
    bool? showCardGoal,
    bool? showCardTopCategory,
    bool? biometricEnabled,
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
    themeMode: themeMode ?? this.themeMode,
    privacyMode: privacyMode ?? this.privacyMode,
    currentBookId: currentBookId ?? this.currentBookId,
    signature: signature ?? this.signature,
    lastBackupAt: lastBackupAt ?? this.lastBackupAt,
    dailyNotifyEnabled: dailyNotifyEnabled ?? this.dailyNotifyEnabled,
    recordNotifyEnabled: recordNotifyEnabled ?? this.recordNotifyEnabled,
    dailyNotifyMinutes: dailyNotifyMinutes ?? this.dailyNotifyMinutes,
    showCardOverview: showCardOverview ?? this.showCardOverview,
    showCardFootprint: showCardFootprint ?? this.showCardFootprint,
    showCardGoal: showCardGoal ?? this.showCardGoal,
    showCardTopCategory: showCardTopCategory ?? this.showCardTopCategory,
    biometricEnabled: biometricEnabled ?? this.biometricEnabled,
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
    'themeMode': themeMode,
    'privacyMode': privacyMode,
    'currentBookId': currentBookId,
    'signature': signature,
    'lastBackupAt': lastBackupAt,
    'dailyNotifyEnabled': dailyNotifyEnabled,
    'recordNotifyEnabled': recordNotifyEnabled,
    'dailyNotifyMinutes': dailyNotifyMinutes,
    'showCardOverview': showCardOverview,
    'showCardFootprint': showCardFootprint,
    'showCardGoal': showCardGoal,
    'showCardTopCategory': showCardTopCategory,
    'biometricEnabled': biometricEnabled,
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
    themeMode: const ['light', 'dark', 'system'].contains(map['themeMode'])
        ? map['themeMode'].toString()
        : 'light',
    privacyMode: map['privacyMode'] as bool? ?? false,
    currentBookId:
        (map['currentBookId']?.toString().trim().isNotEmpty ?? false)
        ? map['currentBookId'].toString()
        : 'default',
    signature: (map['signature']?.toString() ?? '').trim(),
    lastBackupAt: (map['lastBackupAt']?.toString() ?? '').trim(),
    dailyNotifyEnabled: map['dailyNotifyEnabled'] as bool? ?? false,
    recordNotifyEnabled: map['recordNotifyEnabled'] as bool? ?? false,
    dailyNotifyMinutes:
        ((map['dailyNotifyMinutes'] as num?)?.toInt() ?? 480)
            .clamp(0, 1439)
            .toInt(),
    showCardOverview: map['showCardOverview'] as bool? ?? true,
    showCardFootprint: map['showCardFootprint'] as bool? ?? true,
    showCardGoal: map['showCardGoal'] as bool? ?? true,
    showCardTopCategory: map['showCardTopCategory'] as bool? ?? true,
    biometricEnabled: map['biometricEnabled'] as bool? ?? false,
  );
}

/// 最近删除里的一条流水：保留原记录和删除时间，30 天后自动清理。
class TrashRecord {
  const TrashRecord({required this.record, required this.deletedAt});

  final MoneyRecord record;
  final DateTime deletedAt;

  static const int keepDays = 30;

  DateTime get expiresAt => deletedAt.add(const Duration(days: keepDays));
  int get daysLeft =>
      expiresAt.difference(DateTime.now()).inSeconds <= 0
          ? 0
          : (expiresAt.difference(DateTime.now()).inHours / 24).ceil();

  Map<String, dynamic> toMap() => {
    ...record.toMap(),
    'deletedAt': deletedAt.toIso8601String(),
  };

  factory TrashRecord.fromMap(Map<dynamic, dynamic> map) => TrashRecord(
    record: MoneyRecord.fromMap(map),
    deletedAt:
        DateTime.tryParse(map['deletedAt']?.toString() ?? '') ?? DateTime.now(),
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

/// 一个独立账本：记录、目标、周期规则都按 bookId 隔离。
class LedgerBook {
  const LedgerBook({
    required this.id,
    required this.name,
    required this.createdAt,
  });

  final String id;
  final String name;
  final DateTime createdAt;

  Map<String, dynamic> toMap() => {
    'id': id,
    'name': name,
    'createdAt': createdAt.toIso8601String(),
  };

  factory LedgerBook.fromMap(Map<dynamic, dynamic> map) => LedgerBook(
    id: map['id']?.toString() ?? 'default',
    name: (map['name']?.toString().trim().isNotEmpty ?? false)
        ? map['name'].toString().trim()
        : '默认账本',
    createdAt:
        DateTime.tryParse(map['createdAt']?.toString() ?? '') ?? DateTime.now(),
  );
}

/// 用户自定义的收支分类。
class CustomCategory {
  const CustomCategory({
    required this.id,
    required this.name,
    required this.type,
    required this.createdAt,
  });

  final String id;
  final String name;
  final RecordType type;
  final DateTime createdAt;

  Map<String, dynamic> toMap() => {
    'id': id,
    'name': name,
    'type': type.name,
    'createdAt': createdAt.toIso8601String(),
  };

  factory CustomCategory.fromMap(Map<dynamic, dynamic> map) => CustomCategory(
    id: map['id']?.toString() ?? '',
    name: map['name']?.toString() ?? '自定义',
    type: map['type']?.toString() == RecordType.income.name
        ? RecordType.income
        : RecordType.expense,
    createdAt:
        DateTime.tryParse(map['createdAt']?.toString() ?? '') ?? DateTime.now(),
  );
}

/// 周期记账规则：到 nextRunAt 时自动生成一笔记录，然后推进到下个周期。
class RecurringRule {
  const RecurringRule({
    required this.id,
    required this.type,
    required this.amount,
    required this.category,
    required this.note,
    required this.frequency,
    required this.nextRunAt,
    this.enabled = true,
    this.bookId = 'default',
  });

  final String id;
  final RecordType type;
  final double amount;
  final String category;
  final String note;
  /// weekly 或 monthly
  final String frequency;
  final DateTime nextRunAt;
  final bool enabled;
  final String bookId;

  String get frequencyLabel => frequency == 'weekly' ? '每周' : '每月';

  RecurringRule copyWith({
    double? amount,
    String? category,
    String? note,
    String? frequency,
    DateTime? nextRunAt,
    bool? enabled,
    String? bookId,
  }) => RecurringRule(
    id: id,
    type: type,
    amount: amount ?? this.amount,
    category: category ?? this.category,
    note: note ?? this.note,
    frequency: frequency ?? this.frequency,
    nextRunAt: nextRunAt ?? this.nextRunAt,
    enabled: enabled ?? this.enabled,
    bookId: bookId ?? this.bookId,
  );

  Map<String, dynamic> toMap() => {
    'id': id,
    'type': type.name,
    'amount': amount,
    'category': category,
    'note': note,
    'frequency': frequency,
    'nextRunAt': nextRunAt.toIso8601String(),
    'enabled': enabled,
    'bookId': bookId,
  };

  factory RecurringRule.fromMap(Map<dynamic, dynamic> map) => RecurringRule(
    id: map['id']?.toString() ?? '',
    type: map['type']?.toString() == RecordType.income.name
        ? RecordType.income
        : RecordType.expense,
    amount: (map['amount'] as num?)?.toDouble() ?? 0,
    category: map['category']?.toString() ?? '其他',
    note: map['note']?.toString() ?? '',
    frequency: map['frequency']?.toString() == 'weekly' ? 'weekly' : 'monthly',
    nextRunAt:
        DateTime.tryParse(map['nextRunAt']?.toString() ?? '') ?? DateTime.now(),
    enabled: map['enabled'] as bool? ?? true,
    bookId: (map['bookId']?.toString().trim().isNotEmpty ?? false)
        ? map['bookId'].toString()
        : 'default',
  );
}
