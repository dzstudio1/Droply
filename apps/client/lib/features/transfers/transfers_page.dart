import 'package:material_ui/material_ui.dart';

import '../../shared/widgets/droply_widgets.dart';

class TransfersPage extends StatelessWidget {
  const TransfersPage({super.key});

  @override
  Widget build(BuildContext context) {
    return PageFrame(
      title: 'Transferências',
      subtitle: 'Acompanhe o andamento dos envios e recebimentos.',
      child: const SurfaceCard(
        child: EmptyState(
          icon: Icons.sync_alt_rounded,
          title: 'Nenhuma transferência ativa',
          description: 'As transferências em andamento serão exibidas aqui quando o mecanismo de transferência estiver integrado.',
        ),
      ),
    );
  }
}
