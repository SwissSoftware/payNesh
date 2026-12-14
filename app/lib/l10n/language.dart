import 'package:flutter/widgets.dart';

import 'app_localizations.dart';

export 'app_localizations.dart';

/// A language of the app and of the business (spec localization, "Supported
/// languages"). [code] is the value the backend sends.
enum AppLanguage {
  en('English'),
  de('Deutsch'),
  fr('Français'),
  it('Italiano'),
  es('Español');

  const AppLanguage(this.nativeName);

  /// The name in the language itself, as shown in the language picker.
  final String nativeName;

  String get code => name;

  Locale get locale => Locale(code);

  /// The language of [code], or null if it is missing or not supported.
  static AppLanguage? fromCode(Object? code) {
    for (final language in values) {
      if (language.code == code) return language;
    }
    return null;
  }
}

/// Short access to the app texts: `context.l10n.commonCancel`.
extension L10nContext on BuildContext {
  AppLocalizations get l10n => AppLocalizations.of(this);
}
