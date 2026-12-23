import 'package:flutter/material.dart';

import '../admin/menu_admin_api.dart' show ImagePicker, pickImageFromDevice;
import '../api/api_client.dart';
import '../l10n/language.dart';
import 'counter_ordering_section.dart';
import 'payment_provider_section.dart';
import 'settings_api.dart';
import 'settings_controller.dart';
import 'settings_models.dart';

/// Admin: business template, features, and terms (spec business-features), and
/// business details, VAT, and bank details (spec venue-mode). Invoices use the
/// details valid when they are issued. The company logo and its two print
/// switches (change add-business-logo) belong to the business details. The
/// business language (change add-multilanguage-support) is saved with the
/// details.
class SettingsScreen extends StatefulWidget {
  const SettingsScreen({
    super.key,
    required this.api,
    required this.controller,
    required this.currentUserName,
    this.pickImage = pickImageFromDevice,
    this.isAdmin = true,
    this.openUrl,
  });

  final SettingsApi api;
  final SettingsController controller;

  /// Shown as "Logged in as …" at the top, since phones hide the name in the
  /// top bar (change show-business-logo-in-app-bar, design D6).
  final String currentUserName;
  final ImagePicker pickImage;

  /// Only admins change the business language; others see it read-only.
  final bool isAdmin;

  /// Opens the ordering monitor in a new tab; replaced in tests.
  final Future<bool> Function(Uri url)? openUrl;

  @override
  State<SettingsScreen> createState() => _SettingsScreenState();
}

class _SettingsScreenState extends State<SettingsScreen> {
  static const _fields = [
    'businessName',
    'street',
    'postalCode',
    'city',
    'phone',
    'email',
    'website',
    'iban',
    'accountHolder',
    'vatUid',
  ];

  static String _fieldLabel(AppLocalizations l10n, String name) =>
      switch (name) {
        'businessName' => l10n.settingsFieldBusinessName,
        'street' => l10n.settingsFieldStreet,
        'postalCode' => l10n.settingsFieldPostalCode,
        'city' => l10n.settingsFieldCity,
        'phone' => l10n.settingsFieldPhone,
        'email' => l10n.settingsFieldEmail,
        'website' => l10n.settingsFieldWebsite,
        'iban' => l10n.settingsFieldIban,
        'accountHolder' => l10n.settingsFieldAccountHolder,
        _ => l10n.settingsFieldVatUid,
      };

  late final Map<String, TextEditingController> _text = {
    for (final name in _fields) name: TextEditingController(),
  };
  late final _waiterTerm = TextEditingController(text: _settings.terms.waiter);
  late final _itemsTerm = TextEditingController(text: _settings.terms.items);
  late final _sendTerm = TextEditingController(text: _settings.terms.send);
  bool _vat = false;
  bool _logoOnReceipts = false;
  bool _logoOnTickets = false;
  String _currency = 'CHF';
  AppLanguage? _language;
  String? _logoError;
  bool _logoBusy = false;
  Map<String, String> _errors = const {};
  Map<String, String> _termErrors = const {};
  String? _featureError;
  bool _saving = false;
  bool _busy = false;

  AppSettings get _settings => widget.controller.settings!;

  @override
  void initState() {
    super.initState();
    _fill(_settings);
  }

  @override
  void dispose() {
    for (final c in [..._text.values, _waiterTerm, _itemsTerm, _sendTerm]) {
      c.dispose();
    }
    super.dispose();
  }

  void _fill(AppSettings s) {
    final values = {
      'businessName': s.businessName,
      'street': s.street,
      'postalCode': s.postalCode,
      'city': s.city,
      'phone': s.phone,
      'email': s.email,
      'website': s.website,
      'iban': s.iban,
      'accountHolder': s.accountHolder,
      'vatUid': s.vatUid,
    };
    for (final e in values.entries) {
      _text[e.key]!.text = e.value ?? '';
    }
    _vat = s.vatEnabled;
    _logoOnReceipts = s.logoOnReceipts;
    _logoOnTickets = s.logoOnTickets;
    _currency = s.currency;
    _language = s.language;
  }

  Future<void> _save() async {
    setState(() {
      _saving = true;
      _errors = const {};
    });
    try {
      final saved = await widget.api.save({
        for (final e in _text.entries) e.key: e.value.text.trim(),
        'vatEnabled': _vat,
        'logoOnReceipts': _logoOnReceipts,
        'logoOnTickets': _logoOnTickets,
        'currency': _currency,
        // Without a language the server keeps the current one.
        if (widget.isAdmin && _language != null) 'language': _language!.code,
      });
      widget.controller.update(saved);
      if (!mounted) return;
      setState(() => _fill(saved));
      // In the saved language: the screen switches to it on the next frame.
      final l10n = saved.language == null
          ? context.l10n
          : lookupAppLocalizations(saved.language!.locale);
      ScaffoldMessenger.of(context)
          .showSnackBar(SnackBar(content: Text(l10n.settingsSaved)));
    } on ApiError catch (e) {
      if (!mounted) return;
      setState(
        () => _errors = e.fieldErrors.isEmpty
            ? {'businessName': e.message}
            : e.fieldErrors,
      );
    } finally {
      if (mounted) setState(() => _saving = false);
    }
  }

  /// Uploads, replaces, or removes the logo right away; unsaved details stay
  /// in the form.
  Future<void> _changeLogo(Future<AppSettings> Function() change) async {
    setState(() {
      _logoBusy = true;
      _logoError = null;
    });
    try {
      final saved = await change();
      widget.controller.update(saved);
    } on ApiError catch (e) {
      if (mounted) {
        setState(() => _logoError = e.fieldErrors['file'] ?? e.message);
      }
    } finally {
      if (mounted) setState(() => _logoBusy = false);
    }
  }

  Future<void> _uploadLogo() async {
    final picked = await widget.pickImage();
    if (picked != null) await _changeLogo(() => widget.api.uploadLogo(picked));
  }

  Widget _logo(BuildContext context, bool invoices) {
    final l10n = context.l10n;
    final colors = Theme.of(context).colorScheme;
    final text = Theme.of(context).textTheme;
    final url = _settings.logoUrl;
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        const SizedBox(height: 8),
        Text(
          l10n.settingsLogoTitle,
          key: const Key('settings-logo'),
          style: text.titleSmall,
        ),
        Text(l10n.settingsLogoHelp, style: text.bodySmall),
        const SizedBox(height: 8),
        // Wraps the buttons below the preview on narrow phones.
        Wrap(
          spacing: 12,
          runSpacing: 8,
          crossAxisAlignment: WrapCrossAlignment.center,
          children: [
            Container(
              width: 160,
              height: 64,
              decoration: BoxDecoration(
                color: colors.surfaceContainerHighest,
                borderRadius: BorderRadius.circular(8),
              ),
              padding: const EdgeInsets.all(4),
              child: url == null
                  ? Icon(
                      Icons.image_outlined,
                      key: const Key('logo-placeholder'),
                      color: colors.onSurfaceVariant,
                    )
                  : Image.network(
                      widget.api.resolve(url),
                      key: const Key('logo-preview'),
                      fit: BoxFit.contain,
                      errorBuilder: (_, _, _) => const Icon(Icons.broken_image),
                    ),
            ),
            OutlinedButton.icon(
              key: const Key('logo-upload'),
              onPressed: _logoBusy ? null : _uploadLogo,
              icon: const Icon(Icons.upload),
              label: Text(
                url == null
                    ? l10n.settingsLogoUpload
                    : l10n.settingsLogoReplace,
              ),
            ),
            if (url != null)
              TextButton(
                key: const Key('logo-remove'),
                onPressed: _logoBusy
                    ? null
                    : () => _changeLogo(widget.api.removeLogo),
                child: Text(l10n.settingsLogoRemove),
              ),
          ],
        ),
        if (_logoError != null)
          Padding(
            padding: const EdgeInsets.only(top: 8),
            child: Text(
              _logoError!,
              key: const Key('logo-error'),
              style: TextStyle(color: colors.error),
            ),
          ),
        SwitchListTile(
          key: const Key('settings-logoOnTickets'),
          contentPadding: EdgeInsets.zero,
          title: Text(l10n.settingsLogoOnTickets),
          subtitle: Text(l10n.settingsLogoOnTicketsHelp),
          value: _logoOnTickets,
          onChanged: (v) => setState(() => _logoOnTickets = v),
        ),
        if (invoices)
          SwitchListTile(
            key: const Key('settings-logoOnReceipts'),
            contentPadding: EdgeInsets.zero,
            title: Text(l10n.settingsLogoOnReceipts),
            subtitle: Text(l10n.settingsLogoOnReceiptsHelp),
            value: _logoOnReceipts,
            onChanged: (v) => setState(() => _logoOnReceipts = v),
          ),
      ],
    );
  }

  Future<bool> _confirm(String title, String message, String action) async =>
      await showDialog<bool>(
        context: context,
        builder: (context) => AlertDialog(
          title: Text(title),
          content: Text(message),
          actions: [
            TextButton(
              onPressed: () => Navigator.pop(context, false),
              child: Text(context.l10n.commonCancel),
            ),
            FilledButton(
              key: const Key('settings-confirm'),
              onPressed: () => Navigator.pop(context, true),
              child: Text(action),
            ),
          ],
        ),
      ) ==
      true;

  /// Runs a settings change and shows the new state on every screen.
  Future<void> _apply(Future<AppSettings> Function() change) async {
    setState(() {
      _busy = true;
      _featureError = null;
    });
    try {
      final saved = await change();
      widget.controller.update(saved);
      if (!mounted) return;
      setState(() {
        _waiterTerm.text = saved.terms.waiter;
        _itemsTerm.text = saved.terms.items;
        _sendTerm.text = saved.terms.send;
      });
    } on ApiError catch (e) {
      if (mounted) setState(() => _featureError = e.message);
    } finally {
      if (mounted) setState(() => _busy = false);
    }
  }

  Future<void> _applyTemplate(BusinessTemplate template) async {
    final l10n = context.l10n;
    final ok = await _confirm(
      l10n.templateApplyTitle(template.label(l10n)),
      l10n.templateApplyMessage,
      l10n.templateApplyAction,
    );
    if (ok) await _apply(() => widget.api.applyTemplate(template));
  }

  Future<void> _selectCurrency() async {
    final selected = await showDialog<CurrencyOption>(
      context: context,
      builder: (_) => _CurrencyPickerDialog(
        options: _settings.currencyOptions,
        selected: _currency,
      ),
    );
    if (selected != null) setState(() => _currency = selected.code);
  }

  /// Switching off asks first and explains that the data is kept (spec
  /// business-features, "Switching features with existing data").
  Future<void> _toggle(Feature feature, bool on) async {
    if (!on) {
      final l10n = context.l10n;
      final ok = await _confirm(
        l10n.featureSwitchOffTitle(_inSentence(l10n, feature)),
        l10n.featureSwitchOffMessage,
        l10n.featureSwitchOffAction,
      );
      if (!ok) return;
    }
    final features = {..._settings.features};
    on ? features.add(feature) : features.remove(feature);
    await _apply(() => widget.api.saveFeatures(features));
  }

  Future<void> _saveTerms() async {
    setState(() => _termErrors = const {});
    try {
      final saved = await widget.api.saveTerms(
        Terms(
          waiter: _waiterTerm.text.trim(),
          items: _itemsTerm.text.trim(),
          send: _sendTerm.text.trim(),
        ),
      );
      widget.controller.update(saved);
      if (!mounted) return;
      ScaffoldMessenger.of(
        context,
      ).showSnackBar(SnackBar(content: Text(context.l10n.settingsTermsSaved)));
    } on ApiError catch (e) {
      if (mounted) setState(() => _termErrors = e.fieldErrors);
    }
  }

  /// A feature name inside a sentence: lower case, except for German nouns.
  static String _inSentence(AppLocalizations l10n, Feature feature) {
    final label = feature.label(l10n);
    return l10n.localeName == AppLanguage.de.code ? label : label.toLowerCase();
  }

  /// Why a switch cannot be used right now, or null.
  String? _blocked(AppLocalizations l10n, Feature feature) {
    if (feature == Feature.selfOrdering &&
        !_settings.selfOrderingAvailable &&
        !_settings.has(feature)) {
      return l10n.featureSelfOrderingUnavailable;
    }
    final needed = feature.requires;
    if (!_settings.has(feature) && needed != null && !_settings.has(needed)) {
      return l10n.featureNeeds(_inSentence(l10n, needed));
    }
    final dependent = Feature.values.where(
      (f) => f.requires == feature && _settings.has(f),
    );
    if (_settings.has(feature) && dependent.isNotEmpty) {
      return l10n.featureSwitchOffFirst(_inSentence(l10n, dependent.first));
    }
    return null;
  }

  static String _featureHelp(AppLocalizations l10n, Feature feature) =>
      switch (feature) {
        Feature.tables => l10n.featureHelpTables,
        Feature.stations => l10n.featureHelpStations,
        Feature.customers => l10n.featureHelpCustomers,
        Feature.invoices => l10n.featureHelpInvoices,
        Feature.salesReport => l10n.featureHelpSalesReport,
        Feature.inventory => l10n.featureHelpInventory,
        Feature.selfOrdering => l10n.featureHelpSelfOrdering,
      };

  /// The business language: a picker for admins, saved with the details;
  /// read-only text for everyone else. Language names are in their own
  /// language.
  Widget _languageSection(BuildContext context) {
    final l10n = context.l10n;
    final text = Theme.of(context).textTheme;
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Text(l10n.languageTitle, style: text.titleMedium),
        Text(
          widget.isAdmin ? l10n.languageHelp : l10n.languageReadOnlyHelp,
          style: text.bodySmall,
        ),
        const SizedBox(height: 8),
        if (widget.isAdmin)
          DropdownButton<AppLanguage>(
            key: const Key('language-picker'),
            value: _language,
            isExpanded: true,
            onChanged: (language) => setState(() => _language = language),
            items: [
              for (final language in AppLanguage.values)
                DropdownMenuItem(
                  key: Key('language-${language.code}'),
                  value: language,
                  child: Text(language.nativeName),
                ),
            ],
          )
        else
          Text(
            _settings.language?.nativeName ?? '',
            key: const Key('language-current'),
            style: text.bodyLarge,
          ),
      ],
    );
  }

  @override
  Widget build(BuildContext context) {
    final l10n = context.l10n;
    final text = Theme.of(context).textTheme;
    final invoices = _settings.has(Feature.invoices);
    return ListView(
      padding: const EdgeInsets.all(16),
      children: [
        ListTile(
          key: const Key('settings-current-user'),
          contentPadding: EdgeInsets.zero,
          leading: const Icon(Icons.person),
          title: Text(l10n.settingsLoggedInAs(widget.currentUserName)),
        ),
        Text(l10n.settingsTemplateTitle, style: text.titleMedium),
        Text(
          l10n.settingsTemplateCurrent(_settings.template.label(l10n)),
          key: const Key('settings-template-current'),
          style: text.bodySmall,
        ),
        const SizedBox(height: 8),
        Wrap(
          spacing: 8,
          runSpacing: 8,
          children: [
            for (final template in BusinessTemplate.values)
              if (template != BusinessTemplate.custom)
                // A chip marks the active template; every tap, including on the
                // selected chip, confirms and applies the template again (design D3).
                ChoiceChip(
                  key: Key('template-${template.name}'),
                  label: Text(template.label(l10n)),
                  selected: _settings.template == template,
                  onSelected: _busy ? null : (_) => _applyTemplate(template),
                ),
          ],
        ),
        const SizedBox(height: 24),
        Text(l10n.settingsFeaturesTitle, style: text.titleMedium),
        for (final feature in Feature.values)
          SwitchListTile(
            key: Key('feature-${feature.key}'),
            contentPadding: EdgeInsets.zero,
            title: Text(feature.label(l10n)),
            subtitle: Text(
              _blocked(l10n, feature) ?? _featureHelp(l10n, feature),
            ),
            value: _settings.has(feature),
            onChanged: _busy || _blocked(l10n, feature) != null
                ? null
                : (on) => _toggle(feature, on),
          ),
        if (_featureError != null)
          Padding(
            padding: const EdgeInsets.only(top: 8),
            child: Text(
              _featureError!,
              key: const Key('feature-error'),
              style: TextStyle(color: Theme.of(context).colorScheme.error),
            ),
          ),
        if (widget.isAdmin && _settings.selfOrderingAvailable) ...[
          const SizedBox(height: 24),
          PaymentProviderSection(api: widget.api),
        ],
        if (widget.isAdmin &&
            _settings.has(Feature.selfOrdering) &&
            !_settings.has(Feature.tables)) ...[
          const SizedBox(height: 24),
          CounterOrderingSection(api: widget.api, openUrl: widget.openUrl),
        ],
        const SizedBox(height: 24),
        Text(l10n.settingsTermsTitle, style: text.titleMedium),
        Text(l10n.settingsTermsHelp, style: text.bodySmall),
        const SizedBox(height: 8),
        for (final (key, label, controller) in [
          ('waiter', l10n.settingsTermWaiter, _waiterTerm),
          ('items', l10n.settingsTermItems, _itemsTerm),
          ('send', l10n.settingsTermSend, _sendTerm),
        ])
          Padding(
            padding: const EdgeInsets.only(bottom: 12),
            child: TextField(
              key: Key('term-$key'),
              controller: controller,
              maxLength: 30,
              decoration: InputDecoration(
                labelText: label,
                errorText: _termErrors[key],
                border: const OutlineInputBorder(),
              ),
            ),
          ),
        Align(
          alignment: Alignment.centerRight,
          child: OutlinedButton(
            key: const Key('terms-save'),
            onPressed: _saveTerms,
            child: Text(l10n.settingsTermsSave),
          ),
        ),
        const SizedBox(height: 24),
        Text(l10n.settingsCurrencyTitle, style: text.titleMedium),
        Text(
          _settings.currencyChangeAllowed
              ? l10n.settingsCurrencyHelp
              : l10n.settingsCurrencyLocked,
          key: const Key('settings-currency-help'),
          style: text.bodySmall,
        ),
        const SizedBox(height: 8),
        OutlinedButton.icon(
          key: const Key('settings-currency'),
          onPressed: !_settings.currencyChangeAllowed || _busy
              ? null
              : _selectCurrency,
          icon: const Icon(Icons.currency_exchange),
          label: Text(
            '${_settings.currencyOptions.where((option) => option.code == _currency).firstOrNull?.name ?? _currency} ($_currency)',
          ),
        ),
        const SizedBox(height: 24),
        Text(l10n.settingsDetailsTitle, style: text.titleMedium),
        Text(
          invoices
              ? l10n.settingsDetailsHelp
              : l10n.settingsDetailsHelpNoInvoices,
          style: text.bodySmall,
        ),
        const SizedBox(height: 8),
        for (final name in _fields)
          if (name != 'vatUid')
            Padding(
              padding: const EdgeInsets.only(bottom: 12),
              child: TextField(
                key: Key('settings-$name'),
                controller: _text[name],
                decoration: InputDecoration(
                  labelText: _fieldLabel(l10n, name),
                  errorText: _errors[name],
                  border: const OutlineInputBorder(),
                ),
              ),
            ),
        _logo(context, invoices),
        SwitchListTile(
          key: const Key('settings-vat'),
          contentPadding: EdgeInsets.zero,
          title: Text(l10n.settingsVat),
          subtitle: Text(l10n.settingsVatHelp),
          value: _vat,
          onChanged: (v) => setState(() => _vat = v),
        ),
        if (_vat)
          TextField(
            key: const Key('settings-vatUid'),
            controller: _text['vatUid'],
            decoration: InputDecoration(
              labelText: l10n.settingsFieldVatUid,
              hintText: 'CHE-123.456.789 MWST',
              errorText: _errors['vatUid'],
              border: const OutlineInputBorder(),
            ),
          ),
        const SizedBox(height: 24),
        _languageSection(context),
        const SizedBox(height: 16),
        Align(
          alignment: Alignment.centerRight,
          child: FilledButton(
            key: const Key('settings-save'),
            onPressed: _saving ? null : _save,
            child: Text(l10n.commonSave),
          ),
        ),
      ],
    );
  }
}

class _CurrencyPickerDialog extends StatefulWidget {
  const _CurrencyPickerDialog({required this.options, required this.selected});

  final List<CurrencyOption> options;
  final String selected;

  @override
  State<_CurrencyPickerDialog> createState() => _CurrencyPickerDialogState();
}

class _CurrencyPickerDialogState extends State<_CurrencyPickerDialog> {
  String _query = '';

  @override
  Widget build(BuildContext context) {
    final query = _query.trim().toLowerCase();
    final options = widget.options
        .where(
          (option) =>
              query.isEmpty ||
              option.code.toLowerCase().contains(query) ||
              option.name.toLowerCase().contains(query),
        )
        .toList();
    return AlertDialog(
      title: Text(context.l10n.settingsCurrencyChoose),
      content: SizedBox(
        width: 420,
        height: 480,
        child: Column(
          children: [
            TextField(
              key: const Key('currency-search'),
              autofocus: true,
              decoration: InputDecoration(
                labelText: context.l10n.settingsCurrencySearch,
                prefixIcon: const Icon(Icons.search),
                border: const OutlineInputBorder(),
              ),
              onChanged: (value) => setState(() => _query = value),
            ),
            const SizedBox(height: 8),
            Expanded(
              child: options.isEmpty
                  ? Center(child: Text(context.l10n.settingsCurrencyNone))
                  : ListView.builder(
                      itemCount: options.length,
                      itemBuilder: (context, index) {
                        final option = options[index];
                        return ListTile(
                          key: Key('currency-option-${option.code}'),
                          title: Text(option.name),
                          subtitle: Text(option.code),
                          trailing: option.code == widget.selected
                              ? const Icon(Icons.check)
                              : null,
                          onTap: () => Navigator.of(context).pop(option),
                        );
                      },
                    ),
            ),
          ],
        ),
      ),
    );
  }
}
