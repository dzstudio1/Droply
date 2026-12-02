import 'package:material_ui/material_ui.dart';

import '../../features/home/home_page.dart';
import '../../features/devices/devices_page.dart';
import '../../features/send/send_page.dart';
import '../../features/receive/receive_page.dart';
import '../../features/transfers/transfers_page.dart';
import '../../features/history/history_page.dart';
import '../../features/settings/settings_page.dart';
import '../../features/tools/tools_page.dart';

class DroplyDestination {
  final String label;
  final IconData icon;
  final IconData selectedIcon;

  const DroplyDestination(this.label, this.icon, this.selectedIcon);
}

const destinations = [
  DroplyDestination('Início', Icons.home_outlined, Icons.home_rounded),
  DroplyDestination(
    'Dispositivos',
    Icons.devices_outlined,
    Icons.devices_rounded,
  ),
  DroplyDestination(
    'Enviar',
    Icons.upload_file_outlined,
    Icons.upload_file_rounded,
  ),
  DroplyDestination('Receber', Icons.download_outlined, Icons.download_rounded),
  DroplyDestination(
    'Transferências',
    Icons.sync_alt_outlined,
    Icons.sync_alt_rounded,
  ),
  DroplyDestination('Histórico', Icons.history_rounded, Icons.history_rounded),
  DroplyDestination(
    'Configurações',
    Icons.settings_outlined,
    Icons.settings_rounded,
  ),
];

class DroplyShell extends StatefulWidget {
  final bool isDark;
  final ValueChanged<bool> onThemeChanged;

  const DroplyShell({
    super.key,
    required this.isDark,
    required this.onThemeChanged,
  });

  @override
  State<DroplyShell> createState() => _DroplyShellState();
}

class _DroplyShellState extends State<DroplyShell> {
  int selectedIndex = 0;
  bool _showTools = false;

  void _navigate(int index) {
    setState(() {
      selectedIndex = index;
      _showTools = false;
    });
  }

  void _openTools() => setState(() => _showTools = true);

  Widget _page() {
    if (_showTools) return const ToolsPage();
    switch (selectedIndex) {
      case 0:
        return const HomePage();
      case 1:
        return const DevicesPage();
      case 2:
        return const SendPage();
      case 3:
        return const ReceivePage();
      case 4:
        return const TransfersPage();
      case 5:
        return const HistoryPage();
      case 6:
        return SettingsPage(
          isDark: widget.isDark,
          onThemeChanged: widget.onThemeChanged,
        );
      default:
        return const HomePage();
    }
  }

  @override
  Widget build(BuildContext context) {
    final wide = MediaQuery.sizeOf(context).width >= 850;
    final colorScheme = Theme.of(context).colorScheme;

    return Scaffold(
      appBar: AppBar(
        titleSpacing: 22,
        title: Row(
          children: [
            Container(
              width: 34,
              height: 34,
              decoration: BoxDecoration(
                color: colorScheme.primary,
                borderRadius: BorderRadius.circular(11),
              ),
              child: const Icon(
                Icons.swap_horiz_rounded,
                color: Colors.white,
                size: 23,
              ),
            ),
            const SizedBox(width: 11),
            const Text(
              'Droply',
              style: TextStyle(
                fontWeight: FontWeight.w800,
                letterSpacing: -0.5,
              ),
            ),
          ],
        ),
        actions: [
          IconButton(
            tooltip: 'Ferramentas',
            onPressed: _openTools,
            icon: const Icon(Icons.build_rounded),
          ),
          IconButton(
            tooltip: 'Alternar tema',
            onPressed: () => widget.onThemeChanged(!widget.isDark),
            icon: Icon(
              widget.isDark
                  ? Icons.light_mode_outlined
                  : Icons.dark_mode_outlined,
            ),
          ),
          const SizedBox(width: 12),
        ],
      ),
      body: Row(
        children: [
          if (wide)
            NavigationRail(
              selectedIndex: selectedIndex,
              onDestinationSelected: _navigate,
              labelType: NavigationRailLabelType.all,
              groupAlignment: -0.8,
              destinations: [
                for (final item in destinations)
                  NavigationRailDestination(
                    icon: Icon(item.icon),
                    selectedIcon: Icon(item.selectedIcon),
                    label: Text(item.label),
                  ),
              ],
            ),
          if (wide) const VerticalDivider(width: 1, thickness: 1),
          Expanded(
            child: AnimatedSwitcher(
              duration: const Duration(milliseconds: 220),
              switchInCurve: Curves.easeOutCubic,
              switchOutCurve: Curves.easeInCubic,
              child: KeyedSubtree(
                key: ValueKey(_showTools ? 'tools' : selectedIndex),
                child: _page(),
              ),
            ),
          ),
        ],
      ),
      bottomNavigationBar: wide
          ? null
          : NavigationBar(
              selectedIndex: selectedIndex,
              onDestinationSelected: _navigate,
              destinations: [
                for (final item in destinations)
                  NavigationDestination(
                    icon: Icon(item.icon),
                    selectedIcon: Icon(item.selectedIcon),
                    label: item.label,
                  ),
              ],
            ),
    );
  }
}
