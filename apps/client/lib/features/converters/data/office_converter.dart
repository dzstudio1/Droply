import 'dart:io';

import 'ffmpeg_tool.dart';

class OfficeConverter {
  final String executable;

  const OfficeConverter({this.executable = 'soffice'});

  static const documentFormats = {
    '.pdf',
    '.docx',
    '.doc',
    '.odt',
    '.rtf',
    '.txt',
    '.html',
  };

  static const spreadsheetFormats = {'.xlsx', '.xls', '.ods', '.csv'};

  String get _resolvedExecutable {
    if (!Platform.isWindows || executable != 'soffice') return executable;
    const candidates = [
      r'C:\Program Files\LibreOffice\program\soffice.com',
      r'C:\Program Files\LibreOffice\program\soffice.exe',
      r'C:\Program Files (x86)\LibreOffice\program\soffice.com',
    ];
    for (final candidate in candidates) {
      if (File(candidate).existsSync()) return candidate;
    }
    return executable;
  }

  Future<bool> isAvailable() async {
    try {
      final result = await Process.run(_resolvedExecutable, ['--version']);
      return result.exitCode == 0;
    } on ProcessException {
      return false;
    }
  }

  Future<String> convert({
    required String sourcePath,
    required String destinationPath,
    bool overwrite = false,
  }) async {
    final source = File(sourcePath);
    if (!await source.exists()) {
      throw const ConversionException('O documento de origem nao existe.');
    }

    final destination = File(destinationPath);
    final name = destination.path.split(Platform.pathSeparator).last;
    final dot = name.lastIndexOf('.');
    final extension = dot < 0 ? '' : name.substring(dot).toLowerCase();
    final supported = {...documentFormats, ...spreadsheetFormats};
    if (!supported.contains(extension)) {
      throw ConversionException('Formato de destino nao suportado: $extension');
    }

    final samePath = Platform.isWindows
        ? source.absolute.path.toLowerCase() ==
              destination.absolute.path.toLowerCase()
        : source.absolute.path == destination.absolute.path;
    if (samePath) {
      throw const ConversionException(
        'O arquivo de origem e o destino precisam ser diferentes.',
      );
    }

    if (await destination.exists() && !overwrite) {
      throw const ConversionException('O arquivo de destino ja existe.');
    }

    await destination.parent.create(recursive: true);
    final temporaryDirectory = Directory(
      '${destination.parent.path}${Platform.pathSeparator}.droply-office-${DateTime.now().microsecondsSinceEpoch}',
    );
    await temporaryDirectory.create();

    try {
      final result = await Process.run(_resolvedExecutable, [
        '--headless',
        '--nologo',
        '--nodefault',
        '--nofirststartwizard',
        '--convert-to',
        extension.substring(1),
        '--outdir',
        temporaryDirectory.path,
        source.path,
      ]);

      if (result.exitCode != 0) {
        final details = result.stderr.toString().trim();
        throw ConversionException(
          details.isEmpty ? 'Falha ao converter documento.' : details,
        );
      }

      final sourceName = source.path.split(Platform.pathSeparator).last;
      final sourceDot = sourceName.lastIndexOf('.');
      final baseName = sourceDot < 0
          ? sourceName
          : sourceName.substring(0, sourceDot);
      final generated = File(
        '${temporaryDirectory.path}${Platform.pathSeparator}$baseName$extension',
      );
      if (!await generated.exists() || await generated.length() == 0) {
        throw const ConversionException(
          'LibreOffice nao produziu o arquivo esperado.',
        );
      }

      if (await destination.exists()) {
        if (!overwrite) {
          throw const ConversionException('O arquivo de destino ja existe.');
        }
        await destination.delete();
      }

      await generated.rename(destination.path);
      return destination.path;
    } finally {
      if (await temporaryDirectory.exists()) {
        await temporaryDirectory.delete(recursive: true);
      }
    }
  }
}
