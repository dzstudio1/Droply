import 'package:flutter_test/flutter_test.dart';
import 'package:droply_app/services/droply_native_service.dart';

void main() {
  group('DiscoveredDevice.fromNativeRecord', () {
    test('converts the native discovery record', () {
      final device = DiscoveredDevice.fromNativeRecord(
        'phone-01|Droply Phone|45822|192.168.1.24',
      );

      expect(device.id, 'phone-01');
      expect(device.name, 'Droply Phone');
      expect(device.port, 45822);
      expect(device.address, '192.168.1.24');
    });

    test('rejects a record with missing fields', () {
      expect(
        () => DiscoveredDevice.fromNativeRecord('phone-01|Droply Phone|45822'),
        throwsFormatException,
      );
    });

    test('rejects an invalid transfer port', () {
      expect(
        () => DiscoveredDevice.fromNativeRecord(
          'phone-01|Droply Phone|invalid|192.168.1.24',
        ),
        throwsFormatException,
      );
    });
  });

  group('PairedDevice.fromNativeRecord', () {
    test('converts peer metadata without receiving a session key', () {
      final device = PairedDevice.fromNativeRecord(
        'phone-01|Droply Phone|0123456789abcdef',
      );

      expect(device.id, 'phone-01');
      expect(device.name, 'Droply Phone');
      expect(device.fingerprint, '0123456789abcdef');
    });

    test('rejects malformed pairing metadata', () {
      expect(
        () => PairedDevice.fromNativeRecord('phone-01|Droply Phone'),
        throwsFormatException,
      );
    });
  });
}
