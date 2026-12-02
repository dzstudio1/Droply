import 'package:material_ui/material_ui.dart';

import '../../shared/widgets/droply_widgets.dart';

class HistoryPage extends StatelessWidget {
  const HistoryPage({super.key});

  @override
  Widget build(BuildContext context) {
    return PageFrame(
      title: 'Histórico',
      subtitle: 'Consulte suas transferências anteriores.',
      actions: [
        IconButton(
          tooltip: 'Limpar histórico',
          onPressed: () => ScaffoldMessenger.of(context).showSnackBar(
            const SnackBar(
              content: Text(
                'O histórico será conectado ao armazenamento nas próximas fases.',
              ),
            ),
          ),
          icon: const Icon(Icons.delete_outline_rounded),
        ),
      ],
      child: const SurfaceCard(
        child: EmptyState(
          icon: Icons.history_rounded,
          title: 'Seu histórico está vazio',
          description: 'Quando o armazenamento do histórico estiver integrado, suas transferências anteriores aparecerão aqui.',
        ),
      ),
    );
  }
}
