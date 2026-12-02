import 'dart:io';

import 'package:flutter_test/flutter_test.dart';
import 'package:droply_app/features/converters/data/audio_video_converter.dart';
import 'package:droply_app/features/converters/data/ffmpeg_tool.dart';
import 'package:droply_app/features/converters/data/image_converter.dart';

void main() {
  late Directory root;
  var ffmpegAvailable = false;

  setUpAll(() async {
    try {
      final result = await Process.run('ffmpeg', ['-version']);
      ffmpegAvailable = result.exitCode == 0;
    } on ProcessException {
      ffmpegAvailable = false;
    }
  });

  setUp(() async {
    root = await Directory.systemTemp.createTemp('droply-convert-');
  });

  tearDown(() async {
    if (await root.exists()) await root.delete(recursive: true);
  });

  String path(String name) => root.uri.resolve(name).toFilePath();

  test('detecta disponibilidade do FFmpeg', () async {
    expect(await const FfmpegTool().isAvailable(), ffmpegAvailable);
  });

  test('converte PNG para JPEG', () async {
    if (!ffmpegAvailable) return;
    final input = path('entrada.png');
    final output = path('saida.jpg');
    final generated = await Process.run('ffmpeg', [
      '-hide_banner',
      '-loglevel',
      'error',
      '-f',
      'lavfi',
      '-i',
      'color=c=red:s=32x32',
      '-frames:v',
      '1',
      input,
    ]);
    expect(generated.exitCode, 0, reason: generated.stderr.toString());

    final result = await const ImageConverter().convert(
      sourcePath: input,
      destinationPath: output,
    );

    expect(result, output);
    expect(await File(output).exists(), isTrue);
    expect(await File(output).length(), greaterThan(0));
  });

  test('converte WAV para MP3', () async {
    if (!ffmpegAvailable) return;
    final input = path('entrada.wav');
    final output = path('saida.mp3');
    final generated = await Process.run('ffmpeg', [
      '-hide_banner',
      '-loglevel',
      'error',
      '-f',
      'lavfi',
      '-i',
      'sine=frequency=1000:duration=0.3',
      '-c:a',
      'pcm_s16le',
      input,
    ]);
    expect(generated.exitCode, 0, reason: generated.stderr.toString());

    await const AudioVideoConverter().convertAudio(
      sourcePath: input,
      destinationPath: output,
    );

    expect(await File(output).exists(), isTrue);
    expect(await File(output).length(), greaterThan(0));
  });

  test('converte AVI para MP4', () async {
    if (!ffmpegAvailable) return;
    final input = path('entrada.avi');
    final output = path('saida.mp4');
    final generated = await Process.run('ffmpeg', [
      '-hide_banner',
      '-loglevel',
      'error',
      '-f',
      'lavfi',
      '-i',
      'color=c=blue:s=32x32:d=0.3',
      '-c:v',
      'mpeg4',
      '-an',
      input,
    ]);
    expect(generated.exitCode, 0, reason: generated.stderr.toString());

    await const AudioVideoConverter().convertVideo(
      sourcePath: input,
      destinationPath: output,
    );

    expect(await File(output).exists(), isTrue);
    expect(await File(output).length(), greaterThan(0));
  });

  test('recusa formato de imagem nao suportado', () async {
    final input = File(path('entrada.png'));
    await input.writeAsBytes([1, 2, 3]);

    expect(
      () => const ImageConverter().convert(
        sourcePath: input.path,
        destinationPath: path('saida.xyz'),
      ),
      throwsA(isA<ConversionException>()),
    );
  });

  test('nao sobrescreve destino sem autorizacao', () async {
    final input = File(path('entrada.png'));
    final output = File(path('saida.jpg'));
    await input.writeAsBytes([1, 2, 3]);
    await output.writeAsString('original');

    expect(
      () => const ImageConverter().convert(
        sourcePath: input.path,
        destinationPath: output.path,
      ),
      throwsA(isA<ConversionException>()),
    );
    expect(await output.readAsString(), 'original');
  });
}
