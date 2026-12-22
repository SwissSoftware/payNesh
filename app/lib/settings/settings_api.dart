import '../admin/menu_admin_api.dart' show PickedImage;
import '../api/api_client.dart';
import '../export/file_saver.dart';
import 'settings_models.dart';
import 'trial_banner.dart';

class SettingsApi {
  SettingsApi(this.api);

  final ApiClient api;

  Future<AppSettings> load() async =>
      AppSettings.fromJson(await api.get('/settings') as Map<String, dynamic>);

  /// Plan and last day of a hosted business (admin).
  Future<LicenseStatus> license() async =>
      LicenseStatus.fromJson(await api.get('/admin/license') as Map<String, dynamic>);

  /// Saves the business details, the VAT setting, and the logo switches
  /// `logoOnReceipts` and `logoOnTickets` (admin).
  Future<AppSettings> save(Map<String, dynamic> details) async =>
      AppSettings.fromJson(await api.put('/admin/settings', details) as Map<String, dynamic>);

  /// Uploads or replaces the company logo (admin). A rejected file throws an
  /// [ApiError] with a `file` field error; the current logo stays.
  Future<AppSettings> uploadLogo(PickedImage image) async => AppSettings.fromJson(
    await api.upload('/admin/settings/logo', image.bytes, image.filename) as Map<String, dynamic>,
  );

  /// Removes the company logo for invoices and tickets created from now on.
  Future<AppSettings> removeLogo() async =>
      AppSettings.fromJson(await api.delete('/admin/settings/logo') as Map<String, dynamic>);

  /// The absolute URL of [path], e.g. the logo preview.
  String resolve(String path) => api.resolve(path);

  /// Switches features on and off (admin). The server rejects broken
  /// dependencies with 400; switching off keeps the data.
  Future<AppSettings> saveFeatures(Set<Feature> features) async => AppSettings.fromJson(
    await api.put('/admin/settings/features', {
      for (final f in Feature.values) f.key: features.contains(f),
    }) as Map<String, dynamic>,
  );

  /// Renames the three terms (admin).
  Future<AppSettings> saveTerms(Terms terms) async => AppSettings.fromJson(
    await api.put('/admin/settings/terms', terms.toJson()) as Map<String, dynamic>,
  );

  /// Sets features and terms from a template (admin).
  Future<AppSettings> applyTemplate(BusinessTemplate template) async => AppSettings.fromJson(
    await api.post('/admin/settings/template', {'template': template.name}) as Map<String, dynamic>,
  );

  /// Payment provider settings (admin, change self-ordering). The API secret
  /// is never returned, only whether one is saved.
  Future<PaymentProviderSettings> paymentProvider() async =>
      PaymentProviderSettings.fromJson(await api.get('/admin/payment-provider') as Map<String, dynamic>);

  /// Saves provider and instance; an empty [secret] keeps the saved one.
  Future<PaymentProviderSettings> savePaymentProvider({
    required String provider,
    required String instance,
    String? secret,
  }) async => PaymentProviderSettings.fromJson(
    await api.put('/admin/payment-provider', {
      'provider': provider,
      'instance': instance,
      'secret': secret,
    }) as Map<String, dynamic>,
  );

  /// Asks the provider whether it accepts the saved credentials; throws an
  /// [ApiError] if not.
  Future<void> testPaymentProvider() async => api.post('/admin/payment-provider/test', const {});

  /// Downloads the business QR code card for pickup at the counter and saves
  /// the PDF; returns the file name (only while tables are off).
  Future<String> downloadCounterQr() async {
    final file = await api.getBytes('/admin/self-ordering/qr-code.pdf');
    final name = file.filename ?? 'Self-ordering-QR-code.pdf';
    await FileSaver.instance.save(name, 'application/pdf', file.bytes);
    return name;
  }

  /// The address of the guest ordering page in monitor mode.
  Future<Uri> monitorUrl() async {
    final json = await api.get('/admin/self-ordering/monitor') as Map<String, dynamic>;
    return Uri.parse(json['url'] as String);
  }
}
