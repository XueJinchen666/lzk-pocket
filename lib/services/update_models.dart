import '../app_info.dart';

/// GitHub Release 里和更新有关的信息。
class UpdateInfo {
  const UpdateInfo({
    required this.version,
    required this.tag,
    required this.notes,
    required this.apkUrl,
    required this.apkSize,
    required this.htmlUrl,
    this.buildNumber = 0,
    this.sha256 = '',
  });

  final String version;
  final String tag;
  final String notes;
  final String apkUrl;
  final int apkSize;
  final String htmlUrl;
  final int buildNumber;
  final String sha256;

  bool get isNewerThanCurrent {
    final versionOrder = compareVersions(version, AppInfo.version);
    if (versionOrder != 0) return versionOrder > 0;
    // 版本名字保持不变时，用 release 正文中的构建号判断是否更新。
    // 旧版 App 不认识这个标记，仍然只比较版本名，不受影响。
    final current = int.tryParse(AppInfo.buildNumber) ?? 0;
    return buildNumber > 0 && buildNumber > current;
  }

  String get sizeLabel {
    if (apkSize <= 0) return '';
    return '${(apkSize / 1024 / 1024).toStringAsFixed(1)} MB';
  }
}

/// 一次可尝试的 APK 下载地址。GitHub 直连永远排在第一位；
/// 只有在有 SHA-256 可校验时才加入第三方加速线路。
class DownloadSource {
  const DownloadSource({required this.label, required this.url});

  final String label;
  final String url;
}

/// 社区维护的 GitHub Release 文件加速前缀。只是搬运官方 Release 的
/// 同一个文件，下载后会再用 GitHub API 给出的 SHA-256 校验，对不上就丢弃。
const List<String> githubMirrorPrefixes = [
  'https://gh.monlor.com/',
  'https://fastgit.cc/',
  'https://ghproxy.monkeyray.net/',
  'https://wget.la/',
  'https://ghproxy.net/',
  'https://gh-proxy.com/',
  'https://ghfast.top/',
  'https://github.moeyy.xyz/',
  'https://gh-proxy.org/',
  'https://edgeone.gh-proxy.org/',
];

List<DownloadSource> buildDownloadSources(String apkUrl, {String sha256 = ''}) {
  final sources = <DownloadSource>[
    DownloadSource(label: 'GitHub 直连', url: apkUrl),
  ];
  final uri = Uri.tryParse(apkUrl);
  final hash = sha256.trim().toLowerCase();
  if (RegExp(r'^[0-9a-f]{64}$').hasMatch(hash) &&
      uri != null &&
      uri.scheme == 'https' &&
      uri.host.toLowerCase() == 'github.com') {
    for (var i = 0; i < githubMirrorPrefixes.length; i++) {
      sources.add(
        DownloadSource(
          label: '加速线路 ${i + 1}',
          url: '${githubMirrorPrefixes[i]}$apkUrl',
        ),
      );
    }
  }
  return sources;
}

/// Release 正文里用 HTML 注释藏一个构建号，GitHub 页面不会显示它。
final RegExp _buildMarker = RegExp(r'<!--\s*xiaojinku-build:\s*(\d+)\s*-->');

int parseBuildNumber(String notes) {
  final match = _buildMarker.firstMatch(notes);
  return int.tryParse(match?.group(1) ?? '') ?? 0;
}

String cleanReleaseNotes(String notes) {
  return notes.replaceAll(_buildMarker, '').trim();
}

/// GitHub 新版 Asset 的 `digest` 字段是 `sha256:<hex>`。
String parseAssetSha256(Object? digest) {
  final value = (digest ?? '').toString().trim().toLowerCase();
  if (value.startsWith('sha256:')) return value.substring(7);
  return value.length == 64 && RegExp(r'^[0-9a-f]{64}$').hasMatch(value)
      ? value
      : '';
}

class DownloadedUpdate {
  const DownloadedUpdate({required this.path, required this.bytes});

  final String path;
  final int bytes;
}

class UpdateException implements Exception {
  const UpdateException(this.message);

  final String message;

  @override
  String toString() => message;
}

/// 把 v1.2.0 / 1.2.0+3 / 1.2.0-beta 统一成 1.2.0。
String normalizeVersion(String raw) {
  var value = raw.trim();
  if (value.startsWith('v') || value.startsWith('V')) {
    value = value.substring(1);
  }
  value = value.split('+').first;
  value = value.split('-').first;
  return value;
}

/// 数字段比较：1.10 > 1.9，缺的段按 0 处理。
int compareVersions(String a, String b) {
  final left = normalizeVersion(a).split('.');
  final right = normalizeVersion(b).split('.');
  final length = left.length > right.length ? left.length : right.length;
  for (var i = 0; i < length; i++) {
    final x = i < left.length ? int.tryParse(left[i]) ?? 0 : 0;
    final y = i < right.length ? int.tryParse(right[i]) ?? 0 : 0;
    if (x != y) return x.compareTo(y);
  }
  return 0;
}

/// 支持这些写法：
/// - owner/repo
/// - https://github.com/owner/repo
/// - https://github.com/owner/repo/releases/latest
/// - github.com/owner/repo.git
String? parseGithubRepo(String raw) {
  var value = raw.trim();
  if (value.isEmpty) return null;

  final uri = Uri.tryParse(value);
  if (uri != null && uri.hasScheme) {
    if (uri.scheme != 'http' && uri.scheme != 'https') return null;
    if (uri.host.toLowerCase() != 'github.com') return null;
    value = uri.path;
  } else {
    value = value.replaceFirst(
      RegExp(r'^(www\.)?github\.com/', caseSensitive: false),
      '',
    );
  }

  value = value.replaceAll(RegExp(r'^/+|/+$'), '');
  if (value.isEmpty) return null;

  final parts = value.split('/');
  if (parts.length < 2) return null;

  final owner = parts[0];
  var repo = parts[1];
  if (repo.endsWith('.git')) {
    repo = repo.substring(0, repo.length - 4);
  }
  final valid = RegExp(r'^[A-Za-z0-9_.-]+$');
  if (!valid.hasMatch(owner) || !valid.hasMatch(repo)) return null;
  if (owner.contains('.') || owner == '.' || owner == '..') return null;
  if (repo == '.' || repo == '..') return null;
  return '$owner/$repo';
}
