import 'dart:io';

import 'package:flutter_test/flutter_test.dart';
import 'package:droply_app/features/converters/data/compression_service.dart';

void main() {
  late Directory root;
  late CompressionService service;

  setUp(() async {
    root = await Directory.systemTemp.createTemp('droply-archive-');
    service = CompressionService();
  });

  tearDown(() async {
    if (await root.exists()) await root.delete(recursive: true);
  });

  String path(String name) => root.uri.resolve(name).toFilePath();

  test('compacta arquivos e pastas e extrai mantendo estrutura', () async {
    final source = File(path('origem.txt'));
    await source.writeAsString('conteudo Droply');
    final folder = Directory(path('pasta'));
    await folder.create();
    await File(folder.uri.resolve('dentro.txt').toFilePath())
        .writeAsString('arquivo interno');

    final zipPath = path('backup.zip');
    var progress = 0.0;
    await service.createZip(
      sourcePaths: [source.path, folder.path],
      destinationPath: zipPath,
      onProgress: (value) => progress = value,
    );

    final extracted = path('extraido');
    await service.extractZip(
      archivePath: zipPath,
      destinationDirectory: extracted,
    );

    expect(progress, 1);
    expect(
      await File(Directory(extracted).uri.resolve('origem.txt').toFilePath())
          .readAsString(),
      'conteudo Droply',
    );
    expect(
      await File(
        Directory(extracted).uri.resolve('pasta/dentro.txt').toFilePath(),
      ).readAsString(),
      'arquivo interno',
    );
  });

  test('nao sobrescreve pasta existente sem autorizacao', () async {
    final source = File(path('novo.txt'));
    await source.writeAsString('novo');
    final zipPath = path('novo.zip');
    await service.createZip(
      sourcePaths: [source.path],
      destinationPath: zipPath,
    );

    final destination = Directory(path('destino'));
    await destination.create();
    final oldFile = File(destination.uri.resolve('antigo.txt').toFilePath());
    await oldFile.writeAsString('antigo');

    await expectLater(
      service.extractZip(
        archivePath: zipPath,
        destinationDirectory: destination.path,
      ),
      throwsA(isA<CompressionException>()),
    );
    expect(await oldFile.exists(), isTrue);
  });

  test(
    'substitui pasta existente somente quando overwrite esta ativo',
    () async {
      final source = File(path('novo.txt'));
      await source.writeAsString('novo');
      final zipPath = path('novo.zip');
      await service.createZip(
        sourcePaths: [source.path],
        destinationPath: zipPath,
      );

      final destination = Directory(path('destino'));
      await destination.create();
      final oldFile = File(destination.uri.resolve('antigo.txt').toFilePath());
      await oldFile.writeAsString('antigo');

      await service.extractZip(
        archivePath: zipPath,
        destinationDirectory: destination.path,
        overwrite: true,
      );

      expect(
        await File(destination.uri.resolve('novo.txt').toFilePath())
            .readAsString(),
        'novo',
      );
      expect(await oldFile.exists(), isFalse);
    },
  );

  test('recusa destino que nao seja ZIP', () async {
    final source = File(path('arquivo.txt'));
    await source.writeAsString('x');

    await expectLater(
      service.createZip(
        sourcePaths: [source.path],
        destinationPath: path('arquivo.rar'),
      ),
      throwsA(isA<CompressionException>()),
    );
  });

  test('recusa extrair arquivo inexistente', () async {
    await expectLater(
      service.extractZip(
        archivePath: path('ausente.zip'),
        destinationDirectory: path('destino'),
      ),
      throwsA(isA<CompressionException>()),
    );
  });
}
