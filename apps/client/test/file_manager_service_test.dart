import 'dart:io';

import 'package:flutter_test/flutter_test.dart';
import 'package:droply_app/features/file_manager/data/file_manager_service.dart';
import 'package:droply_app/features/file_manager/domain/file_entry.dart';

void main() {
  late Directory root;
  late FileManagerService service;

  setUp(() async {
    root = await Directory.systemTemp.createTemp('droply-files-');
    service = FileManagerService();
  });

  tearDown(() async {
    if (await root.exists()) await root.delete(recursive: true);
  });

  test('lista diretorios antes de arquivos e retorna metadados', () async {
    await Directory(root.uri.resolve('Pasta').toFilePath()).create();
    await File(root.uri.resolve('a.txt').toFilePath()).writeAsString('abc');

    final entries = await service.listDirectory(root.path);

    expect(entries.first.kind, FileEntryKind.directory);
    expect(entries.last.kind, FileEntryKind.file);
    expect(entries.last.size, 3);
  });

  test('cria e renomeia diretorio sem permitir caminho relativo', () async {
    final created = await service.createDirectory(root.path, 'Nova');
    final renamed = await service.rename(created.path, 'Renomeada');

    expect(Directory(renamed).existsSync(), isTrue);
    expect(
      () => service.createDirectory(root.path, '..'),
      throwsA(isA<FileManagerException>()),
    );
  });

  test('copia e move arquivo preservando conteudo', () async {
    final source = File(root.uri.resolve('origem.txt').toFilePath());
    await source.writeAsString('Droply');
    final copyPath = root.uri.resolve('copia.txt').toFilePath();
    final movedPath = root.uri.resolve('destino/final.txt').toFilePath();

    await service.copyFile(source.path, copyPath);
    await service.moveFile(copyPath, movedPath);

    expect(await File(movedPath).readAsString(), 'Droply');
    expect(await File(copyPath).exists(), isFalse);
    expect(await source.exists(), isTrue);
  });

  test('recusa apagar pasta nao vazia sem confirmacao recursiva', () async {
    final folder = Directory(root.uri.resolve('dados').toFilePath());
    await folder.create();
    await File(folder.uri.resolve('item.txt').toFilePath()).writeAsString('x');

    expect(
      () => service.delete(folder.path),
      throwsA(isA<FileManagerException>()),
    );
    expect(await folder.exists(), isTrue);
    await service.delete(folder.path, recursive: true);
    expect(await folder.exists(), isFalse);
  });
}
