import 'package:material_ui/material_ui.dart';

import '../../shared/widgets/droply_widgets.dart';

class SendPage extends StatelessWidget {
  const SendPage({super.key});

  @override
  Widget build(BuildContext context) {
    return PageFrame(
      title: 'Enviar arquivos',
      subtitle: 'Prepare arquivos para compartilhar com outro dispositivo.',
      child: SurfaceCard(
        child: EmptyState(
          icon: Icons.cloud_upload_outlined,
          title: 'Pronto para enviar?',
          description: 'A seleção de arquivos e o envio real serão conectados ao mecanismo de transferência nas próximas fases.',
          action: OutlinedButton.icon(
            onPressed: () => ScaffoldMessenger.of(context).showSnackBar(
              const SnackBar(
                content: Text(
                  'A seleção real de arquivos será habilitada na integração de transferências.',
                ),
              ),
            ),
            icon: const Icon(Icons.attach_file_rounded),
            label: const Text('Seleção de arquivos ainda não disponível'),
          ),
        ),
      ),
    );
  }
}
