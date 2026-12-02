import 'dart:io';

enum FileEntryKind { file, directory, link, other }

class FileEntry {
  final String path;
  final String name;
  final FileEntryKind kind;
  final int size;
  final DateTime modifiedAt;

  const FileEntry({
    required this.path,
    required this.name,
    required this.kind,
    required this.size,
    required this.modifiedAt,
  });

  bool get isDirectory => kind == FileEntryKind.directory;
  bool get isFile => kind == FileEntryKind.file;

  static Future<FileEntry> fromEntity(FileSystemEntity entity) async {
    final type = await FileSystemEntity.type(entity.path, followLinks: false);
    final kind = switch (type) {
      FileSystemEntityType.file => FileEntryKind.file,
      FileSystemEntityType.directory => FileEntryKind.directory,
      FileSystemEntityType.link => FileEntryKind.link,
      _ => FileEntryKind.other,
    };
    final stat = await entity.stat();
    return FileEntry(
      path: entity.path,
      name: entity.uri.pathSegments.isEmpty
          ? entity.path
          : entity.uri.pathSegments.last,
      kind: kind,
      size: kind == FileEntryKind.file ? stat.size : 0,
      modifiedAt: stat.modified,
    );
  }
}
