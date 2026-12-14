import 'package:flutter/material.dart';
import 'package:http/http.dart' as http;

import '../admin/printers_api.dart' show usbIdentityLabel;
import '../l10n/language.dart';
import '../station/station_devices.dart' show KeepAwake;
import 'bridge_controller.dart';
import 'bridge_loop.dart';
import 'bridge_store.dart';
import 'escpos_status.dart';
import 'usb_printer_port.dart';

/// The USB printers and bridge tokens of this device; tests pass fakes.
class BridgeSetup {
  BridgeSetup({required this.store, required this.port, this.httpClient});

  factory BridgeSetup.platform() => BridgeSetup(store: BridgeStore.forPlatform(), port: UsbPrinterPort.forPlatform());

  final BridgeStore store;
  final UsbPrinterPort port;

  /// For the bridge requests; a new client when null.
  final http.Client? httpClient;
}

/// The Print bridge screen (change add-escpos-printers, design D10; spec
/// print-bridge "Print bridge screen"): shows the USB print loops and keeps
/// the display awake while open. Needs no staff login: bridge tokens are the
/// loops' credentials.
class BridgeScreen extends StatefulWidget {
  const BridgeScreen({
    super.key,
    required this.controller,
    required this.keepAwake,
  });

  static const route = '/bridge';

  final BridgeController controller;
  final KeepAwake keepAwake;

  @override
  State<BridgeScreen> createState() => _BridgeScreenState();
}

class _BridgeScreenState extends State<BridgeScreen> {
  late final AppLifecycleListener _lifecycle;

  /// The screen was hidden (another tab, minimized, app in the background):
  /// browsers slow down hidden tabs, so tickets may have printed late.
  bool _wasHidden = false;

  @override
  void initState() {
    super.initState();
    widget.keepAwake.enable();
    _lifecycle = AppLifecycleListener(onHide: () => setState(() => _wasHidden = true));
  }

  /// Forgets a printer that was deleted or paired with another device.
  Future<void> _forget(BridgeLoop loop) => widget.controller.forget(loop);

  @override
  void dispose() {
    _lifecycle.dispose();
    widget.keepAwake.disable();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return AnimatedBuilder(
      animation: widget.controller,
      builder: (context, _) {
        final loops = widget.controller.loops;
        final error = TextStyle(color: Theme.of(context).colorScheme.error);
        final l10n = context.l10n;
        return Scaffold(
          appBar: AppBar(title: Text(l10n.bridgeTitle)),
          body: loops.isEmpty
              ? Center(
                  child: Padding(
                    padding: const EdgeInsets.all(24),
                    child: Text(
                      l10n.bridgeEmpty,
                      key: const Key('bridge-empty'),
                      textAlign: TextAlign.center,
                    ),
                  ),
                )
              : ListView(
                  padding: const EdgeInsets.all(8),
                  children: [
                    ListTile(
                      leading: const Icon(Icons.info_outline),
                      title: Text(l10n.bridgeRunsTitle),
                      subtitle: Text(l10n.bridgeRunsHint),
                    ),
                    if (_wasHidden)
                      ListTile(
                        key: const Key('bridge-hidden-warning'),
                        leading: Icon(Icons.warning_amber, color: error.color),
                        title: Text(l10n.bridgeHiddenTitle, style: error),
                        subtitle: Text(l10n.bridgeHiddenHint),
                        trailing: IconButton(
                          tooltip: l10n.bridgeDismiss,
                          icon: const Icon(Icons.close),
                          onPressed: () => setState(() => _wasHidden = false),
                        ),
                      ),
                    for (final loop in loops) _printer(loop, error),
                  ],
                ),
        );
      },
    );
  }

  Widget _printer(BridgeLoop loop, TextStyle error) {
    final p = loop.printer;
    final s = loop.state;
    final id = p.printerId;
    final l10n = context.l10n;
    final state = printerStateLabel(l10n, s.status);
    final lastResult = s.lastResultText(l10n);
    return Card(
      key: Key('bridge-printer-$id'),
      child: ListTile(
        leading: const Icon(Icons.usb),
        title: Text(p.name),
        subtitle: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Text(usbIdentityLabel(p.usb)),
            if (s.removed) ...[
              Text(
                l10n.bridgeRemoved,
                key: Key('bridge-removed-$id'),
                style: error,
              ),
              Align(
                alignment: Alignment.centerLeft,
                child: TextButton(
                  key: Key('bridge-forget-$id'),
                  onPressed: () => _forget(loop),
                  child: Text(l10n.bridgeForget),
                ),
              ),
            ] else ...[
              Text(
                l10n.bridgeStatus(
                  s.statusDetail == null ? state : '$state: ${bridgeReasonLabel(l10n, s.statusDetail!)}',
                ),
                key: Key('bridge-status-$id'),
                style: s.status == PrinterStates.ready ? TextStyle(color: Colors.green.shade700) : null,
              ),
              Text(l10n.bridgeWaiting('${s.waiting}'), key: Key('bridge-waiting-$id')),
              if (lastResult != null) Text(lastResult, key: Key('bridge-last-$id')),
              if (s.serverError != null)
                Text(
                  l10n.bridgeServerUnreachable(s.serverError!.message(l10n)),
                  key: Key('bridge-server-$id'),
                  style: error,
                ),
            ],
          ],
        ),
      ),
    );
  }
}
