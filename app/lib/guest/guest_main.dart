import 'package:flutter/material.dart';
import 'package:url_launcher/url_launcher.dart';

import 'guest_api.dart';
import 'guest_app.dart';
import 'guest_cart_store.dart';

/// The guest ordering page, a separate web build served under `/order/`
/// (change self-ordering, design D9). It imports nothing of the staff app's
/// login, session, or token code.
///
/// `flutter build web -t lib/guest/guest_main.dart --base-href /order/`
void main() {
  WidgetsFlutterBinding.ensureInitialized();
  const apiBase = String.fromEnvironment('API_BASE_URL', defaultValue: '/api');
  final query = Uri.base.queryParameters;
  runApp(GuestApp(
    api: GuestApi(baseUrl: apiBase),
    token: query['t'],
    guestKey: query['o'],
    result: query['r'],
    monitor: query['monitor'] == '1',
    browserLocale: WidgetsBinding.instance.platformDispatcher.locale,
    store: SharedPreferencesCartStore(),
    redirect: (url) => launchUrl(Uri.parse(url), webOnlyWindowName: '_self'),
  ));
}
