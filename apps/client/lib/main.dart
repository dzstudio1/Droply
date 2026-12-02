import 'package:material_ui/material_ui.dart';
import 'app/droply_app.dart';

export 'app/droply_app.dart';

Future<void> main() async {
  WidgetsFlutterBinding.ensureInitialized();
  await initializeDroply();
}
