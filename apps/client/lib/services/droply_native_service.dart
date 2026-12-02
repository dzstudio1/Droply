import 'package:droply_app/src/rust/api/simple.dart' as rust;

/// Camada Dart para acesso as funcoes Rust do Droply.
///
/// A interface Flutter existente nao e substituida.
class DroplyNativeService {
  Future<String> transferLocalFile({
    required String sourcePath,
    required String destinationPath,
  }) {
    return rust.transferLocalFile(
      sourcePath: sourcePath,
      destinationPath: destinationPath,
    );
  }

  Future<List<String>> discoverDevices({int timeoutMilliseconds = 5000}) {
    return rust.discoverDevices(timeoutMs: BigInt.from(timeoutMilliseconds));
  }

  Future<List<int>> generateDeviceSecret() {
    return rust.generateDeviceSecret();
  }

  Future<String> deviceFingerprint(List<int> data) {
    return rust.deviceFingerprint(data: data);
  }

  Future<List<int>> encodeDeviceAnnouncement({
    required String deviceId,
    required String deviceName,
    required int transferPort,
  }) {
    return rust.encodeDeviceAnnouncement(
      deviceId: deviceId,
      deviceName: deviceName,
      transferPort: transferPort,
    );
  }
}
