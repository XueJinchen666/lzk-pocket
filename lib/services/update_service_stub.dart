import 'update_models.dart';

/// Web 预览环境不能下载、安装 APK。
class UpdateService {
  static Future<UpdateInfo?> check(String input) async {
    throw const UpdateException('网页预览不能安装 APK，请在安卓手机上检查更新');
  }

  static Future<DownloadedUpdate> download(
    UpdateInfo info, {
    void Function(double progress)? onProgress,
    void Function(String status)? onStatus,
    bool Function()? isCancelled,
  }) async {
    throw const UpdateException('网页预览不能下载 APK');
  }

  static Future<bool> install(String path) async {
    throw const UpdateException('网页预览不能安装 APK');
  }
}
