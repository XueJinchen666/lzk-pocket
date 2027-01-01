import 'dart:convert';
import 'dart:io';

import 'package:flutter_test/flutter_test.dart';
import 'package:hive/hive.dart';
import 'package:pocket/data/models.dart';
import 'package:pocket/data/store.dart';

void main() {
  late Directory dir;
  late AppStore store;

  setUp(() async {
    dir = await Directory.systemTemp.createTemp('lzk_store_test_');
    Hive.init(dir.path);
    store = await AppStore.open();
  });

  tearDown(() async {
    await Hive.close();
    if (await dir.exists()) await dir.delete(recursive: true);
  });

  test('每个账本有独立的流水和目标', () async {
    await store.addRecord(
      type: RecordType.expense,
      amount: 12,
      category: '餐饮',
      note: '默认账本',
    );
    await store.addGoal(name: '默认目标', targetAmount: 100);
    await store.addBook('家庭账本');

    expect(store.currentBookName, '家庭账本');
    expect(store.records, isEmpty);
    expect(store.goals, isEmpty);

    await store.addRecord(
      type: RecordType.income,
      amount: 500,
      category: '工资',
      note: '家庭账本',
    );
    await store.addGoal(name: '家庭目标', targetAmount: 800);

    expect(store.records.single.note, '家庭账本');
    expect(store.goals.single.name, '家庭目标');
    expect(store.books.length, 2);

    final familyId = store.settings.currentBookId;
    expect(await store.deleteBook('default'), isFalse);
    expect(await store.deleteBook(familyId), isTrue);
    expect(store.currentBookName, '默认账本');
    expect(store.records.single.note, '默认账本');
  });

  test('自定义分类可增删并过滤重复', () async {
    await store.addCategory('宠物', RecordType.expense);
    await store.addCategory('宠物', RecordType.expense);
    await store.addCategory('工资', RecordType.income);

    final expense = store.categoriesForType(RecordType.expense);
    expect(expense.where((c) => c.label == '宠物').length, 1);
    expect(store.customCategories.length, 1);
    expect(
      store.categoriesForType(RecordType.income).where((c) => c.label == '工资').length,
      equals(1),
    );

    await store.deleteCategory(store.customCategories.single.id);
    expect(store.customCategories, isEmpty);
  });

  test('周期记账只生成一次已到期记录并推进下一次', () async {
    final now = DateTime.now();
    await store.addRecurring(
      type: RecordType.expense,
      amount: 30,
      category: '餐饮',
      note: '午餐',
      frequency: 'monthly',
      nextRunAt: DateTime(now.year, now.month - 2, 15),
    );
    final created = await store.processRecurring();
    expect(created, inInclusiveRange(2, 4));
    expect(store.records.length, created);
    expect(store.records.every((r) => r.note == '午餐'), isTrue);
    expect(store.records.every((r) => r.category == '餐饮'), isTrue);

    final next = store.recurringRules.single.nextRunAt;
    expect(next.isAfter(now), isTrue);
    expect(await store.processRecurring(), 0);
    expect(store.records.length, created);
  });

  test('备份可以 JSON 往返并恢复全部数据', () async {
    await store.updateSettings(
      store.settings.copyWith(themeMode: 'dark', privacyMode: true),
    );
    await store.addRecord(
      type: RecordType.expense,
      amount: 25.5,
      category: '交通',
      note: '地铁',
      photoBase64: 'aGVsbG8=',
      photoName: '地铁.png',
      location: '地铁站',
    );
    await store.addGoal(name: '耳机', targetAmount: 300);
    await store.addPhoto(name: '地铁.png', base64: 'aGVsbG8=');
    await store.addBook('旅行账本');
    await store.addRecord(
      type: RecordType.expense,
      amount: 88,
      category: '交通',
      note: '打车',
    );
    await store.addCategory('宠物', RecordType.expense);
    await store.addRecurring(
      type: RecordType.expense,
      amount: 20,
      category: '餐饮',
      frequency: 'weekly',
      nextRunAt: DateTime.now().add(const Duration(days: 3)),
    );

    final encoded = jsonEncode(store.exportBackup());
    final decoded = jsonDecode(encoded) as Map<String, dynamic>;

    await store.clearAllData();
    expect(store.records, isEmpty);
    expect(store.books.length, 1);
    expect(store.currentBookName, '默认账本');
    expect(store.settings.themeMode, 'light');

    await store.restoreBackup(decoded);
    expect(store.books.length, 2);
    expect(store.currentBookName, '旅行账本');
    expect(store.records.single.note, '打车');
    expect(store.settings.themeMode, 'dark');
    expect(store.settings.privacyMode, isTrue);
    expect(store.customCategories.single.name, '宠物');
    expect(store.recurringRules.single.frequency, 'weekly');
    expect(store.photos.single.name, '地铁.png');

    await store.switchBook('default');
    expect(store.goals.single.name, '耳机');
    expect(store.records.single.note, '地铁');
    expect(store.records.single.photoBase64, 'aGVsbG8=');
    expect(store.records.single.location, '地铁站');
  });

  test('删除的流水进入回收站，可以恢复或彻底删除', () async {
    final record = await store.addRecord(
      type: RecordType.expense,
      amount: 18,
      category: '交通',
      note: '公交',
    );
    await store.deleteRecord(record.id);
    expect(store.records, isEmpty);
    expect(store.trashRecords.single.record.note, '公交');

    expect(await store.restoreRecord(record.id), isTrue);
    expect(store.records.single.note, '公交');
    expect(store.trashRecords, isEmpty);

    await store.deleteRecord(record.id);
    await store.deleteForever(record.id);
    expect(store.trashRecords, isEmpty);
    expect(await store.restoreRecord(record.id), isFalse);
  });
}
