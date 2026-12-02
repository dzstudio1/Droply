import 'dart:io';

import 'package:flutter_test/flutter_test.dart';
import 'package:droply_app/main.dart';
import 'package:droply_app/services/droply_native_service.dart';
import 'package:droply_app/src/rust/frb_generated.dart';
import 'package:integration_test/integration_test.dart';

void main() {
  IntegrationTestWidgetsFlutterBinding.ensureInitialized();

  testWidgets('Droply inicia e executa as APIs Rust sem expor chaves ao Dart', (
    tester,
  ) async {
    await RustLib.init();

    final native = DroplyNativeService();

    // Entrada publica de teste; nenhuma chave privada e transferida ao Dart.
    final fingerprintInput = 'droply-integration-test'.codeUnits;
    final fingerprint = await native.deviceFingerprint(fingerprintInput);
    expect(fingerprint, hasLength(64));
    expect(RegExp(r'^[0-9a-fA-F]{64}$').hasMatch(fingerprint), isTrue);

    final announcement = await native.encodeDeviceAnnouncement(
      deviceId: 'droply-test-device',
      deviceName: 'Droply Integration Test',
      transferPort: 45822,
    );
    expect(announcement.take(4).toList(), equals([68, 80, 76, 89]));
    expect(announcement.length, greaterThan(10));

    final tempDirectory = await Directory.systemTemp.createTemp(
      'droply_native_integration_',
    );
    try {
      final source = File(
        '${tempDirectory.path}${Platform.pathSeparator}source.txt',
      );
      final destination = File(
        '${tempDirectory.path}${Platform.pathSeparator}destination.txt',
      );
      const payload = 'Droply native bridge integration test';
      await source.writeAsString(payload);

      final transferReport = await native.transferLocalFile(
        sourcePath: source.path,
        destinationPath: destination.path,
      );

      expect(transferReport, contains('Transferencia local concluida'));
      expect(await destination.readAsString(), equals(payload));
    } finally {
      await tempDirectory.delete(recursive: true);
    }

    final devices = await native.discoverDevices(timeoutMilliseconds: 100);
    expect(devices, isA<List<DiscoveredDevice>>());

    await tester.pumpWidget(const DroplyApp());
    await tester.pumpAndSettle();

    expect(find.text('Droply'), findsOneWidget);
    expect(find.text('Seu espaço de transferências'), findsOneWidget);
  });
}
