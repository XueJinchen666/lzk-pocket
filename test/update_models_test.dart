import 'package:flutter_test/flutter_test.dart';
import 'package:pocket/app_info.dart';
import 'package:pocket/services/update_models.dart';

void main() {
  group('版本号', () {
    test('去掉 v、build 和预发布后缀', () {
      expect(normalizeVersion('v1.2.0'), '1.2.0');
      expect(normalizeVersion('1.2.0+3'), '1.2.0');
      expect(normalizeVersion('v1.2.0-beta.1'), '1.2.0');
    });

    test('按数字段比较，不按字符串比较', () {
      expect(compareVersions('1.10.0', '1.9.0'), greaterThan(0));
      expect(compareVersions('1.2', '1.2.0'), 0);
      expect(compareVersions('v1.1.0', '1.2.0'), lessThan(0));
    });

    test('新版本判断', () {
      const info = UpdateInfo(
        version: '99.0.0',
        tag: 'v99.0.0',
        notes: '修了几个小问题',
        apkUrl: 'https://example.com/app.apk',
        apkSize: 1024 * 1024,
        htmlUrl: 'https://example.com',
      );
      expect(info.isNewerThanCurrent, isTrue);
      expect(info.sizeLabel, '1.0 MB');
    });

    test('版本名相同也能用构建号判断修复更新', () {
      final newer = UpdateInfo(
        version: AppInfo.version,
        tag: 'v${AppInfo.version}',
        notes: '',
        apkUrl: 'https://example.com/app.apk',
        apkSize: 1024 * 1024,
        htmlUrl: 'https://example.com',
        buildNumber: int.parse(AppInfo.buildNumber) + 1,
      );
      final same = UpdateInfo(
        version: AppInfo.version,
        tag: 'v${AppInfo.version}',
        notes: '',
        apkUrl: 'https://example.com/app.apk',
        apkSize: 1024 * 1024,
        htmlUrl: 'https://example.com',
        buildNumber: int.parse(AppInfo.buildNumber) - 1,
      );
      expect(newer.isNewerThanCurrent, isTrue);
      expect(same.isNewerThanCurrent, isFalse);

      // 已经是最新版本时不能再提示更新（包括 release 正文没有构建号标记的情况）。
      final current = UpdateInfo(
        version: AppInfo.version,
        tag: 'v${AppInfo.version}',
        notes: '修复已知问题',
        apkUrl: 'https://example.com/app.apk',
        apkSize: 1024 * 1024,
        htmlUrl: 'https://example.com',
        buildNumber: 0,
      );
      final sameBuild = UpdateInfo(
        version: AppInfo.version,
        tag: 'v${AppInfo.version}',
        notes: '修复已知问题',
        apkUrl: 'https://example.com/app.apk',
        apkSize: 1024 * 1024,
        htmlUrl: 'https://example.com',
        buildNumber: int.parse(AppInfo.buildNumber),
      );
      expect(current.isNewerThanCurrent, isFalse);
      expect(sameBuild.isNewerThanCurrent, isFalse);
    });
  });

  group('下载信息', () {
    const notes = '修好了下载\n<!-- xiaojinku-build: 12 -->\n更稳定';

    test('读取并清理隐藏的构建号标记', () {
      expect(parseBuildNumber(notes), 12);
      expect(cleanReleaseNotes(notes), '修好了下载\n\n更稳定');
      expect(parseBuildNumber('普通说明'), 0);
    });

    test('解析 GitHub Asset 的 SHA-256', () {
      expect(parseAssetSha256('sha256:${'a' * 64}'), 'a' * 64);
      expect(parseAssetSha256('not-a-hash'), '');
      expect(parseAssetSha256(null), '');
    });

    test('GitHub 链接会追加镜像，但只有存在哈希时才加', () {
      const url =
          'https://github.com/XueJinchen666/lzk-pocket/releases/download/v1.9.0/xiaojinku-v1.9.0.apk';
      expect(buildDownloadSources(url).length, 1);
      expect(
        buildDownloadSources(url, sha256: 'a' * 64).length,
        githubMirrorPrefixes.length + 1,
      );
      expect(
        buildDownloadSources(
          'http://127.0.0.1/app.apk',
          sha256: 'a' * 64,
        ).length,
        1,
      );
    });
  });

  group('GitHub 仓库地址', () {
    test('支持 owner/repo', () {
      expect(parseGithubRepo('abc/def'), 'abc/def');
    });

    test('支持完整链接和 Releases 链接', () {
      expect(parseGithubRepo('https://github.com/abc/def'), 'abc/def');
      expect(
        parseGithubRepo('https://github.com/abc/def/releases/latest'),
        'abc/def',
      );
      expect(parseGithubRepo('github.com/abc/def.git'), 'abc/def');
    });

    test('拒绝空值和乱填', () {
      expect(parseGithubRepo(''), isNull);
      expect(parseGithubRepo('abc'), isNull);
      expect(parseGithubRepo('https://gitlab.com/abc/def'), isNull);
      expect(parseGithubRepo('../etc/passwd'), isNull);
    });

    test('内置仓库开箱即用，并且指向实际的小金库仓库', () {
      expect(
        parseGithubRepo(AppInfo.defaultUpdateUrl),
        'XueJinchen666/lzk-pocket',
      );
    });
  });
}
