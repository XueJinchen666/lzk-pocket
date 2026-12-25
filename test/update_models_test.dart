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
