import 'dart:io';

import 'package:flutter_test/flutter_test.dart';
import 'package:droply_app/features/downloader/data/url_downloader.dart';

class _TestConnector implements DownloadConnector {
  final Uri target;

  _TestConnector(this.target);

  @override
  bool canResolve(Uri uri) => uri.scheme == 'droply-test';

  @override
  Future<Uri> resolve(Uri uri) async => target;
}

void main() {
  late HttpServer server;
  late Directory root;
  late UrlDownloader downloader;

  setUp(() async {
    root = await Directory.systemTemp.createTemp('droply-download-');
    server = await HttpServer.bind(InternetAddress.loopbackIPv4, 0);
    server.listen((request) async {
      if (request.uri.path == '/missing') {
        request.response.statusCode = HttpStatus.notFound;
        await request.response.close();
        return;
      }
      final bytes = <int>[68, 114, 111, 112, 108, 121];
      request.response.headers.contentLength = bytes.length;
      request.response.add(bytes);
      await request.response.close();
    });
    downloader = UrlDownloader();
  });

  tearDown(() async {
    await server.close(force: true);
    if (await root.exists()) await root.delete(recursive: true);
  });

  Uri source() => Uri(
    scheme: 'http',
    host: server.address.address,
    port: server.port,
    path: '/file',
  );

  String destination(String name) => root.uri.resolve(name).toFilePath();

  test('baixa URL HTTP, grava arquivo e informa progresso', () async {
    DownloadProgress? lastProgress;
    final result = await downloader.download(
      source(),
      destination('download.bin'),
      onProgress: (progress) => lastProgress = progress,
    );

    expect(result.statusCode, HttpStatus.ok);
    expect(result.bytesDownloaded, 6);
    expect(await File(result.path).readAsBytes(), <int>[
      68,
      114,
      111,
      112,
      108,
      121,
    ]);
    expect(lastProgress?.receivedBytes, 6);
    expect(lastProgress?.fraction, 1);
  });

  test('recusa esquemas que nao sejam HTTP ou HTTPS', () async {
    await expectLater(
      downloader.download(Uri.parse('file:///etc/passwd'), destination('x')),
      throwsA(isA<DownloadException>()),
    );
  });

  test('nao sobrescreve arquivo existente sem permissao', () async {
    final target = File(destination('existente.bin'));
    await target.writeAsString('original');

    await expectLater(
      downloader.download(source(), target.path),
      throwsA(isA<DownloadException>()),
    );

    expect(await target.readAsString(), 'original');
  });

  test('preserva destino quando o servidor retorna erro HTTP', () async {
    final target = File(destination('protegido.bin'));
    await target.writeAsString('original');
    final missing = source().replace(path: '/missing');

    await expectLater(
      downloader.download(missing, target.path, overwrite: true),
      throwsA(isA<DownloadException>()),
    );

    expect(await target.readAsString(), 'original');
  });

  test('cancela download e remove arquivo temporario', () async {
    final token = DownloadCancellationToken();
    final target = destination('cancelado.bin');

    await expectLater(
      downloader.download(
        source(),
        target,
        cancellation: token,
        onProgress: (_) => token.cancel(),
      ),
      throwsA(isA<DownloadCancelledException>()),
    );

    expect(await File(target).exists(), isFalse);
    expect(
      await root
          .list()
          .where((entity) => entity.path.contains('.droply-part-'))
          .isEmpty,
      isTrue,
    );
  });

  test('permite que conectores resolvam URLs antes do download', () async {
    final registry = DownloadConnectorRegistry()
      ..register(_TestConnector(source()));
    final connectedDownloader = UrlDownloader(connectors: registry);
    final result = await connectedDownloader.download(
      Uri.parse('droply-test://provider/resource'),
      destination('connector.bin'),
    );

    expect(result.source, source());
    expect(await File(result.path).exists(), isTrue);
  });
}
