import 'package:material_ui/material_ui.dart';

import '../../shared/widgets/droply_widgets.dart';

class ReceivePage extends StatelessWidget {
  const ReceivePage({super.key});

  @override
  Widget build(BuildContext context) {
    return PageFrame(
      title: 'Receber arquivos',
      subtitle: 'Configure a área de recebimento de arquivos.',
      child: const SurfaceCard(
        child: EmptyState(
          icon: Icons.move_to_inbox_outlined,
          title: 'Aguardando conexão',
          description: 'Quando o protocolo de recebimento estiver implementado, esta tela mostrará solicitações e arquivos recebidos.',
        ),
      ),
    );
  }
}
