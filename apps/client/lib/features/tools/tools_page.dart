import 'dart:io';

import 'package:file_picker/file_picker.dart';
import 'package:material_ui/material_ui.dart';

import '../../shared/widgets/droply_widgets.dart';
import '../converters/data/audio_video_converter.dart';
import '../converters/data/compression_service.dart';
import '../converters/data/image_converter.dart';
import '../converters/data/ffmpeg_tool.dart';
import '../converters/data/office_converter.dart';
import '../downloader/data/url_downloader.dart';
import '../file_manager/data/file_manager_service.dart';
import '../file_manager/domain/file_entry.dart';
import '../tasks/domain/task_manager.dart';

class ToolsPage extends StatefulWidget {
  const ToolsPage({super.key});

  @override
  State<ToolsPage> createState() => _ToolsPageState();
}

class _ToolsPageState extends State<ToolsPage> {
  final TaskManager _tasks = TaskManager();

  @override
  void dispose() {
    _tasks.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return PageFrame(
      title: 'Ferramentas',
      subtitle:
          'Arquivos, downloads, conversores e compactacao em um so lugar.',
      child: Column(
        children: [
          _ToolSection(
            icon: Icons.folder_open_rounded,
            title: 'Gerenciador de arquivos',
            description: 'Navegue, crie, renomeie e exclua arquivos e pastas.',
            child: _FileManagerPanel(tasks: _tasks),
          ),
          _ToolSection(
            icon: Icons.download_rounded,
            title: 'Downloader por URL',
            description:
                'Baixe arquivos HTTP/HTTPS com acompanhamento de tarefas.',
            child: _DownloaderPanel(tasks: _tasks),
          ),
          _ToolSection(
            icon: Icons.transform_rounded,
            title: 'Conversores',
            description: 'Imagens, audio, video, documentos e planilhas.',
            child: _ConverterPanel(tasks: _tasks),
          ),
          _ToolSection(
            icon: Icons.archive_rounded,
            title: 'Compactacao e extracao',
            description: 'Crie arquivos ZIP e extraia conteudo com verificacao de destino.',
            child: _ArchivePanel(tasks: _tasks),
          ),
          _ToolSection(
            icon: Icons.list_alt_rounded,
            title: 'Gerenciador de tarefas',
            description: 'Acompanhe progresso, conclusoes e erros.',
            child: _TaskPanel(tasks: _tasks),
          ),
        ],
      ),
    );
  }
}

class _ToolSection extends StatelessWidget {
  final IconData icon;
  final String title;
  final String description;
  final Widget child;

  const _ToolSection({
    required this.icon,
    required this.title,
    required this.description,
    required this.child,
  });

  @override
  Widget build(BuildContext context) {
    return Card(
      margin: const EdgeInsets.only(bottom: 12),
      child: ExpansionTile(
        leading: Icon(icon, color: Theme.of(context).colorScheme.primary),
        title: Text(title, style: const TextStyle(fontWeight: FontWeight.w700)),
        subtitle: Text(description),
        childrenPadding: const EdgeInsets.fromLTRB(16, 0, 16, 18),
        children: [child],
      ),
    );
  }
}

Future<String?> _pickDirectory({String? dialogTitle}) async {
  final uri = await FilePicker.pickDirectory(dialogTitle: dialogTitle);
  if (uri == null) return null;
  if (uri.scheme == 'file') return uri.toFilePath();
  throw FileSystemException(
    'Este tipo de pasta ainda nao e suportado nesta plataforma.',
  );
}

void _showToolError(BuildContext context, Object error) {
  ScaffoldMessenger.of(context)
      .showSnackBar(SnackBar(content: Text(error.toString())));
}

Future<String?> _askText(
  BuildContext context,
  String title,
  String hint, {
  String initial = '',
}) async {
  final controller = TextEditingController(text: initial);
  final result = await showDialog<String>(
    context: context,
    builder: (dialogContext) => AlertDialog(
      title: Text(title),
      content: TextField(
        controller: controller,
        autofocus: true,
        decoration: InputDecoration(hintText: hint),
        onSubmitted: (value) => Navigator.pop(dialogContext, value),
      ),
      actions: [
        TextButton(
          onPressed: () => Navigator.pop(dialogContext),
          child: const Text('Cancelar'),
        ),
        FilledButton(
          onPressed: () => Navigator.pop(dialogContext, controller.text),
          child: const Text('Confirmar'),
        ),
      ],
    ),
  );
  controller.dispose();
  return result;
}

class _FileManagerPanel extends StatefulWidget {
  final TaskManager tasks;
  const _FileManagerPanel({required this.tasks});

  @override
  State<_FileManagerPanel> createState() => _FileManagerPanelState();
}

class _FileManagerPanelState extends State<_FileManagerPanel> {
  final _service = FileManagerService();
  String? _path;
  List<FileEntry> _entries = [];
  bool _busy = false;

  Future<void> _load() async {
    if (_path == null) return;
    setState(() => _busy = true);
    try {
      final entries = await _service.listDirectory(_path!);
      if (mounted) setState(() => _entries = entries);
    } catch (error) {
      if (mounted) _showToolError(context, error);
    } finally {
      if (mounted) setState(() => _busy = false);
    }
  }

  Future<void> _openFolder() async {
    try {
      final path = await _pickDirectory();
      if (path == null) return;
      setState(() {
        _path = path;
        _entries = [];
      });
      await _load();
    } catch (error) {
      if (mounted) _showToolError(context, error);
    }
  }

  Future<void> _runTask(String label, Future<void> Function() operation) async {
    try {
      final task = widget.tasks.start(label, (context) async {
        await operation();
        context.reportProgress(1);
      });
      await task.done;
      await _load();
    } catch (error) {
      if (mounted) _showToolError(context, error);
    }
  }

  Future<void> _createFolder() async {
    final name = await _askText(context, 'Nova pasta', 'Nome da pasta');
    if (name == null || name.trim().isEmpty || _path == null) return;
    await _runTask('Criar pasta: $name', () async {
      await _service.createDirectory(_path!, name.trim());
    });
  }

  Future<void> _rename(FileEntry entry) async {
    final name = await _askText(
      context,
      'Renomear item',
      'Novo nome',
      initial: entry.name,
    );
    if (name == null || name.trim().isEmpty) return;
    await _runTask('Renomear: ${entry.name}', () async {
      await _service.rename(entry.path, name.trim());
    });
  }

  Future<void> _delete(FileEntry entry) async {
    final confirm = await showDialog<bool>(
      context: context,
      builder: (dialogContext) => AlertDialog(
        title: const Text('Excluir item?'),
        content: Text(
          entry.isDirectory
              ? 'A pasta e todo o conteudo serao excluidos.'
              : 'O arquivo sera excluido permanentemente.',
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(dialogContext, false),
            child: const Text('Cancelar'),
          ),
          FilledButton(
            onPressed: () => Navigator.pop(dialogContext, true),
            child: const Text('Excluir'),
          ),
        ],
      ),
    );
    if (confirm != true) return;
    await _runTask('Excluir: ${entry.name}', () async {
      await _service.delete(entry.path, recursive: entry.isDirectory);
    });
  }

  Future<void> _transfer(FileEntry entry, {required bool move}) async {
    if (!entry.isFile) return;
    final target = await _askText(
      context,
      move ? 'Mover arquivo' : 'Copiar arquivo',
      'Caminho completo do destino',
    );
    if (target == null || target.trim().isEmpty) return;
    await _runTask(
      move ? 'Mover: ${entry.name}' : 'Copiar: ${entry.name}',
      () async {
        if (move) {
          await _service.moveFile(entry.path, target.trim());
        } else {
          await _service.copyFile(entry.path, target.trim());
        }
      },
    );
  }

  @override
  Widget build(BuildContext context) {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        Wrap(
          spacing: 8,
          runSpacing: 8,
          children: [
            FilledButton.icon(
              onPressed: _openFolder,
              icon: const Icon(Icons.folder_open_rounded),
              label: const Text('Abrir pasta'),
            ),
            OutlinedButton.icon(
              onPressed: _path == null ? null : _createFolder,
              icon: const Icon(Icons.create_new_folder_outlined),
              label: const Text('Nova pasta'),
            ),
            IconButton(
              onPressed: _path == null ? null : _load,
              tooltip: 'Atualizar',
              icon: const Icon(Icons.refresh_rounded),
            ),
            if (_path != null)
              IconButton(
                onPressed: () {
                  setState(() => _path = Directory(_path!).parent.path);
                  _load();
                },
                tooltip: 'Pasta anterior',
                icon: const Icon(Icons.arrow_upward_rounded),
              ),
          ],
        ),
        if (_path != null) ...[
          const SizedBox(height: 8),
          SelectableText(_path!, style: Theme.of(context).textTheme.bodySmall),
          if (_busy) const LinearProgressIndicator(),
          for (final entry in _entries)
            ListTile(
              dense: true,
              leading: Icon(
                entry.isDirectory
                    ? Icons.folder_rounded
                    : entry.kind == FileEntryKind.link
                    ? Icons.link_rounded
                    : Icons.insert_drive_file_outlined,
              ),
              title: Text(
                entry.name,
                maxLines: 1,
                overflow: TextOverflow.ellipsis,
              ),
              subtitle: Text(
                entry.isDirectory ? 'Pasta' : '${entry.size} bytes',
              ),
              onTap: entry.isDirectory
                  ? () {
                      setState(() => _path = entry.path);
                      _load();
                    }
                  : null,
              trailing: PopupMenuButton<String>(
                onSelected: (value) {
                  if (value == 'copy') _transfer(entry, move: false);
                  if (value == 'move') _transfer(entry, move: true);
                  if (value == 'rename') _rename(entry);
                  if (value == 'delete') _delete(entry);
                },
                itemBuilder: (_) => [
                  if (entry.isFile)
                    const PopupMenuItem(value: 'copy', child: Text('Copiar')),
                  if (entry.isFile)
                    const PopupMenuItem(value: 'move', child: Text('Mover')),
                  const PopupMenuItem(value: 'rename', child: Text('Renomear')),
                  const PopupMenuItem(value: 'delete', child: Text('Excluir')),
                ],
              ),
            ),
          if (!_busy && _entries.isEmpty)
            const Padding(
              padding: EdgeInsets.all(12),
              child: Text('Pasta vazia.'),
            ),
        ] else
          const Padding(
            padding: EdgeInsets.all(12),
            child: Text('Selecione uma pasta para comecar.'),
          ),
      ],
    );
  }
}

class _DownloaderPanel extends StatefulWidget {
  final TaskManager tasks;
  const _DownloaderPanel({required this.tasks});

  @override
  State<_DownloaderPanel> createState() => _DownloaderPanelState();
}

class _DownloaderPanelState extends State<_DownloaderPanel> {
  final _url = TextEditingController();
  final _name = TextEditingController();
  String? _folder;
  bool _busy = false;

  @override
  void dispose() {
    _url.dispose();
    _name.dispose();
    super.dispose();
  }

  Future<void> _download() async {
    final uri = Uri.tryParse(_url.text.trim());
    if (uri == null || !{'http', 'https'}.contains(uri.scheme)) {
      _showToolError(
        context,
        const DownloadException('URL HTTP/HTTPS invalida.'),
      );
      return;
    }
    if (_folder == null) {
      _showToolError(
        context,
        const DownloadException('Escolha a pasta de destino.'),
      );
      return;
    }
    final fileName = _name.text.trim().isEmpty
        ? (uri.pathSegments.isEmpty ? 'download.bin' : uri.pathSegments.last)
        : _name.text.trim();
    if (fileName.isEmpty ||
        fileName.contains('/') ||
        fileName.contains(String.fromCharCode(92))) {
      _showToolError(
        context,
        const DownloadException('Nome de arquivo invalido.'),
      );
      return;
    }
    final destination = _folder! + Platform.pathSeparator + fileName;
    setState(() => _busy = true);
    try {
      final task = widget.tasks.start('Download: $fileName', (context) async {
        await UrlDownloader().download(
          uri,
          destination,
          onProgress: (progress) {
            if (progress.fraction != null) {
              context.reportProgress(progress.fraction!);
            }
          },
        );
      });
      await task.done;
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(content: Text('Download salvo em $destination')),
        );
      }
    } catch (error) {
      if (mounted) _showToolError(context, error);
    } finally {
      if (mounted) setState(() => _busy = false);
    }
  }

  @override
  Widget build(BuildContext context) {
    return Column(
      children: [
        TextField(
          controller: _url,
          keyboardType: TextInputType.url,
          decoration: const InputDecoration(
            labelText: 'URL HTTP/HTTPS',
            hintText: 'https://servidor.com/arquivo.zip',
          ),
        ),
        const SizedBox(height: 8),
        TextField(
          controller: _name,
          decoration: const InputDecoration(
            labelText: 'Nome do arquivo (opcional)',
          ),
        ),
        const SizedBox(height: 8),
        OutlinedButton.icon(
          onPressed: () async {
            final path = await _pickDirectory();
            if (path != null) setState(() => _folder = path);
          },
          icon: const Icon(Icons.folder_open_rounded),
          label: Text(_folder ?? 'Escolher pasta de destino'),
        ),
        const SizedBox(height: 8),
        FilledButton.icon(
          onPressed: _busy ? null : _download,
          icon: const Icon(Icons.download_rounded),
          label: Text(_busy ? 'Baixando...' : 'Iniciar download'),
        ),
      ],
    );
  }
}

class _ConverterPanel extends StatefulWidget {
  final TaskManager tasks;
  const _ConverterPanel({required this.tasks});

  @override
  State<_ConverterPanel> createState() => _ConverterPanelState();
}

class _ConverterPanelState extends State<_ConverterPanel> {
  String _mode = 'image';
  String _format = '.jpg';
  String? _source;
  String? _folder;
  bool _busy = false;

  static const _formats = {
    'image': ['.png', '.jpg', '.webp', '.bmp', '.tiff'],
    'audio': ['.mp3', '.m4a', '.aac', '.wav', '.flac', '.ogg', '.opus'],
    'video': ['.mp4', '.mkv', '.mov', '.webm'],
    'document': ['.pdf', '.docx', '.doc', '.odt', '.rtf', '.txt', '.html'],
    'spreadsheet': ['.xlsx', '.xls', '.ods', '.csv'],
  };

  Future<void> _convert() async {
    if (_source == null || _folder == null) {
      _showToolError(
        context,
        const ConversionException('Selecione origem e destino.'),
      );
      return;
    }
    final name = File(_source!).uri.pathSegments.last;
    final dot = name.lastIndexOf('.');
    final base = dot < 0 ? name : name.substring(0, dot);
    final output = _folder! + Platform.pathSeparator + base + _format;
    setState(() => _busy = true);
    try {
      final task = widget.tasks.start('Conversao: $name', (context) async {
        context.reportProgress(0.1);
        switch (_mode) {
          case 'image':
            await const ImageConverter().convert(
              sourcePath: _source!,
              destinationPath: output,
            );
          case 'audio':
            await const AudioVideoConverter().convertAudio(
              sourcePath: _source!,
              destinationPath: output,
            );
          case 'video':
            await const AudioVideoConverter().convertVideo(
              sourcePath: _source!,
              destinationPath: output,
            );
          case 'document':
          case 'spreadsheet':
            await const OfficeConverter().convert(
              sourcePath: _source!,
              destinationPath: output,
            );
        }
        context.reportProgress(1);
      });
      await task.done;
      if (mounted) {
        ScaffoldMessenger.of(
          context,
        ).showSnackBar(SnackBar(content: Text('Conversao concluida: $output')));
      }
    } catch (error) {
      if (mounted) _showToolError(context, error);
    } finally {
      if (mounted) setState(() => _busy = false);
    }
  }

  @override
  Widget build(BuildContext context) {
    return Column(
      children: [
        DropdownButtonFormField<String>(
          initialValue: _mode,
          decoration: const InputDecoration(labelText: 'Tipo'),
          items: const [
            DropdownMenuItem(value: 'image', child: Text('Imagem')),
            DropdownMenuItem(value: 'audio', child: Text('Audio')),
            DropdownMenuItem(value: 'video', child: Text('Video')),
            DropdownMenuItem(value: 'document', child: Text('Documento')),
            DropdownMenuItem(value: 'spreadsheet', child: Text('Planilha')),
          ],
          onChanged: (value) {
            if (value != null) {
              setState(() {
                _mode = value;
                _format = _formats[value]!.first;
              });
            }
          },
        ),
        const SizedBox(height: 8),
        OutlinedButton.icon(
          onPressed: () async {
            final result = await FilePicker.pickFile();
            final path = result?.path;
            if (path != null) {
              setState(() {
                _source = path;
                _folder = File(path).parent.path;
              });
            }
          },
          icon: const Icon(Icons.attach_file_rounded),
          label: Text(
            _source == null
                ? 'Selecionar arquivo'
                : File(_source!).uri.pathSegments.last,
            maxLines: 1,
            overflow: TextOverflow.ellipsis,
          ),
        ),
        const SizedBox(height: 8),
        DropdownButtonFormField<String>(
          initialValue: _format,
          decoration: const InputDecoration(labelText: 'Formato de saida'),
          items: [
            for (final format in _formats[_mode]!)
              DropdownMenuItem(
                value: format,
                child: Text(format.toUpperCase()),
              ),
          ],
          onChanged: (value) {
            if (value != null) setState(() => _format = value);
          },
        ),
        const SizedBox(height: 8),
        OutlinedButton.icon(
          onPressed: () async {
            final path = await _pickDirectory();
            if (path != null) setState(() => _folder = path);
          },
          icon: const Icon(Icons.folder_open_rounded),
          label: Text(_folder ?? 'Escolher pasta de saida'),
        ),
        const SizedBox(height: 8),
        FilledButton.icon(
          onPressed: _busy ? null : _convert,
          icon: const Icon(Icons.transform_rounded),
          label: Text(_busy ? 'Convertendo...' : 'Converter'),
        ),
      ],
    );
  }
}

class _ArchivePanel extends StatefulWidget {
  final TaskManager tasks;
  const _ArchivePanel({required this.tasks});

  @override
  State<_ArchivePanel> createState() => _ArchivePanelState();
}

class _ArchivePanelState extends State<_ArchivePanel> {
  final _name = TextEditingController(text: 'droply-backup.zip');
  final _service = CompressionService();
  List<String> _sources = [];
  String? _folder;
  bool _busy = false;

  @override
  void dispose() {
    _name.dispose();
    super.dispose();
  }

  Future<void> _createZip() async {
    if (_sources.isEmpty || _folder == null) {
      _showToolError(
        context,
        const CompressionException('Selecione itens e pasta de destino.'),
      );
      return;
    }
    var name = _name.text.trim();
    if (name.isEmpty) name = 'droply-backup.zip';
    if (!name.toLowerCase().endsWith('.zip')) name += '.zip';
    final destination = _folder! + Platform.pathSeparator + name;
    setState(() => _busy = true);
    try {
      final task = widget.tasks.start('Compactacao: $name', (context) async {
        await _service.createZip(
          sourcePaths: _sources,
          destinationPath: destination,
          onProgress: context.reportProgress,
        );
      });
      await task.done;
      if (mounted) {
        ScaffoldMessenger.of(context)
            .showSnackBar(SnackBar(content: Text('ZIP criado: $destination')));
      }
    } catch (error) {
      if (mounted) _showToolError(context, error);
    } finally {
      if (mounted) setState(() => _busy = false);
    }
  }

  Future<void> _extractZip() async {
    try {
      final result = await FilePicker.pickFile(
        type: FileType.custom,
        allowedExtensions: ['zip'],
      );
      final archivePath = result?.path;
      if (archivePath == null) return;
      final destination = await _pickDirectory();
      if (destination == null) return;
      setState(() => _busy = true);
      final task = widget.tasks.start(
        'Extracao: ${File(archivePath).uri.pathSegments.last}',
        (_) async {
          await _service.extractZip(
            archivePath: archivePath,
            destinationDirectory: destination,
          );
        },
      );
      await task.done;
      if (mounted) {
        ScaffoldMessenger.of(
          context,
        ).showSnackBar(SnackBar(content: Text('ZIP extraido em $destination')));
      }
    } catch (error) {
      if (mounted) _showToolError(context, error);
    } finally {
      if (mounted) setState(() => _busy = false);
    }
  }

  @override
  Widget build(BuildContext context) {
    return Column(
      children: [
        Wrap(
          spacing: 8,
          runSpacing: 8,
          children: [
            OutlinedButton.icon(
              onPressed: () async {
                final result = await FilePicker.pickFiles();
                final paths = result
                    .map((file) => file.path)
                    .whereType<String>()
                    .toList();
                if (paths.isNotEmpty) setState(() => _sources = paths);
              },
              icon: const Icon(Icons.attach_file_rounded),
              label: const Text('Arquivos'),
            ),
            OutlinedButton.icon(
              onPressed: () async {
                final path = await _pickDirectory();
                if (path != null && !_sources.contains(path)) {
                  setState(() => _sources = [..._sources, path]);
                }
              },
              icon: const Icon(Icons.folder_open_rounded),
              label: const Text('Pasta'),
            ),
          ],
        ),
        if (_sources.isNotEmpty)
          Align(
            alignment: Alignment.centerLeft,
            child: Text('${_sources.length} item(ns) selecionado(s)'),
          ),
        TextField(
          controller: _name,
          decoration: const InputDecoration(labelText: 'Nome do arquivo ZIP'),
        ),
        OutlinedButton.icon(
          onPressed: () async {
            final path = await _pickDirectory();
            if (path != null) setState(() => _folder = path);
          },
          icon: const Icon(Icons.save_alt_rounded),
          label: Text(_folder ?? 'Pasta de destino'),
        ),
        FilledButton.icon(
          onPressed: _busy ? null : _createZip,
          icon: const Icon(Icons.archive_rounded),
          label: Text(_busy ? 'Processando...' : 'Compactar'),
        ),
        const Divider(height: 24),
        OutlinedButton.icon(
          onPressed: _busy ? null : _extractZip,
          icon: const Icon(Icons.unarchive_rounded),
          label: const Text('Selecionar ZIP e extrair'),
        ),
      ],
    );
  }
}

class _TaskPanel extends StatelessWidget {
  final TaskManager tasks;
  const _TaskPanel({required this.tasks});

  @override
  Widget build(BuildContext context) {
    return StreamBuilder<TaskSnapshot>(
      stream: tasks.updates,
      builder: (context, snapshot) {
        final items = tasks.tasks.reversed.toList();
        if (items.isEmpty) return const Text('Nenhuma tarefa iniciada.');
        return Column(
          children: [
            for (final task in items)
              ListTile(
                title: Text(task.label),
                subtitle: LinearProgressIndicator(value: task.progress),
                trailing: Text(switch (task.state) {
                  TaskState.running => 'Executando',
                  TaskState.completed => 'Concluida',
                  TaskState.failed => 'Falhou',
                  TaskState.cancelled => 'Cancelada',
                }),
              ),
          ],
        );
      },
    );
  }
}
