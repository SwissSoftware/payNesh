import 'package:flutter/material.dart';
import 'package:url_launcher/url_launcher.dart';

import '../api/api_client.dart';
import '../l10n/language.dart';
import 'settings_api.dart';

/// Self-ordering without tables (spec self-ordering, "Business QR code",
/// "Ordering monitor"; change self-ordering, task 6.3): download the business
/// QR code card and open the guest ordering page as a monitor in the shop.
/// Shown to admins while `self-ordering` is on and `tables` is off.
class CounterOrderingSection extends StatelessWidget {
  const CounterOrderingSection({super.key, required this.api, this.openUrl});

  final SettingsApi api;

  /// Opens the monitor in a new browser tab; replaced in tests.
  final Future<bool> Function(Uri url)? openUrl;

  Future<void> _download(BuildContext context) async {
    final messenger = ScaffoldMessenger.of(context);
    final l10n = context.l10n;
    try {
      final name = await api.downloadCounterQr();
      messenger.showSnackBar(SnackBar(content: Text(l10n.invoiceSaved(name))));
    } on ApiError catch (e) {
      messenger.showSnackBar(SnackBar(content: Text(e.message)));
    }
  }

  Future<void> _openMonitor(BuildContext context) async {
    final messenger = ScaffoldMessenger.of(context);
    try {
      final url = await api.monitorUrl();
      await (openUrl ?? (u) => launchUrl(u, webOnlyWindowName: '_blank'))(url);
    } on ApiError catch (e) {
      messenger.showSnackBar(SnackBar(content: Text(e.message)));
    }
  }

  @override
  Widget build(BuildContext context) {
    final l10n = context.l10n;
    final text = Theme.of(context).textTheme;
    return Column(
      key: const Key('counter-ordering'),
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Text(l10n.counterOrderingTitle, style: text.titleMedium),
        Text(l10n.counterOrderingHelp, style: text.bodySmall),
        const SizedBox(height: 8),
        Wrap(
          spacing: 8,
          runSpacing: 8,
          children: [
            OutlinedButton.icon(
              key: const Key('counter-qr-download'),
              onPressed: () => _download(context),
              icon: const Icon(Icons.qr_code),
              label: Text(l10n.counterOrderingQrDownload),
            ),
            OutlinedButton.icon(
              key: const Key('counter-monitor-open'),
              onPressed: () => _openMonitor(context),
              icon: const Icon(Icons.storefront),
              label: Text(l10n.counterOrderingMonitor),
            ),
          ],
        ),
      ],
    );
  }
}
