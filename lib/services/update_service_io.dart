import 'dart:async';
import 'dart:convert';
import 'dart:io';

import 'package:flutter/services.dart';

import '../app_info.dart';
import 'update_models.dart';

/// 只在 Android / 桌面端编译；Web 走 update_service_stub.dart。
class UpdateService {
  static const MethodChannel _installChannel = MethodChannel(
    'com.lizhengkun.pocket/install',
  );

  static const String _userAgent =
      'XiaoJinKu/${AppInfo.version} (+https://github.com/XueJinchen666/lzk-pocket)';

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

      final notes = map['body']?.toString().trim() ?? '';
      return UpdateInfo(
        version: version,
        tag: tag,
        notes: notes.isEmpty ? '这次更新没有写说明' : notes,
        apkUrl: apkUrl,
        apkSize: (apk['size'] as num?)?.toInt() ?? 0,
        htmlUrl: map['html_url']?.toString() ?? '',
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
  static Future<DownloadedUpdate> download(
    UpdateInfo info, {
    void Function(double progress)? onProgress,
  }) async {
    final client = HttpClient()
      ..connectionTimeout = const Duration(seconds: 15);
    try {
      final request = await client.getUrl(Uri.parse(info.apkUrl));
      request.headers.set(HttpHeaders.userAgentHeader, _userAgent);
      final response = await request.close().timeout(
        const Duration(seconds: 30),
      );
      if (response.statusCode != 200) {
        throw UpdateException('下载失败，GitHub 返回 ${response.statusCode}');
      }

      final total = response.contentLength > 0
          ? response.contentLength
          : info.apkSize;
      final dir = await _downloadDir();
      final file = File('${dir.path}/xiaojinku-${info.version}.apk');
      if (await file.exists()) {
        await file.delete();
      }

      final sink = file.openWrite();
      var received = 0;
      try {
        await for (final chunk in response.timeout(
          const Duration(seconds: 40),
        )) {
          sink.add(chunk);
          received += chunk.length;
          if (total > 0) {
            onProgress?.call((received / total).clamp(0.0, 1.0));
          }
        }
      } finally {
        await sink.close();
      }

      if (received < 1024 * 1024) {
        throw const UpdateException('APK 文件不完整，重新下载一次');
      }
      if (info.apkSize > 0 && received != info.apkSize) {
        throw const UpdateException('APK 文件没有下载完整，重新下载一次');
      }
      return DownloadedUpdate(path: file.path, bytes: received);
    } on UpdateException {
      rethrow;
    } on SocketException {
      throw const UpdateException('下载时断网了，检查一下网络');
    } on TimeoutException {
      throw const UpdateException('下载超时，换个网络再试');
    } finally {
      client.close(force: true);
    }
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
