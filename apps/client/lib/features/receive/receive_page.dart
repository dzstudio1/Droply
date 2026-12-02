import 'dart:async';
import 'dart:io';

import 'package:file_picker/file_picker.dart';
import 'package:material_ui/material_ui.dart';
import 'package:path_provider/path_provider.dart';

import '../../services/droply_native_service.dart';
import '../../shared/widgets/droply_widgets.dart';

class ReceivePage extends StatefulWidget {
  const ReceivePage({super.key});

  @override
  State<ReceivePage> createState() => _ReceivePageState();
}

class _ReceivePageState extends State<ReceivePage> {
  final DroplyNativeService _native = DroplyNativeService();
  Timer? _refreshTimer;
  String? _destination;
  String _serverStatus = 'stopped';
  List<RecentTransfer> _recent = const [];
  bool _busy = false;
  bool _loadingDirectory = true;
  String? _error;

  bool get _listening => _serverStatus.startsWith('running|');

  @override
  void initState() {
    super.initState();
    _loadDefaultDirectory();
    _refresh();
    _refreshTimer = Timer.periodic(
      const Duration(seconds: 2),
      (_) => _refresh(silent: true),
    );
  }

  @override
  void dispose() {
    _refreshTimer?.cancel();
    super.dispose();
  }

  Future<void> _loadDefaultDirectory() async {
    try {
      Directory? base;
      if (Platform.isAndroid) {
        // Pasta do próprio aplicativo: não depende de permissão ampla de armazenamento.
        base = await getExternalStorageDirectory();
      }
      base ??= await getDownloadsDirectory();
      base ??= await getApplicationDocumentsDirectory();

      final received = Directory(
        '${base.path}${Platform.pathSeparator}Droply${Platform.pathSeparator}Received',
      );
      await received.create(recursive: true);

      if (mounted) {
        setState(() {
          _destination ??= received.path;
          _loadingDirectory = false;
        });
      }
    } catch (error) {
      if (mounted) {
        setState(() {
          _loadingDirectory = false;
          _error = 'Não foi possível preparar a pasta padrão: $error';
        });
      }
    }
  }

  Future<void> _refresh({bool silent = false}) async {
    try {
      final values = await Future.wait([
        _native.receiverStatus(),
        _native.listRecentTransfers(),
      ]);
      if (!mounted) return;
      final status = values[0] as String;
      setState(() {
        _serverStatus = status;
        _recent = values[1] as List<RecentTransfer>;
        if (status.startsWith('running|') && _destination == null) {
          final fields = status.split('|');
          if (fields.length >= 3) {
            _destination = fields.skip(2).join('|');
          }
        }
      });
    } catch (error) {
      if (!silent && mounted) setState(() => _error = error.toString());
    }
  }

  Future<void> _chooseDirectory() async {
    if (Platform.isAndroid) return;
    try {
      final directory = await FilePicker.getDirectoryPath(
        dialogTitle:
            'Selecione a pasta onde os arquivos recebidos serão salvos',
      );
      if (!mounted || directory == null || directory.isEmpty) return;
      final target = Directory(directory);
      await target.create(recursive: true);
      if (!mounted) return;
      setState(() {
        _destination = target.path;
        _error = null;
      });
    } catch (error) {
      if (mounted) setState(() => _error = error.toString());
    }
  }

  Future<void> _start() async {
    final destination = _destination;
    if (destination == null) {
      setState(() => _error = 'Selecione uma pasta de destino primeiro.');
      return;
    }

    setState(() {
      _busy = true;
      _error = null;
    });

    try {
      await _native.startReceiver(destinationDirectory: destination);
      if (!mounted) return;
      await _refresh();
      if (!mounted) return;
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(
          content: Text('Recebimento ativado na porta TCP 45822.'),
        ),
      );
    } catch (error) {
      if (mounted) setState(() => _error = error.toString());
    } finally {
      if (mounted) setState(() => _busy = false);
    }
  }

  Future<void> _stop() async {
    setState(() {
      _busy = true;
      _error = null;
    });
    try {
      await _native.stopReceiver();
      if (!mounted) return;
      await _refresh();
    } catch (error) {
      if (mounted) setState(() => _error = error.toString());
    } finally {
      if (mounted) setState(() => _busy = false);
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
    return PageFrame(
      title: 'Receber arquivos',
      subtitle: 'Abra o recebimento para dispositivos que já foram pareados.',
      actions: [
        IconButton(
          tooltip: 'Atualizar histórico',
          onPressed: _busy ? null : _refresh,
          icon: const Icon(Icons.refresh_rounded),
        ),
      ],
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          SurfaceCard(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Row(
                  children: [
                    Icon(
                      _listening
                          ? Icons.wifi_tethering_rounded
                          : Icons.wifi_off_rounded,
                      color: _listening
                          ? Theme.of(context).colorScheme.primary
                          : Theme.of(context).colorScheme.onSurfaceVariant,
                    ),
                    const SizedBox(width: 10),
                    Expanded(
                      child: Text(
                        _listening
                            ? 'Recebimento ativo'
                            : 'Recebimento desativado',
                        style: Theme.of(context).textTheme.titleMedium,
                      ),
                    ),
                    Chip(
                      label: Text(_listening ? 'Ativo' : 'Parado'),
                      avatar: Icon(
                        _listening
                            ? Icons.check_circle_rounded
                            : Icons.pause_circle_outline,
                        size: 16,
                      ),
                    ),
                  ],
                ),
                const SizedBox(height: 10),
                Text(
                  _loadingDirectory
                      ? 'Preparando pasta de recebimento...'
                      : _destination ?? 'Nenhuma pasta de destino selecionada.',
                  style: Theme.of(context).textTheme.bodySmall,
                ),
                if (Platform.isAndroid) ...[
                  const SizedBox(height: 6),
                  Text(
                    'No Android, os arquivos são guardados na pasta privada do Droply, dentro do armazenamento externo do aplicativo.',
                    style: Theme.of(context).textTheme.bodySmall,
                  ),
                ],
                const SizedBox(height: 14),
                Wrap(
                  spacing: 10,
                  runSpacing: 10,
                  children: [
                    if (!Platform.isAndroid)
                      OutlinedButton.icon(
                        onPressed: _busy || _listening
                            ? null
                            : _chooseDirectory,
                        icon: const Icon(Icons.folder_open_rounded),
                        label: const Text('Escolher pasta'),
                      ),
                    if (!_listening)
                      FilledButton.icon(
                        onPressed:
                            _busy || _loadingDirectory || _destination == null
                            ? null
                            : _start,
                        icon: _busy
                            ? const SizedBox(
                                width: 16,
                                height: 16,
                                child: CircularProgressIndicator(
                                  strokeWidth: 2,
                                ),
                              )
                            : const Icon(Icons.play_arrow_rounded),
                        label: const Text('Ativar recebimento'),
                      )
                    else
                      FilledButton.tonalIcon(
                        onPressed: _busy ? null : _stop,
                        icon: const Icon(Icons.stop_rounded),
                        label: const Text('Parar'),
                      ),
                  ],
                ),
              ],
            ),
          ),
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
          const SizedBox(height: 18),
          const SectionTitle('Como funciona'),
          const SizedBox(height: 8),
          const SurfaceCard(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text('• O outro aparelho precisa estar pareado com este.'),
                SizedBox(height: 6),
                Text('• O recebimento usa TCP na porta 45822.'),
                SizedBox(height: 6),
                Text(
                  '• Arquivos são aceitos somente de dispositivos confiáveis e não sobrescrevem arquivos existentes.',
                ),
                SizedBox(height: 6),
                Text(
                  '• O conteúdo é autenticado e verificado por SHA-256 antes de ser publicado na pasta.',
                ),
              ],
            ),
          ),
          const SizedBox(height: 18),
          SectionTitle('Recebidos nesta sessão', trailing: '${_recent.length}'),
          const SizedBox(height: 10),
          if (_recent.isEmpty)
            const SurfaceCard(
              child: EmptyState(
                icon: Icons.move_to_inbox_outlined,
                title: 'Nenhum arquivo recebido',
                description: 'Os arquivos concluídos aparecerão aqui enquanto o aplicativo estiver em execução.',
              ),
            )
          else
            ..._recent.map(
              (item) => Padding(
                padding: const EdgeInsets.only(bottom: 10),
                child: SurfaceCard(
                  child: Row(
                    children: [
                      const Icon(Icons.task_alt_rounded, size: 28),
                      const SizedBox(width: 12),
                      Expanded(
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            Text(
                              item.fileName,
                              style: Theme.of(context).textTheme.titleSmall,
                            ),
                            const SizedBox(height: 4),
                            Text(
                              '${item.peerId} · ${_formatBytes(item.bytes)}',
                              style: Theme.of(context).textTheme.bodySmall,
                            ),
                            Text(
                              'SHA-256: ${item.sha256}',
                              maxLines: 1,
                              overflow: TextOverflow.ellipsis,
                              style: Theme.of(context).textTheme.labelSmall,
                            ),
                          ],
                        ),
                      ),
                    ],
                  ),
                ),
              ),
            ),
        ],
      ),
    );
  }
}
