import 'package:material_ui/material_ui.dart';
import '../src/rust/frb_generated.dart';

import 'navigation/droply_shell.dart';

Future<void> initializeDroply() async {
  try {
    await RustLib.init();
    runApp(const DroplyApp());
  } catch (error) {
    runApp(DroplyStartupErrorApp(error: error.toString()));
  }
}

class DroplyStartupErrorApp extends StatelessWidget {
  final String error;

  const DroplyStartupErrorApp({super.key, required this.error});

  @override
  Widget build(BuildContext context) {
    return MaterialApp(
      title: 'Droply - erro de inicializacao',
      home: Scaffold(
        body: SafeArea(
          child: Center(
            child: Padding(
              padding: const EdgeInsets.all(28),
              child: ConstrainedBox(
                constraints: const BoxConstraints(maxWidth: 560),
                child: Column(
                  mainAxisSize: MainAxisSize.min,
                  children: [
                    const Icon(Icons.error_outline_rounded, size: 52),
                    const SizedBox(height: 18),
                    const Text(
                      'Nao foi possivel iniciar o nucleo nativo do Droply.',
                      textAlign: TextAlign.center,
                      style: TextStyle(
                        fontSize: 20,
                        fontWeight: FontWeight.w700,
                      ),
                    ),
                    const SizedBox(height: 12),
                    SelectableText(error, textAlign: TextAlign.center),
                    const SizedBox(height: 22),
                    FilledButton.icon(
                      onPressed: initializeDroply,
                      icon: const Icon(Icons.refresh_rounded),
                      label: const Text('Tentar novamente'),
                    ),
                  ],
                ),
              ),
            ),
          ),
        ),
      ),
    );
  }
}

class DroplyApp extends StatefulWidget {
  const DroplyApp({super.key});

  @override
  State<DroplyApp> createState() => _DroplyAppState();
}

class _DroplyAppState extends State<DroplyApp> {
  ThemeMode _themeMode = ThemeMode.dark;

  void _setDarkMode(bool enabled) {
    setState(() {
      _themeMode = enabled ? ThemeMode.dark : ThemeMode.light;
    });
  }

  @override
  Widget build(BuildContext context) {
    const seed = Color(0xFF6C63F5);

    return MaterialApp(
      title: 'Droply',
      debugShowCheckedModeBanner: false,
      themeMode: _themeMode,
      theme: ThemeData(
        useMaterial3: true,
        colorScheme: ColorScheme.fromSeed(
          seedColor: seed,
          brightness: Brightness.light,
        ),
        scaffoldBackgroundColor: const Color(0xFFF5F6FA),
        appBarTheme: const AppBarTheme(
          backgroundColor: Color(0xFFF5F6FA),
          surfaceTintColor: Colors.transparent,
        ),
        cardTheme: CardThemeData(
          elevation: 0,
          color: Colors.white,
          shape: RoundedRectangleBorder(
            borderRadius: BorderRadius.circular(20),
            side: const BorderSide(color: Color(0xFFE8EAF1)),
          ),
        ),
      ),
      darkTheme: ThemeData(
        useMaterial3: true,
        colorScheme: ColorScheme.fromSeed(
          seedColor: seed,
          brightness: Brightness.dark,
          surface: const Color(0xFF171923),
        ),
        scaffoldBackgroundColor: const Color(0xFF101116),
        appBarTheme: const AppBarTheme(
          backgroundColor: Color(0xFF101116),
          surfaceTintColor: Colors.transparent,
        ),
        cardTheme: CardThemeData(
          elevation: 0,
          color: const Color(0xFF191C26),
          shape: RoundedRectangleBorder(
            borderRadius: BorderRadius.circular(20),
            side: const BorderSide(color: Color(0xFF292D3A)),
          ),
        ),
      ),
      home: DroplyShell(
        isDark: _themeMode == ThemeMode.dark,
        onThemeChanged: _setDarkMode,
      ),
    );
  }
}
