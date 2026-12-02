import 'package:material_ui/material_ui.dart';

import '../../services/droply_native_service.dart';
import '../../shared/widgets/droply_widgets.dart';

class TransfersPage extends StatefulWidget {
  const TransfersPage({super.key});

  @override
  State<TransfersPage> createState() => _TransfersPageState();
}

class _TransfersPageState extends State<TransfersPage> {
  final DroplyNativeService _native = DroplyNativeService();
  String _receiverStatus = 'stopped';
  List<RecentTransfer> _recent = const [];
  bool _loading = false;
  String? _error;

  @override
  void initState() {
    super.initState();
    _refresh();
  }

  Future<void> _refresh() async {
    setState(() => _loading = true);
    try {
      final result = await Future.wait([
        _native.receiverStatus(),
        _native.listRecentTransfers(),
      ]);
      if (!mounted) return;
      setState(() {
        _receiverStatus = result[0] as String;
        _recent = result[1] as List<RecentTransfer>;
      });
    } catch (error) {
      if (mounted) setState(() => _error = error.toString());
    } finally {
      if (mounted) setState(() => _loading = false);
    }
  }

  @override
  Widget build(BuildContext context) {
    final receiverActive = _receiverStatus.startsWith('running|');
    return PageFrame(
      title: 'Transferências',
      subtitle: 'Estado do serviço de recebimento e transferências concluídas.',
      actions: [
        IconButton(
          tooltip: 'Atualizar',
          onPressed: _loading ? null : _refresh,
          icon: const Icon(Icons.refresh_rounded),
        ),
      ],
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          SurfaceCard(
            child: Row(
              children: [
                Icon(
                  receiverActive
                      ? Icons.wifi_tethering_rounded
                      : Icons.wifi_off_rounded,
                  color: receiverActive
                      ? Theme.of(context).colorScheme.primary
                      : Theme.of(context).colorScheme.onSurfaceVariant,
                ),
                const SizedBox(width: 12),
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(
                        receiverActive
                            ? 'Servidor de recebimento ativo'
                            : 'Servidor de recebimento parado',
                        style: Theme.of(context).textTheme.titleSmall,
                      ),
                      Text(
                        receiverActive
                            ? 'TCP ${_receiverStatus.split('|').elementAtOrNull(1) ?? '45822'}'
                            : 'Abra a tela Receber para iniciar o servidor.',
                        style: Theme.of(context).textTheme.bodySmall,
                      ),
                    ],
                  ),
                ),
                Chip(label: Text(receiverActive ? 'Ativo' : 'Parado')),
              ],
            ),
          ),
          if (_error != null) ...[
            const SizedBox(height: 12),
            SurfaceCard(child: SelectableText(_error!)),
          ],
          const SizedBox(height: 18),
          SectionTitle(
            'Concluídas nesta sessão',
            trailing: '${_recent.length}',
          ),
          const SizedBox(height: 10),
          if (_loading) const LinearProgressIndicator(),
          if (_recent.isEmpty && !_loading)
            const SurfaceCard(
              child: EmptyState(
                icon: Icons.sync_alt_rounded,
                title: 'Nenhuma transferência concluída',
                description: 'Use Enviar ou Receber para iniciar uma transferência com um dispositivo confiável.',
              ),
            )
          else
            ..._recent.map(
              (item) => Padding(
                padding: const EdgeInsets.only(bottom: 10),
                child: SurfaceCard(
                  child: Row(
                    children: [
                      const Icon(Icons.check_circle_outline_rounded),
                      const SizedBox(width: 12),
                      Expanded(
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            Text(
                              item.fileName,
                              style: Theme.of(context).textTheme.titleSmall,
                            ),
                            Text(
                              '${item.peerId} · ${item.bytes} bytes',
                              style: Theme.of(context).textTheme.bodySmall,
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
