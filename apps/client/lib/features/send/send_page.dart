import 'dart:async';
import 'dart:io';

import 'package:file_picker/file_picker.dart';
import 'package:material_ui/material_ui.dart';

import '../../services/droply_native_service.dart';
import '../../shared/widgets/droply_widgets.dart';

class SendPage extends StatefulWidget {
  const SendPage({super.key});

  @override
  State<SendPage> createState() => _SendPageState();
}

class _SendPageState extends State<SendPage> {
  final DroplyNativeService _native = DroplyNativeService();
  PlatformFile? _file;
  String? _preparedFilePath;
  Directory? _temporaryDirectory;
  int _fileSize = 0;
  List<DiscoveredDevice> _devices = const [];
  List<PairedDevice> _paired = const [];
  bool _scanning = false;
  String? _error;
  String? _status;
  String? _sendingDeviceId;

  @override
  void initState() {
    super.initState();
    _loadPaired();
  }

  @override
  void dispose() {
    final temp = _temporaryDirectory;
    if (temp != null) {
      unawaited(temp.delete(recursive: true).catchError((_) => temp));
    }
    super.dispose();
  }

  Future<void> _cleanupTemporaryFile() async {
    final temp = _temporaryDirectory;
    _temporaryDirectory = null;
    if (temp != null && await temp.exists()) {
      await temp.delete(recursive: true);
    }
  }

  Future<void> _loadPaired() async {
    try {
      final paired = await _native.listPairedDevices();
      if (mounted) setState(() => _paired = paired);
    } catch (error) {
      if (mounted) setState(() => _error = error.toString());
    }
  }

  Future<void> _pickFile() async {
    try {
      final files = await FilePicker.pickFiles(type: FileType.any);
      if (!mounted || files.isEmpty) return;

      final file = files.single;
      await _cleanupTemporaryFile();

      var path = file.path;
      Directory? temp;
      if (path == null || path.isEmpty) {
        // Android SAF pode retornar content:// em vez de caminho local.
        // O arquivo é copiado por stream para um temporário, sem carregar tudo em RAM.
        temp = await Directory.systemTemp.createTemp('droply-send-');
        final safeName = file.name.replaceAll(RegExp(r'[/\\\\:]'), '_');
        final tempFile = File('${temp.path}${Platform.pathSeparator}$safeName');
        final sink = tempFile.openWrite();
        try {
          await for (final chunk in file.xFile.openRead()) {
            sink.add(chunk);
          }
          await sink.flush();
        } finally {
          await sink.close();
        }
        path = tempFile.path;
      }

      final size = (await file.length()) ?? await File(path).length();
      if (!mounted) {
        if (temp != null) await temp.delete(recursive: true);
        return;
      }

      setState(() {
        _file = file;
        _preparedFilePath = path;
        _temporaryDirectory = temp;
        _fileSize = size;
        _error = null;
        _status = null;
      });
    } catch (error) {
      if (mounted) setState(() => _error = error.toString());
    }
  }

  Future<void> _scan() async {
    if (_scanning || _sendingDeviceId != null) return;
    setState(() {
      _scanning = true;
      _error = null;
      _status = null;
      _devices = const [];
    });

    try {
      final results = await Future.wait([
        _native.discoverDevices(timeoutMilliseconds: 5000),
        _native.listPairedDevices(),
      ]);
      if (!mounted) return;
      setState(() {
        _devices = results[0] as List<DiscoveredDevice>;
        _paired = results[1] as List<PairedDevice>;
      });
    } catch (error) {
      if (mounted) setState(() => _error = error.toString());
    } finally {
      if (mounted) setState(() => _scanning = false);
    }
  }

  Future<void> _send(DiscoveredDevice device) async {
    final file = _file;
    final sourcePath = _preparedFilePath;
    if (file == null || sourcePath == null) {
      setState(() => _error = 'Selecione um arquivo antes de enviar.');
      return;
    }

    setState(() {
      _sendingDeviceId = device.id;
      _error = null;
      _status = 'Conectando a ${device.name} e enviando o arquivo...';
    });

    try {
      await _native.sendFileToDevice(
        address: device.address,
        port: device.port,
        peerDeviceId: device.id,
        sourcePath: sourcePath,
      );
      if (!mounted) return;
      await _cleanupTemporaryFile();
      setState(() {
        _status = 'Transferência concluída: ${file.name}';
        _file = null;
        _preparedFilePath = null;
        _fileSize = 0;
      });
      if (!mounted) return;
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(content: Text('Arquivo enviado para ${device.name}.')),
      );
    } catch (error) {
      if (mounted) setState(() => _error = error.toString());
    } finally {
      if (mounted) setState(() => _sendingDeviceId = null);
    }
  }

  String _formatBytes(int bytes) {
    if (bytes < 1024) return '$bytes B';
    if (bytes < 1024 * 1024) return '${(bytes / 1024).toStringAsFixed(1)} KB';
    if (bytes < 1024 * 1024 * 1024) {
      return '${(bytes / (1024 * 1024)).toStringAsFixed(1)} MB';
    }
    return '${(bytes / (1024 * 1024 * 1024)).toStringAsFixed(2)} GB';
  }

  @override
  Widget build(BuildContext context) {
    final pairedIds = _paired.map((item) => item.id).toSet();
    final visibleDevices = _devices
        .where((device) => pairedIds.contains(device.id))
        .toList(growable: false);

    return PageFrame(
      title: 'Enviar arquivos',
      subtitle: 'Envie arquivos pela rede local para dispositivos confiáveis.',
      actions: [
        IconButton(
          tooltip: 'Procurar dispositivos',
          onPressed: _scanning || _sendingDeviceId != null ? null : _scan,
          icon: _scanning
              ? const SizedBox(
                  width: 20,
                  height: 20,
                  child: CircularProgressIndicator(strokeWidth: 2),
                )
              : const Icon(Icons.refresh_rounded),
        ),
      ],
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          SurfaceCard(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                const SectionTitle('Arquivo para enviar'),
                const SizedBox(height: 12),
                Row(
                  children: [
                    const Icon(Icons.insert_drive_file_outlined, size: 30),
                    const SizedBox(width: 12),
                    Expanded(
                      child: _file == null
                          ? const Text('Nenhum arquivo selecionado')
                          : Column(
                              crossAxisAlignment: CrossAxisAlignment.start,
                              children: [
                                Text(
                                  _file!.name,
                                  maxLines: 2,
                                  overflow: TextOverflow.ellipsis,
                                  style: Theme.of(context).textTheme.titleSmall,
                                ),
                                Text(
                                  _formatBytes(_fileSize),
                                  style: Theme.of(context).textTheme.bodySmall,
                                ),
                              ],
                            ),
                    ),
                    OutlinedButton.icon(
                      onPressed: _sendingDeviceId == null ? _pickFile : null,
                      icon: const Icon(Icons.attach_file_rounded),
                      label: const Text('Selecionar'),
                    ),
                  ],
                ),
              ],
            ),
          ),
          if (_status != null) ...[
            const SizedBox(height: 12),
            SurfaceCard(
              child: Row(
                children: [
                  const Icon(Icons.info_outline_rounded),
                  const SizedBox(width: 10),
                  Expanded(child: Text(_status!)),
                  if (_sendingDeviceId != null)
                    const SizedBox(
                      width: 20,
                      height: 20,
                      child: CircularProgressIndicator(strokeWidth: 2),
                    ),
                ],
              ),
            ),
          ],
          if (_error != null) ...[
            const SizedBox(height: 12),
            SurfaceCard(
              child: Row(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Icon(
                    Icons.error_outline_rounded,
                    color: Theme.of(context).colorScheme.error,
                  ),
                  const SizedBox(width: 10),
                  Expanded(child: SelectableText(_error!)),
                ],
              ),
            ),
          ],
          const SizedBox(height: 20),
          SectionTitle(
            'Dispositivos pareados',
            trailing: '${visibleDevices.length} encontrados',
          ),
          const SizedBox(height: 10),
          if (_devices.isEmpty && !_scanning)
            const SurfaceCard(
              child: EmptyState(
                icon: Icons.wifi_find_rounded,
                title: 'Procure dispositivos',
                description: 'Atualize a busca nos dois aparelhos. O destinatário deve estar com a tela Receber aberta.',
              ),
            )
          else if (visibleDevices.isEmpty && !_scanning)
            const SurfaceCard(
              child: EmptyState(
                icon: Icons.lock_outline_rounded,
                title: 'Nenhum dispositivo confiável encontrado',
                description: 'Dispositivos descobertos só aparecem aqui depois de concluir o pareamento e comparar o código nos dois aparelhos.',
              ),
            )
          else
            ...visibleDevices.map(
              (device) => Padding(
                padding: const EdgeInsets.only(bottom: 10),
                child: SurfaceCard(
                  child: Row(
                    children: [
                      const Icon(Icons.devices_rounded, size: 30),
                      const SizedBox(width: 12),
                      Expanded(
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            Text(
                              device.name,
                              style: Theme.of(context).textTheme.titleSmall,
                            ),
                            const SizedBox(height: 3),
                            Text(
                              '${device.address}:${device.port}',
                              style: Theme.of(context).textTheme.bodySmall,
                            ),
                          ],
                        ),
                      ),
                      FilledButton.icon(
                        onPressed: _file == null || _sendingDeviceId != null
                            ? null
                            : () => _send(device),
                        icon: _sendingDeviceId == device.id
                            ? const SizedBox(
                                width: 16,
                                height: 16,
                                child: CircularProgressIndicator(
                                  strokeWidth: 2,
                                ),
                              )
                            : const Icon(Icons.send_rounded),
                        label: const Text('Enviar'),
                      ),
                    ],
                  ),
                ),
              ),
            ),
          if (_scanning) ...[
            const SizedBox(height: 10),
            const LinearProgressIndicator(),
          ],
          const SizedBox(height: 18),
          const Text(
            'A transferência só é permitida entre dispositivos pareados. O arquivo é criptografado durante o envio e sua integridade é conferida por SHA-256.',
          ),
        ],
      ),
    );
  }
}
