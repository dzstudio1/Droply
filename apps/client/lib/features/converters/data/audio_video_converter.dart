import 'dart:io';

import 'ffmpeg_tool.dart';

class AudioVideoConverter {
  final FfmpegTool tool;

  const AudioVideoConverter({this.tool = const FfmpegTool()});

  static const audioFormats = {
    '.mp3',
    '.m4a',
    '.aac',
    '.wav',
    '.flac',
    '.ogg',
    '.opus',
  };

  static const videoFormats = {'.mp4', '.mkv', '.mov', '.webm'};

  Future<String> convertAudio({
    required String sourcePath,
    required String destinationPath,
    bool overwrite = false,
  }) {
    final extension = _extension(destinationPath);
    final arguments = switch (extension) {
      '.mp3' => const ['-vn', '-c:a', 'libmp3lame', '-q:a', '2'],
      '.m4a' || '.aac' => const ['-vn', '-c:a', 'aac', '-b:a', '192k'],
      '.wav' => const ['-vn', '-c:a', 'pcm_s16le'],
      '.flac' => const ['-vn', '-c:a', 'flac'],
      '.ogg' || '.opus' => const ['-vn', '-c:a', 'libopus', '-b:a', '128k'],
      _ => throw ConversionException('Formato de audio nao suportado: '),
    };

    return tool.convertFile(
      sourcePath: sourcePath,
      destinationPath: destinationPath,
      allowedExtensions: audioFormats,
      outputArguments: arguments,
      overwrite: overwrite,
    );
  }

  Future<String> convertVideo({
    required String sourcePath,
    required String destinationPath,
    bool overwrite = false,
  }) {
    final extension = _extension(destinationPath);
    final arguments = switch (extension) {
      '.mp4' || '.mkv' || '.mov' => const [
        '-c:v',
        'libx264',
        '-preset',
        'veryfast',
        '-crf',
        '23',
        '-c:a',
        'aac',
        '-b:a',
        '160k',
      ],
      '.webm' => const [
        '-c:v',
        'libvpx-vp9',
        '-crf',
        '32',
        '-b:v',
        '0',
        '-c:a',
        'libopus',
      ],
      _ => throw ConversionException('Formato de video nao suportado: '),
    };

    return tool.convertFile(
      sourcePath: sourcePath,
      destinationPath: destinationPath,
      allowedExtensions: videoFormats,
      outputArguments: arguments,
      overwrite: overwrite,
    );
  }

  String _extension(String path) {
    final name = path.split(Platform.pathSeparator).last;
    final dot = name.lastIndexOf('.');
    if (dot < 0) return '';
    return name.substring(dot).toLowerCase();
  }
}
