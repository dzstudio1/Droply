import 'dart:io';

class DownloadException implements Exception {
  final String message;
  const DownloadException(this.message);

  @override
  String toString() => message;
}

class DownloadCancelledException implements Exception {
  const DownloadCancelledException();
}

class DownloadCancellationToken {
  bool _cancelled = false;
  bool get isCancelled => _cancelled;
  void cancel() => _cancelled = true;
  void throwIfCancelled() {
    if (_cancelled) throw const DownloadCancelledException();
  }
}

class DownloadProgress {
  final int receivedBytes;
  final int? totalBytes;

  const DownloadProgress({
    required this.receivedBytes,
    required this.totalBytes,
  });

  double? get fraction {
    final total = totalBytes;
    if (total == null || total <= 0) return null;
    return (receivedBytes / total).clamp(0.0, 1.0).toDouble();
  }
}

class DownloadResult {
  final String path;
  final int bytesDownloaded;
  final int statusCode;
  final Uri source;

  const DownloadResult({
    required this.path,
    required this.bytesDownloaded,
    required this.statusCode,
    required this.source,
  });
}

abstract interface class DownloadConnector {
  bool canResolve(Uri uri);
  Future<Uri> resolve(Uri uri);
}

class DownloadConnectorRegistry {
  final List<DownloadConnector> _connectors = [];

  void register(DownloadConnector connector) {
    if (!_connectors.contains(connector)) _connectors.add(connector);
  }

  void unregister(DownloadConnector connector) {
    _connectors.remove(connector);
  }

  Future<Uri> resolve(Uri uri) async {
    for (final connector in _connectors) {
      if (connector.canResolve(uri)) return connector.resolve(uri);
    }
    return uri;
  }
}

class UrlDownloader {
  final DownloadConnectorRegistry connectors;
  final HttpClient Function() clientFactory;

  UrlDownloader({
    DownloadConnectorRegistry? connectors,
    HttpClient Function()? clientFactory,
  }) : connectors = connectors ?? DownloadConnectorRegistry(),
       clientFactory = clientFactory ?? HttpClient.new;

  Future<DownloadResult> download(
    Uri source,
    String destinationPath, {
    bool overwrite = false,
    Duration timeout = const Duration(seconds: 30),
    DownloadCancellationToken? cancellation,
    void Function(DownloadProgress progress)? onProgress,
  }) async {
    final resolved = await connectors.resolve(source);
    if ((resolved.scheme != 'http' && resolved.scheme != 'https') ||
        resolved.host.isEmpty) {
      throw const DownloadException('A URL precisa usar HTTP ou HTTPS.');
    }

    final destination = File(destinationPath);
    if (await destination.exists() && !overwrite) {
      throw const DownloadException('O arquivo de destino ja existe.');
    }
    await destination.parent.create(recursive: true);

    final temporary = File(
      '${destination.path}.droply-part-${DateTime.now().microsecondsSinceEpoch}',
    );
    final token = cancellation ?? DownloadCancellationToken();
    final client = clientFactory();
    IOSink? output;

    try {
      token.throwIfCancelled();
      final request = await client.getUrl(resolved).timeout(timeout);
      request.followRedirects = true;
      final response = await request.close().timeout(timeout);

      if (response.statusCode < 200 || response.statusCode >= 300) {
        throw DownloadException(
          'O servidor respondeu HTTP ${response.statusCode}.',
        );
      }

      final total = response.contentLength >= 0 ? response.contentLength : null;
      var received = 0;
      output = temporary.openWrite();

      await for (final chunk in response) {
        token.throwIfCancelled();
        output.add(chunk);
        received += chunk.length;
        onProgress?.call(
          DownloadProgress(receivedBytes: received, totalBytes: total),
        );
      }

      token.throwIfCancelled();
      await output.flush();
      await output.close();
      output = null;

      if (await destination.exists()) {
        if (!overwrite) {
          throw const DownloadException('O arquivo de destino ja existe.');
        }
        await destination.delete();
      }

      await temporary.rename(destination.path);
      return DownloadResult(
        path: destination.path,
        bytesDownloaded: received,
        statusCode: response.statusCode,
        source: resolved,
      );
    } catch (_) {
      if (output != null) await output.close();
      if (await temporary.exists()) await temporary.delete();
      rethrow;
    } finally {
      client.close(force: true);
    }
  }
}
