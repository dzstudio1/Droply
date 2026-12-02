import 'dart:io';

import 'package:archive/archive_io.dart';

class CompressionException implements Exception {
  final String message;
  const CompressionException(this.message);

  @override
  String toString() => message;
}

class CompressionService {
  Future<String> createZip({
    required List<String> sourcePaths,
    required String destinationPath,
    bool overwrite = false,
    void Function(double progress)? onProgress,
  }) async {
    if (sourcePaths.isEmpty) {
      throw const CompressionException(
        'Selecione ao menos um arquivo ou pasta.',
      );
    }

    final destination = File(destinationPath);
    if (!destination.path.toLowerCase().endsWith('.zip')) {
      throw const CompressionException(
        'O arquivo de destino precisa terminar em .zip.',
      );
    }
    if (await destination.exists() && !overwrite) {
      throw const CompressionException('O arquivo ZIP de destino ja existe.');
    }

    await destination.parent.create(recursive: true);
    final temporary = File(
      '${destination.parent.path}${Platform.pathSeparator}.droply-${DateTime.now().microsecondsSinceEpoch}.zip',
    );
    final encoder = ZipFileEncoder();
    var closed = false;

    try {
      encoder.create(temporary.path, level: 6);
      for (var index = 0; index < sourcePaths.length; index++) {
        final sourcePath = sourcePaths[index];
        final type = await FileSystemEntity.type(
          sourcePath,
          followLinks: false,
        );
        if (type == FileSystemEntityType.file) {
          final file = File(sourcePath);
          await encoder.addFile(
            file,
            file.path.split(Platform.pathSeparator).last,
          );
        } else if (type == FileSystemEntityType.directory) {
          await encoder.addDirectory(
            Directory(sourcePath),
            includeDirName: true,
            followLinks: false,
          );
        } else {
          throw CompressionException(
            'Item nao encontrado ou tipo nao suportado: $sourcePath',
          );
        }
        onProgress?.call((index + 1) / sourcePaths.length);
      }

      await encoder.close();
      closed = true;

      if (await destination.exists()) {
        if (!overwrite) {
          throw const CompressionException(
            'O arquivo ZIP de destino ja existe.',
          );
        }
        await destination.delete();
      }
      await temporary.rename(destination.path);
      return destination.path;
    } catch (_) {
      if (!closed) {
        try {
          await encoder.close();
        } catch (_) {}
      }
      if (await temporary.exists()) await temporary.delete();
      rethrow;
    }
  }

  Future<String> extractZip({
    required String archivePath,
    required String destinationDirectory,
    bool overwrite = false,
    int maxUncompressedBytes = 10 * 1024 * 1024 * 1024,
  }) async {
    final archiveFile = File(archivePath);
    if (!await archiveFile.exists()) {
      throw const CompressionException('O arquivo ZIP nao existe.');
    }
    if (!archiveFile.path.toLowerCase().endsWith('.zip')) {
      throw const CompressionException('Somente arquivos ZIP sao aceitos.');
    }

    final destination = Directory(destinationDirectory);
    if (await destination.exists() && !overwrite) {
      throw const CompressionException('A pasta de destino ja existe.');
    }
    await destination.parent.create(recursive: true);

    final temporary = Directory(
      '${destination.parent.path}${Platform.pathSeparator}.droply-extract-${DateTime.now().microsecondsSinceEpoch}',
    );
    await temporary.create();
    Directory? backup;

    try {
      await extractFileToDisk(
        archiveFile.path,
        temporary.path,
        throwOnError: true,
        allowAbsoluteSymlinks: false,
        maxSize: maxUncompressedBytes,
      );

      if (await destination.exists()) {
        backup = Directory(
          '${destination.path}.droply-backup-${DateTime.now().microsecondsSinceEpoch}',
        );
        await destination.rename(backup.path);
      }

      await temporary.rename(destination.path);
      if (backup != null && await backup.exists()) {
        await backup.delete(recursive: true);
      }
      return destination.path;
    } catch (_) {
      if (backup != null &&
          await backup.exists() &&
          !await destination.exists()) {
        await backup.rename(destination.path);
      }
      if (await temporary.exists()) {
        await temporary.delete(recursive: true);
      }
      rethrow;
    }
  }
}
