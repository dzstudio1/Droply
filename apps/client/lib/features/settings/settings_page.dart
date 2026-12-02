import 'package:material_ui/material_ui.dart';

import '../../shared/widgets/droply_widgets.dart';

class SettingsPage extends StatelessWidget {
  final bool isDark;
  final ValueChanged<bool> onThemeChanged;

  const SettingsPage({
    super.key,
    required this.isDark,
    required this.onThemeChanged,
  });

  @override
  Widget build(BuildContext context) {
    return PageFrame(
      title: 'Configurações',
      subtitle: 'Personalize a aparência e as preferências do Droply.',
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          const SectionTitle('Aparência'),
          const SizedBox(height: 12),
          SurfaceCard(
            padding: EdgeInsets.zero,
            child: SwitchListTile(
              secondary: Icon(
                isDark ? Icons.dark_mode_rounded : Icons.light_mode_rounded,
                color: Theme.of(context).colorScheme.primary,
              ),
              title: const Text('Tema escuro'),
              subtitle: const Text('Ative ou desative a aparência escura.'),
              value: isDark,
              onChanged: onThemeChanged,
            ),
          ),
          const SizedBox(height: 24),
          const SectionTitle('Aplicativo'),
          const SizedBox(height: 12),
          const SurfaceCard(
            child: Column(
              children: [
                SettingsInfoRow(
                  icon: Icons.info_outline_rounded,
                  title: 'Nome',
                  value: 'Droply',
                ),
                Divider(height: 25),
                SettingsInfoRow(
                  icon: Icons.tag_rounded,
                  title: 'Versão',
                  value: '0.1.0',
                ),
                Divider(height: 25),
                SettingsInfoRow(
                  icon: Icons.code_rounded,
                  title: 'Projeto',
                  value: 'Open source',
                ),
              ],
            ),
          ),
          const SizedBox(height: 24),
          const SectionTitle('Privacidade'),
          const SizedBox(height: 12),
          const SurfaceCard(
            child: Row(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Icon(Icons.shield_outlined),
                SizedBox(width: 13),
                Expanded(
                  child: Text(
                    'As opções de segurança, permissões e privacidade serão conectadas aos módulos correspondentes nas próximas fases.',
                  ),
                ),
              ],
            ),
          ),
        ],
      ),
    );
  }
}

class SettingsInfoRow extends StatelessWidget {
  final IconData icon;
  final String title;
  final String value;

  const SettingsInfoRow({
    super.key,
    required this.icon,
    required this.title,
    required this.value,
  });

  @override
  Widget build(BuildContext context) {
    return Row(
      children: [
        Icon(icon, color: Theme.of(context).colorScheme.primary),
        const SizedBox(width: 13),
        Expanded(
          child: Text(
            title,
            style: const TextStyle(fontWeight: FontWeight.w600),
          ),
        ),
        Text(
          value,
          style: Theme.of(context).textTheme.bodySmall
              ?.copyWith(color: Theme.of(context).colorScheme.onSurfaceVariant),
        ),
      ],
    );
  }
}
