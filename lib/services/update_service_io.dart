import 'dart:async';
import 'dart:convert';
import 'dart:io';

import 'package:crypto/crypto.dart';
import 'package:flutter/services.dart';

import '../app_info.dart';
import 'update_models.dart';

/// 只在 Android / 桌面端编译；Web 走 update_service_stub.dart。
class UpdateService {
  static const MethodChannel _installChannel = MethodChannel(
    'com.xiaojinku.ledger/install',
  );

  static const String _userAgent = 'XiaoJinKu/${AppInfo.version}';

  /// 安卓的临时目录由系统统一管理。优先问原生要 App 自己的 cache 目录，
  /// 拿不到时再退回 Dart 的 systemTemp，避免某些机型写入失败。
  static Future<Directory> _downloadDir() async {
    try {
      final path = await _installChannel.invokeMethod<String>('cacheDir');
      if (path != null && path.trim().isNotEmpty) {
        final dir = Directory(path);
        if (!await dir.exists()) await dir.create(recursive: true);
        return dir;
      }
    } catch (_) {
      // 非安卓环境、通道不可用或原生返回值异常时，继续用 Dart 的兜底目录。
    }
    return Directory.systemTemp;
  }

  /// 读取 GitHub 仓库的最新 Release。
  ///
  /// [input] 可以是 owner/repo，也可以是仓库地址或 Releases 地址。
  static Future<UpdateInfo?> check(String input) async {
    final repo = parseGithubRepo(input);
    if (repo == null) {
      throw const UpdateException('仓库地址看不懂，填 owner/repo 或 GitHub 链接');
    }

    final client = HttpClient()
      ..connectionTimeout = const Duration(seconds: 15);
    try {
      final uri = Uri.https('api.github.com', '/repos/$repo/releases/latest');
      final request = await client.getUrl(uri);
      request.headers.set(HttpHeaders.userAgentHeader, _userAgent);
      request.headers.set(
        HttpHeaders.acceptHeader,
        'application/vnd.github+json',
      );
      final response = await request.close().timeout(
        const Duration(seconds: 25),
      );
      final body = await response.transform(utf8.decoder).join();

      if (response.statusCode == 404) {
        throw const UpdateException('这个仓库还没有发布 Release');
      }
      if (response.statusCode == 403) {
        throw const UpdateException('GitHub 暂时限制了请求，过一会儿再试');
      }
      if (response.statusCode != 200) {
        throw UpdateException('GitHub 返回 ${response.statusCode}，稍后再试');
      }

      final decoded = jsonDecode(body);
      if (decoded is! Map) {
        throw const UpdateException('GitHub 返回的内容看不懂');
      }
      final map = Map<String, dynamic>.from(decoded);
      final tag = map['tag_name']?.toString().trim() ?? '';
      final version = normalizeVersion(tag);
      if (version.isEmpty) {
        throw const UpdateException('这个 Release 没有版本号');
      }

      final assets = map['assets'];
      if (assets is! List || assets.isEmpty) {
        throw const UpdateException('这个 Release 里没有可下载的文件');
      }

      final apkAssets = assets
          .whereType<Map>()
          .where(
            (asset) =>
                asset['name']?.toString().toLowerCase().endsWith('.apk') ==
                true,
          )
          .map((asset) => Map<String, dynamic>.from(asset))
          .toList();
      if (apkAssets.isEmpty) {
        throw const UpdateException('这个 Release 里没有 APK 文件');
      }

      apkAssets.sort((a, b) {
        final an = a['name']?.toString() ?? '';
        final bn = b['name']?.toString() ?? '';
        final aPreferred =
            an.contains('app-release') || an.contains('xiaojinku');
        final bPreferred =
            bn.contains('app-release') || bn.contains('xiaojinku');
        if (aPreferred != bPreferred) return aPreferred ? -1 : 1;
        return 0;
      });
      final apk = apkAssets.first;
      final apkUrl = apk['browser_download_url']?.toString() ?? '';
      if (apkUrl.isEmpty) {
        throw const UpdateException('APK 下载地址是空的');
      }

      final rawNotes = map['body']?.toString() ?? '';
      final notes = cleanReleaseNotes(rawNotes);
      return UpdateInfo(
        version: version,
        tag: tag,
        notes: notes.isEmpty ? '这次更新没有写说明' : notes,
        apkUrl: apkUrl,
        apkSize: (apk['size'] as num?)?.toInt() ?? 0,
        htmlUrl: map['html_url']?.toString() ?? '',
        buildNumber: parseBuildNumber(rawNotes),
        sha256: parseAssetSha256(apk['digest']),
      );
    } on UpdateException {
      rethrow;
    } on SocketException {
      throw const UpdateException('网络不通，连不上 GitHub');
    } on TimeoutException {
      throw const UpdateException('GitHub 响应太慢，稍后再试');
    } on HandshakeException {
      throw const UpdateException('和 GitHub 的安全连接失败了');
    } on FormatException {
      throw const UpdateException('GitHub 返回的内容看不懂');
    } finally {
      client.close(force: true);
    }
  }

  /// 下载到临时目录；Android 原生安装时会再复制进 cache。
  ///
  /// 会同时给 GitHub 直连和所有加速线路测速，选实测最快的一条。
  /// 支持的线路会用最多 16 路分段并行下载、断点续传；下完一定会用
  /// GitHub API 给出的 SHA-256 校验，所以加速线路也换不掉官方 APK。
  static Future<DownloadedUpdate> download(
    UpdateInfo info, {
    void Function(double progress)? onProgress,
    void Function(String status)? onStatus,
    bool Function()? isCancelled,
  }) async {
    bool cancelled() => isCancelled?.call() ?? false;
    if (cancelled()) throw const UpdateException('已取消下载');

    final dir = await _downloadDir();
    final buildSuffix = info.buildNumber > 0 ? '-b${info.buildNumber}' : '';
    final file = File('${dir.path}/xiaojinku-${info.version}$buildSuffix.apk');
    if (await file.exists()) {
      // 同一个 build 之前下好过且校验通过，直接复用，省流量。
      if (await _isValidFile(file, info.apkSize, info.sha256)) {
        onProgress?.call(1);
        return DownloadedUpdate(path: file.path, bytes: await file.length());
      }
      await _deleteIfExists(file);
    }

    final sources = buildDownloadSources(info.apkUrl, sha256: info.sha256);
    final tried = <String>{};
    UpdateException? lastError;

    onStatus?.call('正在寻找最快的下载线路…');
    while (tried.length < sources.length) {
      if (cancelled()) throw const UpdateException('已取消下载');
      final remaining = sources
          .where((source) => !tried.contains(source.url))
          .toList();
      final probe = await _pickBestProbe(remaining, info.apkSize, cancelled);
      if (probe == null) break;
      tried.add(probe.source.url);

      if (cancelled()) throw const UpdateException('已取消下载');
      onStatus?.call('正在用 ${probe.source.label} 下载…');
      try {
        await _downloadWithProbe(probe, file, info, onProgress, cancelled);
        final bytes = await file.length();
        onProgress?.call(1);
        return DownloadedUpdate(path: file.path, bytes: bytes);
      } on _DownloadCancelled {
        await _deleteIfExists(file);
        throw const UpdateException('已取消下载');
      } on _SourceTooSlow {
        lastError = const UpdateException('这条线路太慢，已自动换下一条');
        await _deleteIfExists(file);
      } on UpdateException catch (error) {
        lastError = error;
        await _deleteIfExists(file);
      } catch (error) {
        lastError = UpdateException(_friendlyDownloadError(error));
        await _deleteIfExists(file);
      }
    }

    if (cancelled()) throw const UpdateException('已取消下载');
    throw lastError ?? const UpdateException('下载线路都连不上，请检查网络，或者用浏览器下载');
  }

  /// 调起系统安装器。第一次会要求允许“安装未知应用”。
  static Future<bool> install(String path) async {
    try {
      final result = await _installChannel.invokeMethod<bool>(
        'installApk',
        <String, dynamic>{'path': path},
      );
      return result ?? true;
    } on PlatformException catch (error) {
      if (error.code == 'NEED_PERMISSION') {
        throw const UpdateException('去系统设置里允许小金库安装应用，再回来试一次');
      }
      throw UpdateException(error.message ?? '安装器打不开，重试一次');
    } on MissingPluginException {
      throw const UpdateException('当前环境不支持安装 APK');
    }
  }
}

// 具体下载线路实现都放在文件底部，避免干扰上面“检查更新 / 安装”的阅读。

const Duration _connectTimeout = Duration(seconds: 5);
const Duration _headerTimeout = Duration(seconds: 8);
const Duration _idleTimeout = Duration(seconds: 8);
const int _probeBytes = 128 * 1024;
const int _minProbeBytes = 16 * 1024;
const Duration _probeDeadline = Duration(milliseconds: 1800);
const Duration _probeGrace = Duration(milliseconds: 2200);
const Duration _probeHardLimit = Duration(seconds: 8);
const int _minApkBytes = 1024 * 1024;
const int _maxSegments = 16;
const Set<int> _redirectCodes = {301, 302, 303, 307, 308};

class _DownloadCancelled implements Exception {
  const _DownloadCancelled();
}

class _RangeAborted implements Exception {
  const _RangeAborted();
}

/// 一条线路如果连续 6 秒的平均速度还不到 48 KB/s，就把它当成“卡住”，
/// 主动断开去试下一条；否则慢速镜像会拖很久也不报错。
class _SourceTooSlow implements Exception {
  const _SourceTooSlow();
}

class _TransferWatch {
  static const int _minBytesPerSecond = 48 * 1024;
  static const Duration _grace = Duration(seconds: 6);

  final Stopwatch _clock = Stopwatch()..start();
  int _bytes = 0;

  void add(int count) {
    _bytes += count;
    final elapsed = _clock.elapsed;
    if (elapsed < _grace) return;
    final perSecond = _bytes / (elapsed.inMilliseconds / 1000);
    if (perSecond < _minBytesPerSecond) {
      throw const _SourceTooSlow();
    }
  }
}

class _Probe {
  const _Probe({
    required this.source,
    required this.total,
    required this.supportsRange,
    required this.bytesPerSecond,
  });

  final DownloadSource source;
  final int total;
  final bool supportsRange;
  final double bytesPerSecond;
}

HttpClient _newClient() {
  return HttpClient()
    ..connectionTimeout = _connectTimeout
    ..autoUncompress = false
    ..idleTimeout = const Duration(seconds: 5);
}

/// 自己处理重定向，这样 Range 头不会在跳转时被丢掉。
Future<HttpClientResponse> _openResponse(
  HttpClient client,
  Uri uri, {
  String? range,
}) async {
  var current = uri;
  for (var hop = 0; hop < 6; hop++) {
    final request = await client.getUrl(current).timeout(_headerTimeout);
    request.followRedirects = false;
    request.headers.set(HttpHeaders.userAgentHeader, UpdateService._userAgent);
    request.headers.set(HttpHeaders.acceptEncodingHeader, 'identity');
    if (range != null) request.headers.set(HttpHeaders.rangeHeader, range);
    final response = await request.close().timeout(_headerTimeout);
    if (_redirectCodes.contains(response.statusCode)) {
      final location = response.headers.value(HttpHeaders.locationHeader);
      try {
        await response.drain<void>().timeout(const Duration(seconds: 3));
      } catch (_) {
        // 重定向响应体读不读得到都不影响跳转。
      }
      if (location == null || location.isEmpty) {
        throw const HttpException('empty redirect');
      }
      current = current.resolve(location);
      continue;
    }
    return response;
  }
  throw const HttpException('too many redirects');
}

/// 先读几 KB，确认线路真的能出数据，并问清楚是否支持分段。
Future<_Probe?> _probeSource(
  DownloadSource source,
  int expectedSize,
  bool Function() cancelled,
) async {
  final client = _newClient();
  final clock = Stopwatch()..start();
  try {
    final response = await _openResponse(
      client,
      Uri.parse(source.url),
      range: 'bytes=0-${_probeBytes - 1}',
    );
    final status = response.statusCode;
    var total = 0;
    var supportsRange = false;
    if (status == 206) {
      final contentRange =
          response.headers.value(HttpHeaders.contentRangeHeader) ?? '';
      final match = RegExp(
        r'bytes\s+(\d+)-(\d+)/(\d+|\*)',
        caseSensitive: false,
      ).firstMatch(contentRange);
      if (match != null && match.group(1) == '0') {
        final parsed = int.tryParse(match.group(3) ?? '') ?? 0;
        total = parsed > 0 ? parsed : expectedSize;
        supportsRange = total > 0;
      }
    } else if (status == 200) {
      total = response.contentLength > 0
          ? response.contentLength
          : expectedSize;
      supportsRange = false;
    } else {
      return null;
    }
    if (expectedSize > 0 && total != expectedSize) return null;
    if (total < _minApkBytes) return null;

    var got = 0;
    final deadline = Stopwatch()..start();
    await for (final chunk in response.timeout(_idleTimeout)) {
      got += chunk.length;
      if (got >= _probeBytes || deadline.elapsed > _probeDeadline) break;
    }
    if (got < _minProbeBytes || cancelled()) return null;
    final seconds = clock.elapsedMicroseconds / 1000000.0;
    if (seconds <= 0) return null;
    return _Probe(
      source: source,
      total: total,
      supportsRange: supportsRange,
      bytesPerSecond: got / seconds,
    );
  } catch (_) {
    return null;
  } finally {
    client.close(force: true);
  }
}

/// 按“实测速度”给线路排序。支持分段的线路能用多路并发把带宽吃满，
/// 所以单线程线路的分数会打个折；直连不再被特殊照顾，慢就换快的。
double _probeScore(_Probe probe) {
  return probe.bytesPerSecond * (probe.supportsRange ? 1.0 : 0.5);
}

_Probe? _bestProbe(List<_Probe> probes) {
  if (probes.isEmpty) return null;
  final sorted = List<_Probe>.of(probes)
    ..sort((a, b) => _probeScore(b).compareTo(_probeScore(a)));
  return sorted.first;
}

/// 同时探测所有候选线路，给每条线路一小段测速时间。
///
/// 最快的线路通常几百毫秒就能测完；有线路成功后最多再等 2.2 秒，
/// 避免被连不上的镜像拖慢。若 2.2 秒内一个都没通过，则最多等到 8 秒。
Future<_Probe?> _pickBestProbe(
  List<DownloadSource> sources,
  int expectedSize,
  bool Function() cancelled,
) {
  if (sources.isEmpty) return Future<_Probe?>.value();
  final completer = Completer<_Probe?>();
  final found = <_Probe>[];
  var outstanding = sources.length;
  late final Timer graceTimer;
  late final Timer hardTimer;

  void finish() {
    if (completer.isCompleted) return;
    completer.complete(_bestProbe(found));
  }

  graceTimer = Timer(_probeGrace, () {
    if (found.isNotEmpty) finish();
  });
  hardTimer = Timer(_probeHardLimit, finish);

  for (final source in sources) {
    _probeSource(source, expectedSize, cancelled)
        .then((probe) {
          if (probe != null && !cancelled()) found.add(probe);
        })
        .catchError((_) {
          // 单条线路探测失败不影响其他线路。
        })
        .whenComplete(() {
          outstanding--;
          if (outstanding == 0) finish();
        });
  }

  return completer.future.whenComplete(() {
    graceTimer.cancel();
    hardTimer.cancel();
  });
}

int _segmentsFor(int total) {
  if (total >= 48 * 1024 * 1024) return _maxSegments;
  if (total >= 24 * 1024 * 1024) return 12;
  if (total >= 8 * 1024 * 1024) return 8;
  if (total >= 2 * 1024 * 1024) return 4;
  return 2;
}

Future<void> _downloadWithProbe(
  _Probe probe,
  File file,
  UpdateInfo info,
  void Function(double progress)? onProgress,
  bool Function() cancelled,
) async {
  final total = info.apkSize > 0 ? info.apkSize : probe.total;
  if (total < _minApkBytes) {
    throw const UpdateException('更新文件大小不对，请稍后再试');
  }
  if (probe.supportsRange) {
    await _downloadRanges(probe.source.url, file, total, onProgress, cancelled);
  } else {
    await _downloadSingle(probe.source.url, file, total, onProgress, cancelled);
  }
  await _verifyFile(file, info.apkSize, info.sha256);
}

Future<void> _downloadRanges(
  String url,
  File file,
  int total,
  void Function(double progress)? onProgress,
  bool Function() cancelled,
) async {
  final segments = _segmentsFor(total);
  final parts = List<File>.generate(
    segments,
    (i) => File('${file.path}.part$i'),
  );
  for (final part in parts) {
    await _deleteIfExists(part);
  }

  var received = 0;
  final watch = _TransferWatch();
  var lastReport = DateTime.fromMillisecondsSinceEpoch(0);
  void addBytes(int count) {
    received += count;
    watch.add(count);
    final now = DateTime.now();
    if (received >= total || now.difference(lastReport).inMilliseconds >= 120) {
      lastReport = now;
      onProgress?.call((received / total).clamp(0.0, 1.0));
    }
  }

  var abort = false;
  Future<void> runSegment(int index) async {
    try {
      final start = total * index ~/ segments;
      final end = total * (index + 1) ~/ segments - 1;
      await _downloadSegment(
        url: url,
        part: parts[index],
        start: start,
        end: end,
        onBytes: addBytes,
        isCancelled: cancelled,
        isAborted: () => abort,
      );
    } catch (_) {
      abort = true;
      rethrow;
    }
  }

  try {
    // eagerError:false 等所有分段都退出后再清理，避免还在写文件就被删。
    await Future.wait(
      List<Future<void>>.generate(segments, runSegment),
      eagerError: false,
    );
    final output = file.openWrite(mode: FileMode.write);
    try {
      for (final part in parts) {
        await output.addStream(part.openRead());
      }
      await output.flush();
    } finally {
      await output.close();
    }
  } finally {
    for (final part in parts) {
      await _deleteIfExists(part);
    }
  }
}

Future<void> _downloadSegment({
  required String url,
  required File part,
  required int start,
  required int end,
  required void Function(int) onBytes,
  required bool Function() isCancelled,
  required bool Function() isAborted,
}) async {
  final expected = end - start + 1;
  var written = 0;
  Object? lastError;
  for (var attempt = 0; attempt < 3; attempt++) {
    if (isCancelled()) throw const _DownloadCancelled();
    if (isAborted()) throw const _RangeAborted();
    final client = _newClient();
    IOSink? sink;
    try {
      final from = start + written;
      final response = await _openResponse(
        client,
        Uri.parse(url),
        range: 'bytes=$from-$end',
      );
      if (response.statusCode != 206) {
        throw HttpException('range not supported (${response.statusCode})');
      }
      final contentRange =
          response.headers.value(HttpHeaders.contentRangeHeader) ?? '';
      final match = RegExp(
        r'bytes\s+(\d+)-(\d+)/',
        caseSensitive: false,
      ).firstMatch(contentRange);
      if (match != null && int.tryParse(match.group(1) ?? '') != from) {
        throw const HttpException('range start mismatch');
      }

      sink = part.openWrite(
        mode: written == 0 ? FileMode.write : FileMode.append,
      );
      await for (final chunk in response.timeout(_idleTimeout)) {
        if (isCancelled()) throw const _DownloadCancelled();
        if (isAborted()) throw const _RangeAborted();
        sink.add(chunk);
        written += chunk.length;
        onBytes(chunk.length);
        if (written > expected) {
          throw const HttpException('range overrun');
        }
      }
      await sink.flush();
      await sink.close();
      sink = null;
      if (written != expected) {
        throw const HttpException('range incomplete');
      }
      return;
    } on _DownloadCancelled {
      rethrow;
    } on _RangeAborted {
      rethrow;
    } on _SourceTooSlow {
      rethrow;
    } catch (error) {
      lastError = error;
      try {
        await sink?.close();
      } catch (_) {
        // sink 已经关闭或断开时不用重复报错。
      }
      sink = null;
      if (written > expected) {
        await _deleteIfExists(part);
        written = 0;
      }
      if (attempt < 2) {
        await Future<void>.delayed(Duration(milliseconds: 250 * (attempt + 1)));
      }
    } finally {
      client.close(force: true);
    }
  }
  throw HttpException(lastError?.toString() ?? 'segment failed');
}

Future<void> _downloadSingle(
  String url,
  File file,
  int expectedSize,
  void Function(double progress)? onProgress,
  bool Function() cancelled,
) async {
  Object? lastError;
  for (var attempt = 0; attempt < 3; attempt++) {
    if (cancelled()) throw const _DownloadCancelled();
    final client = _newClient();
    IOSink? sink;
    try {
      final response = await _openResponse(client, Uri.parse(url));
      if (response.statusCode != 200) {
        throw HttpException('HTTP ${response.statusCode}');
      }
      final total = expectedSize > 0
          ? expectedSize
          : (response.contentLength > 0 ? response.contentLength : 0);
      if (total < _minApkBytes) {
        throw const HttpException('unknown size');
      }
      sink = file.openWrite(mode: FileMode.write);
      var received = 0;
      final watch = _TransferWatch();
      var lastReport = DateTime.fromMillisecondsSinceEpoch(0);
      await for (final chunk in response.timeout(_idleTimeout)) {
        if (cancelled()) throw const _DownloadCancelled();
        sink.add(chunk);
        received += chunk.length;
        watch.add(chunk.length);
        final now = DateTime.now();
        if (received >= total ||
            now.difference(lastReport).inMilliseconds >= 120) {
          lastReport = now;
          onProgress?.call((received / total).clamp(0.0, 1.0));
        }
        if (received > total) {
          throw const HttpException('too many bytes');
        }
      }
      await sink.flush();
      await sink.close();
      sink = null;
      if (received != total) {
        throw const HttpException('incomplete download');
      }
      return;
    } on _DownloadCancelled {
      rethrow;
    } on _SourceTooSlow {
      rethrow;
    } catch (error) {
      lastError = error;
      try {
        await sink?.close();
      } catch (_) {
        // 忽略关闭失败，下面会删掉半截文件重来。
      }
      sink = null;
      await _deleteIfExists(file);
      if (attempt < 2) {
        await Future<void>.delayed(Duration(milliseconds: 300 * (attempt + 1)));
      }
    } finally {
      client.close(force: true);
    }
  }
  throw HttpException(lastError?.toString() ?? 'download failed');
}

Future<void> _verifyFile(
  File file,
  int expectedSize,
  String expectedSha,
) async {
  final length = await file.length();
  if (length < _minApkBytes) {
    throw const UpdateException('APK 文件不完整，请重新下载');
  }
  if (expectedSize > 0 && length != expectedSize) {
    throw const UpdateException('APK 大小对不上，已丢弃，请重新下载');
  }
  final hash = expectedSha.trim().toLowerCase();
  if (hash.length == 64) {
    final actual = await sha256.bind(file.openRead()).first;
    if (actual.toString() != hash) {
      throw const UpdateException('APK 校验没通过，已丢弃，请重新下载');
    }
  }
}

Future<bool> _isValidFile(
  File file,
  int expectedSize,
  String expectedSha,
) async {
  try {
    await _verifyFile(file, expectedSize, expectedSha);
    return true;
  } catch (_) {
    return false;
  }
}

Future<void> _deleteIfExists(File file) async {
  try {
    if (await file.exists()) await file.delete();
  } catch (_) {
    // 清理失败不覆盖真正的下载错误。
  }
}

String _friendlyDownloadError(Object error) {
  if (error is TimeoutException) return '下载超时，网络可能不稳定，再试一次';
  if (error is SocketException) return '下载时断网了，检查一下网络再试';
  if (error is HandshakeException) return '安全连接失败了，检查网络后再试';
  return '下载没有完成，换条线路再试';
}
