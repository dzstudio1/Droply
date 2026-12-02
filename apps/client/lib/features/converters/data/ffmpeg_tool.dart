import 'dart:io';

class ConversionException implements Exception {
  final String message;
  const ConversionException(this.message);

  @override
  String toString() => message;
}

class FfmpegTool {
  final String executable;

  const FfmpegTool({this.executable = 'ffmpeg'});

  Future<bool> isAvailable() async {
    try {
      final result = await Process.run(executable, ['-version']);
      return result.exitCode == 0;
    } on ProcessException {
      return false;
    }
  }

  Future<String> convertFile({
    required String sourcePath,
    required String destinationPath,
    required Set<String> allowedExtensions,
    List<String> outputArguments = const [],
    bool overwrite = false,
  }) async {
    final source = File(sourcePath);
    if (!await source.exists()) {
      throw const ConversionException('O arquivo de origem nao existe.');
    }

    final destination = File(destinationPath);
    final name = destination.path.split(Platform.pathSeparator).last;
    final dot = name.lastIndexOf('.');
    final extension = dot < 0 ? '' : name.substring(dot).toLowerCase();
    if (!allowedExtensions.contains(extension)) {
      throw ConversionException('Formato de destino nao suportado: $extension');
    }

    final sourceAbsolute = source.absolute.path;
    final destinationAbsolute = destination.absolute.path;
    final samePath = Platform.isWindows
        ? sourceAbsolute.toLowerCase() == destinationAbsolute.toLowerCase()
        : sourceAbsolute == destinationAbsolute;
    if (samePath) {
      throw const ConversionException(
        'O arquivo de origem e o destino precisam ser diferentes.',
      );
    }

    if (await destination.exists() && !overwrite) {
      throw const ConversionException('O arquivo de destino ja existe.');
    }

    await destination.parent.create(recursive: true);
    final temporary = File(
      '${destination.parent.path}${Platform.pathSeparator}.droply-${DateTime.now().microsecondsSinceEpoch}$extension',
    );

    try {
      final result = await Process.run(executable, [
        '-hide_banner',
        '-loglevel',
        'error',
        '-nostdin',
        '-y',
        '-i',
        source.path,
        ...outputArguments,
        temporary.path,
      ]);

      if (result.exitCode != 0) {
        final details = result.stderr.toString().trim();
        throw ConversionException(
          details.isEmpty ? 'Falha ao converter arquivo.' : details,
        );
      }

      if (!await temporary.exists() || await temporary.length() == 0) {
        throw const ConversionException(
          'O conversor nao produziu um arquivo valido.',
        );
      }

      if (await destination.exists()) {
        if (!overwrite) {
          throw const ConversionException('O arquivo de destino ja existe.');
        }
        await destination.delete();
      }

      await temporary.rename(destination.path);
      return destination.path;
    } catch (_) {
      if (await temporary.exists()) await temporary.delete();
      rethrow;
    }
  }
}
