import 'package:flutter/material.dart';

import '../l10n/language.dart';
import 'guest_api.dart';
import 'guest_cart_store.dart';
import 'guest_page.dart';

/// The guest page's app: chooses the language (browser language if supported,
/// else the business language, then the guest's choice; spec self-ordering,
/// "Guest language") and shows [GuestPage]. The language never reaches the
/// server's business language: it only goes along as `Accept-Language`.
class GuestApp extends StatefulWidget {
  const GuestApp({
    super.key,
    required this.api,
    required this.token,
    this.guestKey,
    this.result,
    this.monitor = false,
    required this.browserLocale,
    required this.store,
    required this.redirect,
  });

  final GuestApi api;

  /// The QR code token (`t`), null when the page was opened without one.
  final String? token;

  /// The order the guest returns to from the payment page (`o`).
  final String? guestKey;

  /// How the payment page sent the guest back (`r`): success, failed, cancel.
  final String? result;

  /// Ordering monitor in the shop (`monitor=1`); only changes the page's
  /// behavior (design D9).
  final bool monitor;

  final Locale browserLocale;
  final GuestCartStore store;

  /// Opens the payment page in this tab.
  final Future<void> Function(String url) redirect;

  @override
  State<GuestApp> createState() => _GuestAppState();
}

class _GuestAppState extends State<GuestApp> {
  late AppLanguage? _language = AppLanguage.fromCode(widget.browserLocale.languageCode);

  /// The guest picked a language themselves; the business language no longer applies.
  bool _chosen = false;

  void _entryLoaded(GuestEntry entry) {
    if (_language == null && !_chosen) {
      final language = AppLanguage.fromCode(entry.language) ?? AppLanguage.en;
      // Right away, so the menu request that follows already asks in it.
      widget.api.language = language.code;
      setState(() => _language = language);
    }
  }

  void _choose(AppLanguage language) => setState(() {
        _language = language;
        _chosen = true;
      });

  @override
  Widget build(BuildContext context) {
    final language = _language ?? AppLanguage.en;
    widget.api
      ..language = language.code
      ..connectionErrorMessage = lookupAppLocalizations(language.locale).guestConnectionError;
    return MaterialApp(
      debugShowCheckedModeBanner: false,
      locale: language.locale,
      localizationsDelegates: AppLocalizations.localizationsDelegates,
      supportedLocales: AppLocalizations.supportedLocales,
      onGenerateTitle: (context) => context.l10n.guestTitle,
      theme: ThemeData(colorSchemeSeed: const Color(0xFF2E7D32), useMaterial3: true),
      home: GuestPage(
        api: widget.api,
        token: widget.token,
        guestKey: widget.guestKey,
        result: widget.result,
        monitor: widget.monitor,
        store: widget.store,
        redirect: widget.redirect,
        language: language,
        languageKnown: _language != null,
        onLanguage: _choose,
        onEntry: _entryLoaded,
      ),
    );
  }
}
