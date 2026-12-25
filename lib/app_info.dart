/// App 的身份信息。
///
/// 这里集中放版本、制作人和 GitHub 更新地址，避免字符串散落在页面里。
/// 更新地址留空时，设置页会提示“请让制作人填写”；
/// 上传 GitHub 后，把 `defaultUpdateUrl` 改成仓库地址即可。
class AppInfo {
  AppInfo._();

  static const String appName = '小金库';
  static const String version = '1.4.0';
  static const String buildNumber = '5';
  static const String versionLabel = 'v$version';

  static const String producer = '薛景辰';
  static const String experienceOfficer = '李政坤';
  static const String techStack = 'Flutter 3.50.3 · Dart 3.14.3 · Hive';
  static const String license = 'MIT';

  /// 例：https://github.com/你的用户名/lzk-pocket
  /// 留空时用户可以在设置里填一次，之后一键更新，不需要重新打包。
  static const String defaultUpdateUrl = '';
}
