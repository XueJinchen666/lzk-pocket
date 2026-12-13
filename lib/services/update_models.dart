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
  });

  final String version;
  final String tag;
  final String notes;
  final String apkUrl;
  final int apkSize;
  final String htmlUrl;

  bool get isNewerThanCurrent =>
      compareVersions(version, AppInfo.version) > 0;

  String get sizeLabel {
    if (apkSize <= 0) return '';
    return '${(apkSize / 1024 / 1024).toStringAsFixed(1)} MB';
  }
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
