import 'package:flutter/services.dart';
import 'package:material_ui/material_ui.dart';

import '../../services/droply_native_service.dart';
import '../../shared/widgets/droply_widgets.dart';

class DevicesPage extends StatefulWidget {
  const DevicesPage({super.key});

  @override
  State<DevicesPage> createState() => _DevicesPageState();
}

class _DevicesPageState extends State<DevicesPage> {
  final DroplyNativeService _native = DroplyNativeService();
  List<DiscoveredDevice> _devices = const [];
  List<PairedDevice> _paired = const [];
  bool _scanning = false;
  String? _error;

  @override
  void initState() {
    super.initState();
    _loadPairedDevices();
  }

  Future<void> _loadPairedDevices() async {
    try {
      final paired = await _native.listPairedDevices();
      if (mounted) setState(() => _paired = paired);
    } catch (error) {
      if (mounted) setState(() => _error = error.toString());
    }
  }

  Future<void> _scan() async {
    if (_scanning) return;
    setState(() {
      _scanning = true;
      _error = null;
      _devices = const [];
    });

    try {
      final devices = await _native.discoverDevices(timeoutMilliseconds: 5000);
      if (!mounted) return;
      setState(() => _devices = devices);
      await _loadPairedDevices();
    } catch (error) {
      if (mounted) setState(() => _error = error.toString());
    } finally {
      if (mounted) setState(() => _scanning = false);
    }
  }

  Future<void> _pair(DiscoveredDevice device) async {
    final paired = await showDialog<PairedDevice>(
      context: context,
      barrierDismissible: false,
      builder: (_) => _PairingDialog(native: _native, expectedDevice: device),
    );

    if (!mounted || paired == null) return;
    setState(() {
      _paired = [..._paired.where((item) => item.id != paired.id), paired];
    });
    ScaffoldMessenger.of(context).showSnackBar(
      SnackBar(
        content: Text('${paired.name} foi salvo como dispositivo confiável.'),
      ),
    );
  }

  Future<void> _revoke(PairedDevice device) async {
    final confirmed = await showDialog<bool>(
      context: context,
      builder: (dialogContext) => AlertDialog(
        title: const Text('Revogar dispositivo?'),
        content: Text(
          'O dispositivo "${device.name}" perderá a confiança neste aparelho. Será necessário pareá-lo novamente para enviar arquivos.',
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.of(dialogContext).pop(false),
            child: const Text('Cancelar'),
          ),
          FilledButton(
            onPressed: () => Navigator.of(dialogContext).pop(true),
            child: const Text('Revogar'),
          ),
        ],
      ),
    );
    if (!mounted || confirmed != true) return;

    try {
      final removed = await _native.revokePairedDevice(device.id);
      if (!mounted) return;
      if (removed) {
        setState(() {
          _paired = _paired.where((item) => item.id != device.id).toList();
        });
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(
            content: Text(
              '${device.name} foi removido dos dispositivos confiáveis.',
            ),
          ),
        );
      }
    } catch (error) {
      if (mounted) setState(() => _error = error.toString());
    }
  }

  @override
  Widget build(BuildContext context) {
    final pairedIds = _paired.map((item) => item.id).toSet();

    return PageFrame(
      title: 'Dispositivos',
      subtitle: 'Encontre dispositivos na mesma rede e confira o pareamento.',
      actions: [
        IconButton(
          tooltip: 'Buscar dispositivos na rede',
          onPressed: _scanning ? null : _scan,
          icon: _scanning
              ? const SizedBox(
                  width: 20,
                  height: 20,
                  child: CircularProgressIndicator(strokeWidth: 2),
                )
              : const Icon(Icons.refresh_rounded),
        ),
      ],
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          SurfaceCard(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Row(
                  children: [
                    const Icon(Icons.wifi_tethering_rounded),
                    const SizedBox(width: 10),
                    Expanded(
                      child: Text(
                        _scanning
                            ? 'Procurando dispositivos...'
                            : 'Descoberta na rede local',
                        style: Theme.of(context).textTheme.titleMedium,
                      ),
                    ),
                    Text(
                      '${_devices.length}',
                      style: Theme.of(context).textTheme.titleMedium,
                    ),
                  ],
                ),
                const SizedBox(height: 8),
                Text(
                  'O Droply anuncia este dispositivo e escuta outros anuncios por 5 segundos. Os dois aparelhos precisam estar na mesma rede Wi-Fi ou LAN.',
                  style: Theme.of(context).textTheme.bodySmall,
                ),
                if (_scanning) ...[
                  const SizedBox(height: 14),
                  const LinearProgressIndicator(),
                ],
              ],
            ),
          ),
          if (_error != null) ...[
            const SizedBox(height: 12),
            SurfaceCard(
              child: Row(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  const Icon(Icons.error_outline_rounded, color: Colors.red),
                  const SizedBox(width: 10),
                  Expanded(child: SelectableText(_error!)),
                ],
              ),
            ),
          ],
          const SizedBox(height: 18),
          SectionTitle('Encontrados'),
          const SizedBox(height: 10),
          if (_devices.isEmpty && !_scanning)
            const SurfaceCard(
              child: EmptyState(
                icon: Icons.devices_other_rounded,
                title: 'Nenhum dispositivo encontrado',
                description: 'Toque em atualizar nos dois aparelhos. Confira se a rede permite broadcast UDP e se o firewall libera a porta 45821.',
              ),
            )
          else
            ..._devices.map((device) {
              final isPaired = pairedIds.contains(device.id);
              return Padding(
                padding: const EdgeInsets.only(bottom: 10),
                child: SurfaceCard(
                  child: Row(
                    children: [
                      const Icon(Icons.devices_rounded, size: 30),
                      const SizedBox(width: 12),
                      Expanded(
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            Text(
                              device.name,
                              style: Theme.of(context).textTheme.titleSmall,
                            ),
                            const SizedBox(height: 4),
                            Text(
                              '${device.address}:${device.port}',
                              style: Theme.of(context).textTheme.bodySmall,
                            ),
                            Text(
                              'ID: ${device.id}',
                              style: Theme.of(context).textTheme.labelSmall,
                            ),
                          ],
                        ),
                      ),
                      if (isPaired)
                        const Chip(
                          avatar: Icon(Icons.verified_rounded, size: 16),
                          label: Text('Vinculado'),
                        )
                      else
                        FilledButton.tonal(
                          onPressed: () => _pair(device),
                          child: const Text('Vincular'),
                        ),
                    ],
                  ),
                ),
              );
            }),
          if (_paired.isNotEmpty) ...[
            const SizedBox(height: 12),
            SectionTitle('Dispositivos confiáveis'),
            const SizedBox(height: 10),
            ..._paired.map(
              (device) => ListTile(
                leading: const Icon(Icons.verified_user_outlined),
                title: Text(device.name),
                subtitle: Text('Fingerprint: ${device.fingerprint}'),
                dense: true,
                trailing: IconButton(
                  tooltip: 'Revogar dispositivo',
                  onPressed: () => _revoke(device),
                  icon: const Icon(Icons.link_off_rounded),
                ),
              ),
            ),
          ],
        ],
      ),
    );
  }
}

class _PairingDialog extends StatefulWidget {
  const _PairingDialog({required this.native, required this.expectedDevice});

  final DroplyNativeService native;
  final DiscoveredDevice expectedDevice;

  @override
  State<_PairingDialog> createState() => _PairingDialogState();
}

class _PairingDialogState extends State<_PairingDialog> {
  final TextEditingController _peerOfferController = TextEditingController();
  PairingStart? _start;
  PairingPreview? _preview;
  String? _error;
  bool _busy = true;

  @override
  void initState() {
    super.initState();
    _createOffer();
  }

  @override
  void dispose() {
    _peerOfferController.dispose();
    super.dispose();
  }

  Future<void> _createOffer() async {
    try {
      final start = await widget.native.startPairingSession();
      if (mounted) setState(() => _start = start);
    } catch (error) {
      if (mounted) setState(() => _error = error.toString());
    } finally {
      if (mounted) setState(() => _busy = false);
    }
  }

  Future<void> _verifyPeer() async {
    final start = _start;
    final peerOffer = _peerOfferController.text.trim();
    if (start == null || peerOffer.isEmpty) {
      setState(() => _error = 'Cole a oferta de pareamento do outro aparelho.');
      return;
    }

    setState(() {
      _busy = true;
      _error = null;
      _preview = null;
    });

    try {
      final preview = await widget.native.preparePairingSession(
        sessionId: start.sessionId,
        peerOffer: peerOffer,
      );
      if (preview.deviceId != widget.expectedDevice.id) {
        throw StateError(
          'A oferta pertence a outro dispositivo. Confira o ID encontrado na rede.',
        );
      }
      if (mounted) setState(() => _preview = preview);
    } catch (error) {
      if (mounted) setState(() => _error = error.toString());
    } finally {
      if (mounted) setState(() => _busy = false);
    }
  }

  Future<void> _confirm() async {
    final start = _start;
    final preview = _preview;
    if (start == null || preview == null) return;

    setState(() {
      _busy = true;
      _error = null;
    });

    try {
      final paired = await widget.native.confirmPairingSession(
        sessionId: start.sessionId,
        verificationCode: preview.verificationCode,
      );
      if (mounted) Navigator.of(context).pop(paired);
    } catch (error) {
      if (mounted) setState(() => _error = error.toString());
    } finally {
      if (mounted && Navigator.of(context).canPop()) {
        setState(() => _busy = false);
      }
    }
  }

  Future<void> _copyOffer() async {
    final offer = _start?.offer;
    if (offer == null) return;
    await Clipboard.setData(ClipboardData(text: offer));
    if (mounted) {
      ScaffoldMessenger.of(context)
          .showSnackBar(const SnackBar(content: Text('Oferta copiada.')));
    }
  }

  @override
  Widget build(BuildContext context) {
    return AlertDialog(
      title: Text('Vincular ${widget.expectedDevice.name}'),
      content: SizedBox(
        width: 520,
        child: SingleChildScrollView(
          child: Column(
            mainAxisSize: MainAxisSize.min,
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              const Text(
                '1. Compartilhe sua oferta com o outro aparelho. Ela contem uma chave publica efemera, nao a chave privada.',
              ),
              const SizedBox(height: 8),
              if (_start == null && _busy)
                const LinearProgressIndicator()
              else if (_start != null) ...[
                Container(
                  width: double.infinity,
                  padding: const EdgeInsets.all(10),
                  decoration: BoxDecoration(
                    color: Theme.of(context)
                        .colorScheme
                        .surfaceContainerHighest,
                    borderRadius: BorderRadius.circular(12),
                  ),
                  child: SelectableText(
                    _start!.offer,
                    style: Theme.of(context).textTheme.bodySmall,
                  ),
                ),
                Align(
                  alignment: Alignment.centerRight,
                  child: TextButton.icon(
                    onPressed: _copyOffer,
                    icon: const Icon(Icons.copy_rounded),
                    label: const Text('Copiar oferta'),
                  ),
                ),
                const Divider(),
                const Text(
                  '2. Cole abaixo a oferta recebida do dispositivo encontrado.',
                ),
                const SizedBox(height: 8),
                TextField(
                  controller: _peerOfferController,
                  minLines: 3,
                  maxLines: 5,
                  decoration: const InputDecoration(
                    border: OutlineInputBorder(),
                    hintText: 'Cole aqui o JSON de pareamento',
                  ),
                ),
              ],
              if (_preview != null) ...[
                const SizedBox(height: 18),
                const Divider(),
                Text(
                  '3. Compare este codigo com o codigo exibido no outro aparelho.',
                  style: Theme.of(context).textTheme.bodyMedium,
                ),
                const SizedBox(height: 10),
                Center(
                  child: SelectableText(
                    _preview!.verificationCode,
                    style: Theme.of(context).textTheme.headlineLarge?.copyWith(
                      fontWeight: FontWeight.w800,
                      letterSpacing: 5,
                    ),
                  ),
                ),
                const SizedBox(height: 8),
                Text('Dispositivo: ${_preview!.deviceName}'),
                SelectableText(
                  'Fingerprint: ${_preview!.fingerprint}',
                  style: Theme.of(context).textTheme.bodySmall,
                ),
                const SizedBox(height: 8),
                const Text(
                  'Somente confirme se os seis digitos forem identicos nos dois aparelhos. Se forem diferentes, cancele o pareamento.',
                ),
              ],
              if (_error != null) ...[
                const SizedBox(height: 12),
                Text(
                  _error!,
                  style: TextStyle(color: Theme.of(context).colorScheme.error),
                ),
              ],
            ],
          ),
        ),
      ),
      actions: [
        TextButton(
          onPressed: _busy ? null : () => Navigator.of(context).pop(),
          child: const Text('Cancelar'),
        ),
        if (_preview == null)
          FilledButton(
            onPressed: _busy || _start == null ? null : _verifyPeer,
            child: const Text('Verificar codigo'),
          )
        else
          FilledButton(
            onPressed: _busy ? null : _confirm,
            child: const Text('Confirmar vinculo'),
          ),
      ],
    );
  }
}
