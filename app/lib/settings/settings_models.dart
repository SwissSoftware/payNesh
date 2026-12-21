import '../l10n/language.dart';

/// A function of the installation that admins switch on or off (spec
/// business-features, "Feature set"). [key] is the name in the API.
enum Feature {
  tables('tables'),
  stations('stations'),
  customers('customers'),
  invoices('invoices'),
  salesReport('sales-report'),
  inventory('inventory'),
  selfOrdering('self-ordering');

  const Feature(this.key);

  final String key;

  /// The name shown in the app, in the app language.
  String label(AppLocalizations l10n) => switch (this) {
    Feature.tables => l10n.featureTables,
    Feature.stations => l10n.featureStations,
    Feature.customers => l10n.featureCustomers,
    Feature.invoices => l10n.featureInvoices,
    Feature.salesReport => l10n.featureSalesReport,
    Feature.inventory => l10n.featureInventory,
    Feature.selfOrdering => l10n.featureSelfOrdering,
  };

  /// The feature this one cannot work without (spec business-features,
  /// "Feature dependencies").
  Feature? get requires => switch (this) {
    Feature.salesReport => Feature.invoices,
    _ => null,
  };
}

/// Starting combinations of features and terms (spec business-features,
/// "Business templates"). [custom] is shown after manual changes.
enum BusinessTemplate {
  event,
  restaurant,
  salon,
  counter,
  custom;

  /// The name shown in the app, in the app language.
  String label(AppLocalizations l10n) => switch (this) {
    BusinessTemplate.event => l10n.templateEvent,
    BusinessTemplate.restaurant => l10n.templateRestaurant,
    BusinessTemplate.salon => l10n.templateSalon,
    BusinessTemplate.counter => l10n.templateCounter,
    BusinessTemplate.custom => l10n.templateCustom,
  };
}

class CurrencyOption {
  const CurrencyOption({required this.code, required this.name});

  factory CurrencyOption.fromJson(Map<String, dynamic> json) => CurrencyOption(
    code: json['code'] as String,
    name: json['name'] as String,
  );

  final String code;
  final String name;
}

/// Features, template, terms, and business details (GET /settings).
class AppSettings {
  AppSettings({
    required this.features,
    this.template = BusinessTemplate.custom,
    this.terms = Terms.standard,
    this.businessName,
    this.street,
    this.postalCode,
    this.city,
    this.phone,
    this.email,
    this.website,
    this.iban,
    this.accountHolder,
    this.vatEnabled = false,
    this.vatUid,
    this.logoUrl,
    this.logoOnReceipts = false,
    this.logoOnTickets = false,
    this.currency = 'CHF',
    this.currencyChangeAllowed = true,
    this.currencyOptions = const [
      CurrencyOption(code: 'CHF', name: 'Swiss franc'),
    ],
    this.language,
    this.selfOrderingAvailable = false,
  });

  factory AppSettings.fromJson(Map<String, dynamic> json) {
    final features = json['features'] as Map<String, dynamic>? ?? const {};
    return AppSettings(
      features: {
        for (final f in Feature.values)
          if (features[f.key] == true) f,
      },
      template: BusinessTemplate.values.byName(
        json['template'] as String? ?? 'custom',
      ),
      terms: Terms.fromJson(json['terms'] as Map<String, dynamic>?),
      businessName: json['businessName'] as String?,
      street: json['street'] as String?,
      postalCode: json['postalCode'] as String?,
      city: json['city'] as String?,
      phone: json['phone'] as String?,
      email: json['email'] as String?,
      website: json['website'] as String?,
      iban: json['iban'] as String?,
      accountHolder: json['accountHolder'] as String?,
      vatEnabled: json['vatEnabled'] as bool? ?? false,
      vatUid: json['vatUid'] as String?,
      logoUrl: json['logoUrl'] as String?,
      logoOnReceipts: json['logoOnReceipts'] as bool? ?? false,
      logoOnTickets: json['logoOnTickets'] as bool? ?? false,
      currency: json['currency'] as String? ?? 'CHF',
      currencyChangeAllowed: json['currencyChangeAllowed'] as bool? ?? true,
      currencyOptions:
          (json['currencyOptions'] as List<dynamic>?)
              ?.map(
                (option) =>
                    CurrencyOption.fromJson(option as Map<String, dynamic>),
              )
              .toList() ??
          const [CurrencyOption(code: 'CHF', name: 'Swiss franc')],
      language: AppLanguage.fromCode(json['language']),
      selfOrderingAvailable: json['selfOrderingAvailable'] as bool? ?? false,
    );
  }

  final Set<Feature> features;
  final BusinessTemplate template;
  final Terms terms;
  final String? businessName;
  final String? street;
  final String? postalCode;
  final String? city;
  final String? phone;
  final String? email;
  final String? website;
  final String? iban;
  final String? accountHolder;
  final bool vatEnabled;
  final String? vatUid;

  /// `/logos/<ref>` or null (change add-business-logo).
  final String? logoUrl;

  /// Invoice receipts start with the logo. Off by default.
  final bool logoOnReceipts;

  /// Kitchen, bar, and STORNO tickets print the logo below their number.
  /// Off by default.
  final bool logoOnTickets;

  final String currency;

  final bool currencyChangeAllowed;

  final List<CurrencyOption> currencyOptions;

  /// The business language (change add-multilanguage-support); null from a
  /// backend without languages.
  final AppLanguage? language;

  /// Whether self-ordering can be switched on: only on hosted installations
  /// (spec business-features, "Self-ordering only on hosted installations").
  final bool selfOrderingAvailable;

  bool has(Feature feature) => features.contains(feature);
}

/// The configurable words (spec business-features, "Configurable terms"). The
/// stored roles and states never change with them.
class Terms {
  const Terms({required this.waiter, required this.items, required this.send});

  factory Terms.fromJson(Map<String, dynamic>? json) => json == null
      ? standard
      : Terms(
          waiter: json['waiter'] as String? ?? standard.waiter,
          items: json['items'] as String? ?? standard.items,
          send: json['send'] as String? ?? standard.send,
        );

  static const standard = Terms(waiter: 'Waiter', items: 'Menu', send: 'Send');

  /// The `waiter` role.
  final String waiter;

  /// Menu items, e.g. "Items" or "Services".
  final String items;

  /// Sending an order, e.g. "Send" or "Confirm".
  final String send;

  /// One menu item: an English plural loses its "s" ("Services" -> "Service");
  /// other words, such as "Menu", read "Item".
  String get item =>
      items.length > 1 && items.endsWith('s') && !items.endsWith('ss')
      ? items.substring(0, items.length - 1)
      : 'Item';

  Map<String, dynamic> toJson() => {
    'waiter': waiter,
    'items': items,
    'send': send,
  };
}

/// GET /admin/payment-provider (change self-ordering).
class PaymentProviderSettings {
  const PaymentProviderSettings({
    this.provider,
    this.instance,
    this.secretSaved = false,
    this.providers = const ['payrexx'],
  });

  factory PaymentProviderSettings.fromJson(Map<String, dynamic> json) => PaymentProviderSettings(
    provider: json['provider'] as String?,
    instance: json['instance'] as String?,
    secretSaved: json['secretSaved'] as bool? ?? false,
    providers: [for (final p in json['providers'] as List? ?? const ['payrexx']) p as String],
  );

  final String? provider;
  final String? instance;
  final bool secretSaved;

  /// The providers that can be chosen; only Payrexx so far.
  final List<String> providers;
}
