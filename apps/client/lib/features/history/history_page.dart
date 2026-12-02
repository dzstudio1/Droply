import 'package:material_ui/material_ui.dart';

import '../../services/droply_native_service.dart';
import '../../shared/widgets/droply_widgets.dart';

class HistoryPage extends StatefulWidget {
  const HistoryPage({super.key});

  @override
  State<HistoryPage> createState() => _HistoryPageState();
}

class _HistoryPageState extends State<HistoryPage> {
  final DroplyNativeService _native = DroplyNativeService();
  List<RecentTransfer> _records = const [];
  bool _loading = false;
  String? _error;

  @override
  void initState() {
    super.initState();
    _load();
  }

  Future<void> _load() async {
    setState(() => _loading = true);
    try {
      final records = await _native.listRecentTransfers();
      if (mounted) setState(() => _records = records);
    } catch (error) {
      if (mounted) setState(() => _error = error.toString());
    } finally {
      if (mounted) setState(() => _loading = false);
    }
  }

  Future<void> _clear() async {
    try {
      await _native.clearRecentTransfers();
      if (mounted) setState(() => _records = const []);
    } catch (error) {
      if (mounted) setState(() => _error = error.toString());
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
      title: 'Histórico',
      subtitle: 'Transferências concluídas durante a execução atual do Droply.',
      actions: [
        IconButton(
          tooltip: 'Atualizar histórico',
          onPressed: _loading ? null : _load,
          icon: const Icon(Icons.refresh_rounded),
        ),
        IconButton(
          tooltip: 'Limpar histórico desta sessão',
          onPressed: _records.isEmpty || _loading ? null : _clear,
          icon: const Icon(Icons.delete_outline_rounded),
        ),
      ],
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          if (_error != null) ...[
            SurfaceCard(child: SelectableText(_error!)),
            const SizedBox(height: 12),
          ],
          if (_loading) const LinearProgressIndicator(),
          if (_records.isEmpty && !_loading)
            const SurfaceCard(
              child: EmptyState(
                icon: Icons.history_rounded,
                title: 'Seu histórico está vazio',
                description: 'Envios e recebimentos concluídos aparecerão aqui enquanto o aplicativo estiver em execução.',
              ),
            )
          else
            ..._records.map(
              (record) => Padding(
                padding: const EdgeInsets.only(bottom: 10),
                child: SurfaceCard(
                  child: Row(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      const Icon(Icons.task_alt_rounded, size: 28),
                      const SizedBox(width: 12),
                      Expanded(
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            Text(
                              record.fileName,
                              style: Theme.of(context).textTheme.titleSmall,
                            ),
                            const SizedBox(height: 4),
                            Text(
                              '${record.peerId} · ${_formatBytes(record.bytes)}',
                              style: Theme.of(context).textTheme.bodySmall,
                            ),
                            const SizedBox(height: 4),
                            SelectableText(
                              'SHA-256: ${record.sha256}',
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
          const SizedBox(height: 8),
          const Text(
            'O histórico atual é mantido em memória e é limpo quando o processo do aplicativo termina. A persistência permanente será consolidada junto ao armazenamento de dados da versão de publicação.',
          ),
        ],
      ),
    );
  }
}
