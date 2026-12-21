import 'package:flutter/material.dart';

import '../api/api_client.dart';
import '../l10n/language.dart';
import 'settings_api.dart';
import 'settings_models.dart';

/// Payment provider credentials for self-ordering (spec online-payment,
/// "Payment provider settings"; change self-ordering, task 3.3). The secret
/// field is never prefilled: the server only says whether a secret is saved,
/// and an empty field keeps it. Below 720 px the fields stack.
class PaymentProviderSection extends StatefulWidget {
  const PaymentProviderSection({super.key, required this.api});

  final SettingsApi api;

  @override
  State<PaymentProviderSection> createState() => _PaymentProviderSectionState();
}

class _PaymentProviderSectionState extends State<PaymentProviderSection> {
  final _instance = TextEditingController();
  final _secret = TextEditingController();
  PaymentProviderSettings? _settings;
  String _provider = 'payrexx';
  Map<String, String> _errors = const {};
  String? _error;
  String? _testResult;
  bool _testOk = false;
  bool _busy = false;

  @override
  void initState() {
    super.initState();
    _load();
  }

  @override
  void dispose() {
    _instance.dispose();
    _secret.dispose();
    super.dispose();
  }

  Future<void> _load() async {
    try {
      final s = await widget.api.paymentProvider();
      if (!mounted) return;
      setState(() {
        _settings = s;
        _provider = s.provider ?? s.providers.first;
        _instance.text = s.instance ?? '';
      });
    } on ApiError catch (e) {
      if (mounted) setState(() => _error = e.message);
    }
  }

  Future<void> _save() async {
    setState(() {
      _busy = true;
      _errors = const {};
      _error = null;
      _testResult = null;
    });
    try {
      final saved = await widget.api.savePaymentProvider(
        provider: _provider,
        instance: _instance.text.trim(),
        secret: _secret.text.trim().isEmpty ? null : _secret.text.trim(),
      );
      if (!mounted) return;
      setState(() {
        _settings = saved;
        _secret.clear();
      });
      ScaffoldMessenger.of(context).showSnackBar(SnackBar(content: Text(context.l10n.paymentProviderSaved)));
    } on ApiError catch (e) {
      if (mounted) {
        setState(() {
          _errors = e.fieldErrors;
          _error = e.fieldErrors.isEmpty ? e.message : null;
        });
      }
    } finally {
      if (mounted) setState(() => _busy = false);
    }
  }

  Future<void> _test() async {
    setState(() {
      _busy = true;
      _testResult = null;
    });
    try {
      await widget.api.testPaymentProvider();
      if (!mounted) return;
      setState(() {
        _testOk = true;
        _testResult = context.l10n.paymentProviderTestOk;
      });
    } on ApiError catch (e) {
      if (mounted) {
        setState(() {
          _testOk = false;
          _testResult = e.message;
        });
      }
    } finally {
      if (mounted) setState(() => _busy = false);
    }
  }

  @override
  Widget build(BuildContext context) {
    final l10n = context.l10n;
    final text = Theme.of(context).textTheme;
    final scheme = Theme.of(context).colorScheme;
    final s = _settings;
    final instance = TextField(
      key: const Key('payment-instance'),
      controller: _instance,
      decoration: InputDecoration(
        labelText: l10n.paymentProviderInstance,
        hintText: 'baeren',
        errorText: _errors['instance'],
        border: const OutlineInputBorder(),
      ),
    );
    final secret = TextField(
      key: const Key('payment-secret'),
      controller: _secret,
      obscureText: true,
      autocorrect: false,
      enableSuggestions: false,
      decoration: InputDecoration(
        labelText: l10n.paymentProviderSecret,
        helperText: s?.secretSaved == true ? l10n.paymentProviderSecretSaved : null,
        helperMaxLines: 2,
        errorText: _errors['secret'],
        border: const OutlineInputBorder(),
      ),
    );
    return Column(
      key: const Key('payment-provider'),
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Text(l10n.paymentProviderTitle, style: text.titleMedium),
        Text(l10n.paymentProviderHelp, style: text.bodySmall),
        const SizedBox(height: 8),
        if (s == null && _error == null)
          const Padding(padding: EdgeInsets.all(8), child: LinearProgressIndicator())
        else ...[
          DropdownButtonFormField<String>(
            key: const Key('payment-provider-name'),
            initialValue: _provider,
            decoration: InputDecoration(
              labelText: l10n.paymentProviderName,
              errorText: _errors['provider'],
              border: const OutlineInputBorder(),
            ),
            items: [
              for (final p in s?.providers ?? const ['payrexx'])
                DropdownMenuItem(value: p, child: Text(p == 'payrexx' ? 'Payrexx' : p)),
            ],
            onChanged: (p) => setState(() => _provider = p ?? _provider),
          ),
          const SizedBox(height: 12),
          LayoutBuilder(
            builder: (context, constraints) => constraints.maxWidth < 720
                ? Column(children: [instance, const SizedBox(height: 12), secret])
                : Row(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Expanded(child: instance),
                      const SizedBox(width: 12),
                      Expanded(child: secret),
                    ],
                  ),
          ),
          const SizedBox(height: 8),
          Wrap(
            spacing: 8,
            runSpacing: 8,
            alignment: WrapAlignment.end,
            children: [
              OutlinedButton(
                key: const Key('payment-test'),
                onPressed: _busy || s?.secretSaved != true ? null : _test,
                child: Text(l10n.paymentProviderTest),
              ),
              FilledButton(
                key: const Key('payment-save'),
                onPressed: _busy ? null : _save,
                child: Text(l10n.commonSave),
              ),
            ],
          ),
        ],
        for (final message in [?_error, ?_testResult])
          Padding(
            padding: const EdgeInsets.only(top: 8),
            child: Text(
              message,
              key: Key(message == _error ? 'payment-error' : 'payment-test-result'),
              style: TextStyle(color: message == _testResult && _testOk ? scheme.primary : scheme.error),
            ),
          ),
      ],
    );
  }
}
