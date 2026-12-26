/// App 的身份信息。
///
/// 这里集中放版本、制作人和 GitHub 更新地址，避免字符串散落在页面里。
/// `defaultUpdateUrl` 是安装后就生效的默认仓库，设置页里仍可以改成别的仓库。
class AppInfo {
  AppInfo._();

  static const String appName = '小金库';
  static const String version = '1.9.0';
  static const String buildNumber = '10';
  static const String versionLabel = 'v$version';

  static const String producer = '薛景辰';
  static const String experienceOfficer = '李政坤';
  static const String techStack = 'Flutter 3.50.3 · Dart 3.14.3 · Hive';
  static const String license = 'MIT';

  /// 开箱即用的更新仓库。设置里留空时也使用这里兜底。
  static const String defaultUpdateUrl =
      'https://github.com/XueJinchen666/lzk-pocket';
}
