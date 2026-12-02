import 'package:material_ui/material_ui.dart';

import '../../shared/widgets/droply_widgets.dart';

class HomePage extends StatelessWidget {
  const HomePage({super.key});

  @override
  Widget build(BuildContext context) {
    final scheme = Theme.of(context).colorScheme;

    return PageFrame(
      title: 'Seu espaço de transferências',
      subtitle: 'Compartilhe arquivos entre seus dispositivos.',
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          SurfaceCard(
            padding: const EdgeInsets.all(24),
            child: LayoutBuilder(
              builder: (context, constraints) {
                final compact = constraints.maxWidth < 560;
                final intro = Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Container(
                      padding: const EdgeInsets.symmetric(
                        horizontal: 11,
                        vertical: 6,
                      ),
                      decoration: BoxDecoration(
                        color: scheme.primaryContainer,
                        borderRadius: BorderRadius.circular(30),
                      ),
                      child: Text(
                        'COMPARTILHAMENTO SIMPLES',
                        style: TextStyle(
                          color: scheme.onPrimaryContainer,
                          fontSize: 10,
                          fontWeight: FontWeight.w800,
                          letterSpacing: 0.8,
                        ),
                      ),
                    ),
                    const SizedBox(height: 17),
                    Text(
                      'Seus arquivos.\nSem complicação.',
                      style: Theme.of(context).textTheme.headlineMedium
                          ?.copyWith(
                            fontWeight: FontWeight.w800,
                            height: 1.12,
                            letterSpacing: -0.8,
                          ),
                    ),
                    const SizedBox(height: 12),
                    Text(
                      'O Droply reúne em um só lugar as ferramentas para enviar e receber arquivos.',
                      style: Theme.of(context).textTheme.bodyMedium
                          ?.copyWith(color: scheme.onSurfaceVariant),
                    ),
                  ],
                );

                final artwork = Container(
                  width: compact ? double.infinity : 190,
                  height: 150,
                  decoration: BoxDecoration(
                    gradient: LinearGradient(
                      begin: Alignment.topLeft,
                      end: Alignment.bottomRight,
                      colors: [scheme.primary, scheme.tertiary],
                    ),
                    borderRadius: BorderRadius.circular(22),
                  ),
                  child: const Icon(
                    Icons.devices_rounded,
                    color: Colors.white,
                    size: 76,
                  ),
                );

                return compact
                    ? Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [intro, const SizedBox(height: 22), artwork],
                      )
                    : Row(
                        children: [
                          Expanded(child: intro),
                          const SizedBox(width: 22),
                          artwork,
                        ],
                      );
              },
            ),
          ),
          const SizedBox(height: 24),
          const SectionTitle('Visão geral'),
          const SizedBox(height: 12),
          LayoutBuilder(
            builder: (context, constraints) {
              final columns = constraints.maxWidth > 720 ? 3 : 1;
              return GridView.count(
                crossAxisCount: columns,
                shrinkWrap: true,
                physics: const NeverScrollableScrollPhysics(),
                crossAxisSpacing: 12,
                mainAxisSpacing: 12,
                childAspectRatio: columns == 1 ? 3.2 : 2.1,
                children: const [
                  StatCard(
                    label: 'Dispositivos encontrados',
                    value: '0',
                    icon: Icons.devices_rounded,
                    color: Color(0xFF6C63F5),
                  ),
                  StatCard(
                    label: 'Transferências ativas',
                    value: '0',
                    icon: Icons.sync_rounded,
                    color: Color(0xFF20A77A),
                  ),
                  StatCard(
                    label: 'Arquivos transferidos',
                    value: '0',
                    icon: Icons.folder_rounded,
                    color: Color(0xFFE49B38),
                  ),
                ],
              );
            },
          ),
          const SizedBox(height: 24),
          const SectionTitle('Comece por aqui'),
          const SizedBox(height: 12),
          const SurfaceCard(
            child: Column(
              children: [
                QuickAction(
                  icon: Icons.upload_file_rounded,
                  title: 'Enviar arquivos',
                  description: 'Prepare o envio para outro dispositivo.',
                ),
                Divider(height: 26),
                QuickAction(
                  icon: Icons.download_rounded,
                  title: 'Receber arquivos',
                  description: 'Acesse a área de recebimento.',
                ),
                Divider(height: 26),
                QuickAction(
                  icon: Icons.devices_rounded,
                  title: 'Conectar dispositivos',
                  description: 'Consulte a área de dispositivos.',
                ),
              ],
            ),
          ),
        ],
      ),
    );
  }
}

class QuickAction extends StatelessWidget {
  final IconData icon;
  final String title;
  final String description;

  const QuickAction({
    super.key,
    required this.icon,
    required this.title,
    required this.description,
  });

  @override
  Widget build(BuildContext context) {
    return Row(
      children: [
        Icon(icon, color: Theme.of(context).colorScheme.primary, size: 25),
        const SizedBox(width: 14),
        Expanded(
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Text(title, style: const TextStyle(fontWeight: FontWeight.w700)),
              const SizedBox(height: 3),
              Text(
                description,
                style: Theme.of(context).textTheme.bodySmall?.copyWith(
                  color: Theme.of(context).colorScheme.onSurfaceVariant,
                ),
              ),
            ],
          ),
        ),
        Icon(
          Icons.chevron_right_rounded,
          color: Theme.of(context).colorScheme.onSurfaceVariant,
        ),
      ],
    );
  }
}
