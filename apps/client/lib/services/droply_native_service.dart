import 'dart:io';

import 'package:droply_app/src/rust/api/simple.dart' as rust;

const int droplyTransferPort = 45822;
const int droplyDiscoveryPort = 45821;

class DiscoveredDevice {
  const DiscoveredDevice({
    required this.id,
    required this.name,
    required this.port,
    required this.address,
  });

  final String id;
  final String name;
  final int port;
  final String address;

  factory DiscoveredDevice.fromNativeRecord(String record) {
    final fields = record.split('|');
    if (fields.length != 4) {
      throw FormatException('Registro de descoberta invalido: $record');
    }

    final port = int.tryParse(fields[2]);
    if (fields[0].isEmpty || fields[1].isEmpty || port == null || port <= 0) {
      throw FormatException('Campos de dispositivo invalidos: $record');
    }

    return DiscoveredDevice(
      id: fields[0],
      name: fields[1],
      port: port,
      address: fields[3],
    );
  }
}

class PairingStart {
  const PairingStart({required this.sessionId, required this.offer});

  final String sessionId;
  final String offer;
}

class PairingPreview {
  const PairingPreview({
    required this.deviceId,
    required this.deviceName,
    required this.verificationCode,
    required this.fingerprint,
  });

  final String deviceId;
  final String deviceName;
  final String verificationCode;
  final String fingerprint;
}

class PairedDevice {
  const PairedDevice({
    required this.id,
    required this.name,
    required this.fingerprint,
  });

  final String id;
  final String name;
  final String fingerprint;

  factory PairedDevice.fromNativeRecord(String record) {
    final fields = record.split('|');
    if (fields.length != 3) {
      throw FormatException('Registro de pareamento invalido: $record');
    }
    return PairedDevice(id: fields[0], name: fields[1], fingerprint: fields[2]);
  }
}

class RecentTransfer {
  const RecentTransfer({
    required this.peerId,
    required this.fileName,
    required this.bytes,
    required this.sha256,
  });

  final String peerId;
  final String fileName;
  final int bytes;
  final String sha256;

  factory RecentTransfer.fromNativeRecord(String record) {
    final fields = record.split('|');
    if (fields.length != 4) {
      throw FormatException('Registro de transferencia invalido: $record');
    }
    return RecentTransfer(
      peerId: fields[0],
      fileName: fields[1],
      bytes: int.tryParse(fields[2]) ?? 0,
      sha256: fields[3],
    );
  }
}

/// Fachada Dart para o núcleo Rust. A identidade estável e as chaves dos pares
/// são mantidas no cofre nativo do sistema operacional.
class DroplyNativeService {
  static Future<String>? _deviceIdFuture;
  static Future<String> get _deviceId =>
      _deviceIdFuture ??= rust.getOrCreateDeviceId();

  static String _resolveDeviceName() {
    try {
      final host = Platform.localHostname.trim();
      if (host.isNotEmpty && host.toLowerCase() != 'localhost') {
        return host.length > 128 ? host.substring(0, 128) : host;
      }
    } catch (_) {
      // Alguns ambientes móveis não fornecem hostname.
    }
    return 'Droply ${Platform.operatingSystem}';
  }

  Future<String> get deviceId => _deviceId;

  Future<String> transferLocalFile({
    required String sourcePath,
    required String destinationPath,
  }) {
    return rust.transferLocalFile(
      sourcePath: sourcePath,
      destinationPath: destinationPath,
    );
  }

  Future<List<DiscoveredDevice>> discoverDevices({
    int timeoutMilliseconds = 5000,
  }) async {
    final records = await rust.discoverDevices(
      deviceId: await _deviceId,
      deviceName: _resolveDeviceName(),
      transferPort: droplyTransferPort,
      timeoutMs: BigInt.from(timeoutMilliseconds),
    );
    return records
        .map(DiscoveredDevice.fromNativeRecord)
        .toList(growable: false);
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

  Future<PairingStart> startPairingSession() async {
    final result = await rust.startPairingSession(
      deviceId: await _deviceId,
      deviceName: _resolveDeviceName(),
    );
    if (result.length != 2) {
      throw StateError('Resposta invalida ao iniciar pareamento');
    }
    return PairingStart(sessionId: result[0], offer: result[1]);
  }

  Future<PairingPreview> preparePairingSession({
    required String sessionId,
    required String peerOffer,
  }) async {
    final result = await rust.preparePairingSession(
      sessionId: sessionId,
      peerOfferJson: peerOffer,
    );
    if (result.length != 4) {
      throw StateError('Resposta invalida ao verificar pareamento');
    }
    return PairingPreview(
      deviceId: result[0],
      deviceName: result[1],
      verificationCode: result[2],
      fingerprint: result[3],
    );
  }

  Future<PairedDevice> confirmPairingSession({
    required String sessionId,
    required String verificationCode,
  }) async {
    final result = await rust.confirmPairingSession(
      sessionId: sessionId,
      displayedCode: verificationCode,
    );
    return PairedDevice.fromNativeRecord(result);
  }

  Future<List<PairedDevice>> listPairedDevices() async {
    final records = await rust.listPairedDevices();
    return records.map(PairedDevice.fromNativeRecord).toList(growable: false);
  }

  Future<bool> revokePairedDevice(String peerDeviceId) {
    return rust.revokePairedDevice(peerDeviceId: peerDeviceId);
  }

  Future<String> sendFileToDevice({
    required String address,
    required int port,
    required String peerDeviceId,
    required String sourcePath,
  }) async {
    return rust.sendFileToDevice(
      address: address,
      port: port,
      localDeviceId: await _deviceId,
      peerDeviceId: peerDeviceId,
      sourcePath: sourcePath,
    );
  }

  Future<String> startReceiver({
    String destinationDirectory = '',
    int port = droplyTransferPort,
  }) async {
    if (destinationDirectory.isEmpty) {
      throw ArgumentError('Selecione uma pasta para receber arquivos.');
    }
    return rust.startReceiver(
      port: port,
      localDeviceId: await _deviceId,
      destinationDirectory: destinationDirectory,
    );
  }

  Future<void> stopReceiver() => rust.stopReceiver();

  Future<String> receiverStatus() => rust.receiverStatus();

  Future<List<RecentTransfer>> listRecentTransfers() async {
    final records = await rust.listRecentTransfers();
    return records.map(RecentTransfer.fromNativeRecord).toList(growable: false);
  }

  Future<void> clearRecentTransfers() => rust.clearRecentTransfers();
}
