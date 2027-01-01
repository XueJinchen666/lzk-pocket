/// App 的身份信息。
class AppInfo {
  AppInfo._();

  static const String appName = '小金库';
  static const String version = '3.2.0';
  static const String buildNumber = '18';
  static const String versionLabel = 'v$version';
  static const String techStack = 'Flutter · Dart · Hive';
  static const String license = 'MIT';

  /// 自动更新默认使用的 GitHub 仓库；设置里也可以改成自己的仓库。
  static const String defaultUpdateUrl =
      'https://github.com/XueJinchen666/lzk-pocket';
}
