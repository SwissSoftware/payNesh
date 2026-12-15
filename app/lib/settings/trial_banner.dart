import 'package:flutter/foundation.dart';
import 'package:flutter/material.dart';
import 'package:url_launcher/url_launcher.dart';

import '../customers/customer_models.dart' show swissDate;
import '../l10n/language.dart';

/// Plan of a hosted business from `GET /admin/license` (change
/// add-registration-and-trial, design D5). On-site installations have none.
class LicenseStatus {
  const LicenseStatus({
    required this.trial,
    this.validUntil,
    this.remainingDays,
    this.licenseUrl,
  });

  factory LicenseStatus.fromJson(Map<String, dynamic> json) => LicenseStatus(
    trial: json['plan'] == 'trial',
    validUntil: json['validUntil'] as String?,
    remainingDays: json['remainingDays'] as int?,
    licenseUrl: json['licenseUrl'] as String?,
  );

  final bool trial;

  /// Last usable day as yyyy-MM-dd.
  final String? validUntil;
  final int? remainingDays;

  /// Personal page for requesting a licence.
  final String? licenseUrl;
}

/// Opens a web page in the browser.
Future<void> openInBrowser(Uri url) =>
    launchUrl(url, mode: LaunchMode.externalApplication, webOnlyWindowName: '_blank');

/// The remaining trial days above every section, for admins (spec
/// trial-licensing, "Trial hint in the app"). It takes its own space, so it
/// never covers a control.
class TrialBanner extends StatelessWidget {
  const TrialBanner({super.key, required this.status, this.openUrl = openInBrowser});

  final LicenseStatus status;
  final Future<void> Function(Uri url) openUrl;

  /// Not in the iOS app, where it could count as a purchase outside the store
  /// (spec "No licence offer in the iOS app").
  static bool get _mayOffer =>
      kIsWeb || defaultTargetPlatform == TargetPlatform.android;

  @override
  Widget build(BuildContext context) {
    final l10n = context.l10n;
    final colors = Theme.of(context).colorScheme;
    final url = status.licenseUrl;
    final text = l10n.trialDaysLeft(
      status.remainingDays ?? 0,
      swissDate(status.validUntil ?? ''),
    );
    return Material(
      key: const Key('trial-banner'),
      color: colors.secondaryContainer,
      child: Padding(
        padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 4),
        // Side by side, or below each other when the text is large.
        child: Wrap(
          alignment: WrapAlignment.spaceBetween,
          crossAxisAlignment: WrapCrossAlignment.center,
          spacing: 16,
          children: [
            Padding(
              padding: const EdgeInsets.symmetric(vertical: 4),
              child: Text(
                _mayOffer ? text : '$text. ${l10n.trialDetailsByEmail}',
                style: TextStyle(color: colors.onSecondaryContainer, fontSize: 14),
              ),
            ),
            if (_mayOffer && url != null)
              TextButton(
                key: const Key('trial-request-license'),
                onPressed: () => openUrl(
                  Uri.parse('$url&lang=${Localizations.localeOf(context).languageCode}'),
                ),
                child: Text(l10n.trialRequestLicense),
              ),
          ],
        ),
      ),
    );
  }
}
