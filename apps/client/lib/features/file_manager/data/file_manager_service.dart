import 'dart:io';

import '../domain/file_entry.dart';

class FileManagerException implements Exception {
  final String message;
  const FileManagerException(this.message);

  @override
  String toString() => message;
}

class FileManagerService {
  Future<List<FileEntry>> listDirectory(String path) async {
    final directory = Directory(path);
    if (!await directory.exists()) {
      throw FileManagerException('A pasta informada nao existe.');
    }

    final entries = <FileEntry>[];
    await for (final entity in directory.list(followLinks: false)) {
      entries.add(await FileEntry.fromEntity(entity));
    }

    entries.sort((a, b) {
      if (a.isDirectory != b.isDirectory) {
        return a.isDirectory ? -1 : 1;
      }
      return a.name.toLowerCase().compareTo(b.name.toLowerCase());
    });
    return entries;
  }

  Future<Directory> createDirectory(String parentPath, String name) async {
    _validateName(name);
    final parent = Directory(parentPath);
    if (!await parent.exists()) {
      throw FileManagerException('A pasta de destino nao existe.');
    }
    final created = Directory(_join(parentPath, name));
    if (await created.exists()) {
      throw FileManagerException('Ja existe uma pasta com esse nome.');
    }
    return created.create();
  }

  Future<String> rename(String path, String newName) async {
    _validateName(newName);
    final entity = await _entityAt(path);
    final parent = entity.parent.path;
    final destination = _join(parent, newName);
    if (await FileSystemEntity.type(destination, followLinks: false) !=
        FileSystemEntityType.notFound) {
      throw FileManagerException('Ja existe um item com esse nome.');
    }
    final renamed = await entity.rename(destination);
    return renamed.path;
  }

  Future<String> copyFile(
    String sourcePath,
    String destinationPath, {
    bool overwrite = false,
  }) async {
    final source = File(sourcePath);
    if (!await source.exists()) {
      throw FileManagerException('O arquivo de origem nao existe.');
    }
    final destination = File(destinationPath);
    if (await destination.exists() && !overwrite) {
      throw FileManagerException('O arquivo de destino ja existe.');
    }
    await destination.parent.create(recursive: true);
    return (await source.copy(destination.path)).path;
  }

  Future<String> moveFile(
    String sourcePath,
    String destinationPath, {
    bool overwrite = false,
  }) async {
    final source = File(sourcePath);
    if (!await source.exists()) {
      throw FileManagerException('O arquivo de origem nao existe.');
    }
    final destination = File(destinationPath);
    if (await destination.exists()) {
      if (!overwrite) {
        throw FileManagerException('O arquivo de destino ja existe.');
      }
      await destination.delete();
    }
    await destination.parent.create(recursive: true);
    try {
      return (await source.rename(destination.path)).path;
    } on FileSystemException {
      await source.copy(destination.path);
      await source.delete();
      return destination.path;
    }
  }

  Future<void> delete(String path, {bool recursive = false}) async {
    final entity = await _entityAt(path);
    final type = await FileSystemEntity.type(path, followLinks: false);
    if (type == FileSystemEntityType.directory && !recursive) {
      final directory = Directory(path);
      if (!await directory.list().isEmpty) {
        throw FileManagerException(
          'A pasta nao esta vazia. Confirme a exclusao recursiva.',
        );
      }
    }
    await entity.delete(recursive: recursive);
  }

  Future<FileSystemEntity> _entityAt(String path) async {
    final type = await FileSystemEntity.type(path, followLinks: false);
    if (type == FileSystemEntityType.notFound) {
      throw FileManagerException('O item informado nao existe.');
    }
    return switch (type) {
      FileSystemEntityType.file => File(path),
      FileSystemEntityType.directory => Directory(path),
      FileSystemEntityType.link => Link(path),
      _ => throw FileManagerException('Tipo de arquivo nao suportado.'),
    };
  }

  void _validateName(String name) {
    final value = name.trim();
    if (value.isEmpty ||
        value == '.' ||
        value == '..' ||
        value.contains('/') ||
        value.contains(String.fromCharCode(92)) ||
        value.contains(':')) {
      throw const FileManagerException('Nome de arquivo ou pasta invalido.');
    }
  }

  String _join(String parent, String name) {
    return parent.endsWith(Platform.pathSeparator)
        ? parent + name
        : parent + Platform.pathSeparator + name;
  }
}
