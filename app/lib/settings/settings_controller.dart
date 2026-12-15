import 'package:flutter/foundation.dart';

import '../api/api_client.dart';
import '../l10n/language_controller.dart';
import 'settings_api.dart';
import 'settings_models.dart';
import 'trial_banner.dart';

/// Holds the installation settings for the logged-in app. Loaded after login
/// and whenever the app comes back to the foreground, so a mode change by an
/// admin reaches every device (add-salon-mode design D11).
class SettingsController extends ChangeNotifier {
  SettingsController(this.api, {this.language, this.admin = false});

  final SettingsApi api;

  /// Follows the business language of the loaded or saved settings.
  final LanguageController? language;

  /// Whether the user may read the licence status.
  final bool admin;

  AppSettings? settings;

  /// Loaded together with the settings for admins; null until then.
  LicenseStatus? license;
  String? error;

  Future<void> load() async {
    try {
      settings = await api.load();
      error = null;
      language?.fromSettings(settings!.language);
    } on ApiError catch (e) {
      // Keep the last known settings; only show the error if there are none.
      error = e.message;
    }
    notifyListeners();
    if (admin) await _loadLicense();
  }

  Future<void> _loadLicense() async {
    try {
      license = await api.license();
    } on ApiError {
      return; // The hint is not worth an error; the last known status stays.
    }
    if (!_disposed) notifyListeners();
  }

  bool _disposed = false;

  @override
  void dispose() {
    _disposed = true;
    super.dispose();
  }

  /// After the settings screen saved new values.
  void update(AppSettings value) {
    settings = value;
    error = null;
    language?.fromSettings(value.language);
    notifyListeners();
  }
}
