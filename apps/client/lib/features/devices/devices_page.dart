import 'package:material_ui/material_ui.dart';

import '../../shared/widgets/droply_widgets.dart';

class DevicesPage extends StatelessWidget {
  const DevicesPage({super.key});

  @override
  Widget build(BuildContext context) {
    return PageFrame(
      title: 'Dispositivos',
      subtitle:
          'Gerencie os dispositivos disponíveis para compartilhar arquivos.',
      actions: [
        IconButton(
          tooltip: 'Atualizar lista',
          onPressed: () => ScaffoldMessenger.of(context).showSnackBar(
            const SnackBar(
              content: Text(
                'A descoberta de dispositivos será integrada nas próximas fases.',
              ),
            ),
          ),
          icon: const Icon(Icons.refresh_rounded),
        ),
      ],
      child: const SurfaceCard(
        child: EmptyState(
          icon: Icons.devices_other_rounded,
          title: 'Nenhum dispositivo encontrado',
          description: 'Quando a descoberta de dispositivos estiver integrada, os dispositivos disponíveis aparecerão aqui.',
        ),
      ),
    );
  }
}
