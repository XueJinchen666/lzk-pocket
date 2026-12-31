import 'dart:io';

import 'package:crypto/crypto.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:pocket/services/update_models.dart';
import 'package:pocket/services/update_service_io.dart';

// 用一个本地小 HTTP 服务模拟支持 Range 的下载线路，避免测试依赖外网。
Future<HttpServer> _startRangeServer(List<int> payload, {required bool range}) {
  return HttpServer.bind(InternetAddress.loopbackIPv4, 0).then((server) {
    server.listen((request) async {
      final response = request.response;
      if (!request.uri.path.endsWith('/app.apk')) {
        response.statusCode = HttpStatus.notFound;
        await response.close();
        return;
      }
      response.headers.set(HttpHeaders.acceptRangesHeader, 'bytes');
      if (!range) {
        response.headers.contentLength = payload.length;
        response.add(payload);
        await response.close();
        return;
      }
      final header = request.headers.value(HttpHeaders.rangeHeader);
      final match = header == null
          ? null
          : RegExp(r'bytes=(\d+)-(\d*)').firstMatch(header);
      if (match == null) {
        response.headers.contentLength = payload.length;
        response.add(payload);
        await response.close();
        return;
      }
      final start = int.parse(match.group(1)!);
      var end = match.group(2)!.isEmpty
          ? payload.length - 1
          : int.parse(match.group(2)!);
      if (end >= payload.length) end = payload.length - 1;
      final part = payload.sublist(start, end + 1);
      response.statusCode = HttpStatus.partialContent;
      response.headers.set(
        HttpHeaders.contentRangeHeader,
        'bytes $start-$end/${payload.length}',
      );
      response.headers.contentLength = part.length;
      response.add(part);
      await response.close();
    });
    return server;
  });
}

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();
  // flutter_test 默认把 HttpClient 替换成返回 400 的假实现；
  // 这个测试连的是本机临时 HTTP 服务，需要恢复真实网络。
  HttpOverrides.global = null;
  final payload = List<int>.generate(1600 * 1024, (i) => (i * 31 + 7) & 0xff);
  final digest = sha256.convert(payload).toString();

  UpdateInfo infoFor(int port, {bool hash = true}) => UpdateInfo(
    version: '9.9.9',
    tag: 'v9.9.9',
    notes: '',
    apkUrl: 'http://127.0.0.1:$port/app.apk',
    apkSize: payload.length,
    htmlUrl: 'http://127.0.0.1:$port/',
    buildNumber: 99,
    sha256: hash ? digest : '',
  );

  test('支持 Range 的线路会分段下载并通过 SHA-256 校验', () async {
    final server = await _startRangeServer(payload, range: true);
    try {
      final info = infoFor(server.port);
      final result = await UpdateService.download(info);
      final file = File(result.path);
      expect(result.bytes, payload.length);
      expect(await file.length(), payload.length);
      expect(sha256.convert(await file.readAsBytes()).toString(), digest);
      // 再次下载同一个 build 会直接复用校验通过的文件。
      var progress = 0.0;
      final again = await UpdateService.download(
        info,
        onProgress: (value) => progress = value,
      );
      expect(again.path, result.path);
      expect(progress, 1.0);
      await file.delete();
    } finally {
      await server.close(force: true);
    }
  });

  test('不支持 Range 的线路也能完整下载并校验', () async {
    final server = await _startRangeServer(payload, range: false);
    try {
      final info = infoFor(server.port);
      final result = await UpdateService.download(info);
      final file = File(result.path);
      expect(result.bytes, payload.length);
      expect(sha256.convert(await file.readAsBytes()).toString(), digest);
      await file.delete();
    } finally {
      await server.close(force: true);
    }
  });

  test('SHA-256 不对的文件会被丢弃，不会交给安装器', () async {
    final server = await _startRangeServer(payload, range: true);
    try {
      final info = infoFor(server.port, hash: false);
      final bad = UpdateInfo(
        version: info.version,
        tag: info.tag,
        notes: info.notes,
        apkUrl: info.apkUrl,
        apkSize: info.apkSize,
        htmlUrl: info.htmlUrl,
        buildNumber: 98,
        sha256: '0' * 64,
      );
      await expectLater(
        UpdateService.download(bad),
        throwsA(isA<UpdateException>()),
      );
    } finally {
      await server.close(force: true);
    }
  });
}
