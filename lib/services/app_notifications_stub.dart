import '../data/models.dart';
import '../data/store.dart';

/// Web 预览不支持系统通知，所有方法安静地跳过。
class AppNotifications {
  static Future<bool> requestPermission() async => false;

  static Future<void> openSettings() async {}

  static Future<void> sync(AppStore store) async {}

  static Future<void> notifyRecord(AppStore store, MoneyRecord record) async {}
}
