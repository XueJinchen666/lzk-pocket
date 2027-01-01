import '../data/models.dart';

Future<void> exportRecordsToExcel(
  List<MoneyRecord> records, {
  bool includePhotos = true,
}) async {
  throw UnsupportedError('请在 Android 手机上导出账单');
}

Future<void> exportRecordsToPdf(
  List<MoneyRecord> records, {
  bool includePhotos = true,
}) async {
  throw UnsupportedError('请在 Android 手机上导出账单');
}
