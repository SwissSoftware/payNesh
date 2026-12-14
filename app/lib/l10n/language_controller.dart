import 'dart:ui' show Locale, PlatformDispatcher;

import 'package:flutter/foundation.dart';
import 'package:shared_preferences/shared_preferences.dart';

import '../api/api_client.dart';

import 'language.dart';

/// The language the app shows (change add-multilanguage-support, design D8).
///
/// Resolution order (spec localization, "Language before login"): the
/// business language from the settings while logged in, then the language
/// from `GET /installation`, then the language last seen for this business on
/// this device, then the device language if supported, then English.
class LanguageController extends ChangeNotifier {
  LanguageController({this.deviceLocales});

  /// Stored language for a fixed-address build; a store build stores one per
  /// business code.
  static const storageKey = 'language';

  /// The device's preferred languages; null reads them from the platform.
  final List<Locale>? deviceLocales;

  String? _businessCode;
  AppLanguage? _fromSettings;
  AppLanguage? _fromInstallation;
  AppLanguage? _stored;

  AppLanguage get language =>
      _fromSettings ??
      _fromInstallation ??
      _stored ??
      _deviceLanguage() ??
      AppLanguage.en;

  Locale get locale => language.locale;

  AppLanguage? _deviceLanguage() {
    final locales = deviceLocales ?? PlatformDispatcher.instance.locales;
    for (final locale in locales) {
      final language = AppLanguage.fromCode(locale.languageCode);
      if (language != null) return language;
    }
    return null;
  }

  String get _key =>
      _businessCode == null ? storageKey : '${storageKey}_$_businessCode';

  /// Loads the language last seen on this device for [businessCode] (null in
  /// a fixed-address build). Forgets what the previous business said.
  Future<void> restore({String? businessCode}) async {
    final before = language;
    _businessCode = businessCode;
    _fromSettings = null;
    _fromInstallation = null;
    final prefs = await SharedPreferences.getInstance();
    _stored = AppLanguage.fromCode(prefs.getString(_key));
    if (language != before) notifyListeners();
  }

  /// The business language from the settings after they were loaded or
  /// saved; null keeps the previous source (an older backend sends none).
  void fromSettings(AppLanguage? language) {
    if (language == null) return;
    final before = this.language;
    _fromSettings = language;
    _remember(language, before);
  }

  /// The business language from `GET /installation`.
  void fromInstallation(AppLanguage? language) {
    if (language == null) return;
    final before = this.language;
    _fromInstallation = language;
    _remember(language, before);
  }

  /// After logout: the settings are no longer loaded.
  void loggedOut() {
    final before = language;
    _fromSettings = null;
    if (language != before) notifyListeners();
  }

  /// Asks `GET /installation` (no login needed) for the business language.
  /// Without connection the current language stays.
  Future<void> loadInstallation(ApiClient api) async {
    try {
      final json = await api.get('/installation');
      if (json is Map<String, dynamic>) {
        fromInstallation(AppLanguage.fromCode(json['language']));
      }
    } catch (_) {
      // Offline or an older backend: keep what we have.
    }
  }

  void _remember(AppLanguage value, AppLanguage before) {
    final changed = _stored != value;
    _stored = value;
    if (language != before) notifyListeners();
    if (changed) {
      final key = _key;
      SharedPreferences.getInstance().then((p) => p.setString(key, value.code));
    }
  }
}
