import 'package:flutter/material.dart';

import '../branding/paynesh_logo.dart';
import '../l10n/language.dart';
import 'business.dart';
import 'session.dart';

/// Asks a store build for the business code, checks it, and lets the user
/// confirm the business name before connecting (spec app-business-connection).
class BusinessCodeScreen extends StatefulWidget {
  const BusinessCodeScreen({
    super.key,
    required this.business,
    required this.session,
  });

  final BusinessController business;
  final SessionController session;

  @override
  State<BusinessCodeScreen> createState() => _BusinessCodeScreenState();
}

class _BusinessCodeScreenState extends State<BusinessCodeScreen> {
  final _code = TextEditingController();
  bool _busy = false;
  String? _error;

  Future<void> _submit() async {
    if (_code.text.trim().isEmpty) {
      setState(() => _error = context.l10n.authBusinessCodeRequired);
      return;
    }
    setState(() {
      _busy = true;
      _error = null;
    });
    try {
      final name = await widget.business.lookup(_code.text);
      if (!mounted) return;
      // No spinner behind the confirmation dialog.
      setState(() => _busy = false);
      final confirmed = await showDialog<bool>(
        context: context,
        builder: (context) => AlertDialog(
          title: Text(context.l10n.authConnectBusinessTitle),
          content: Text(name, key: const Key('business-confirm-name')),
          actions: [
            TextButton(
              onPressed: () => Navigator.pop(context, false),
              child: Text(context.l10n.commonCancel),
            ),
            FilledButton(
              key: const Key('business-confirm'),
              onPressed: () => Navigator.pop(context, true),
              child: Text(context.l10n.authConnect),
            ),
          ],
        ),
      );
      if (confirmed != true) return;
      await widget.business.choose(_code.text, name);
      await widget.session.restore();
    } on BusinessLookupError catch (e) {
      if (mounted) setState(() => _error = e.message(context.l10n));
    } finally {
      if (mounted) setState(() => _busy = false);
    }
  }

  @override
  void dispose() {
    _code.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      body: Center(
        // Scrolls when the keyboard leaves too little room (design D4).
        child: SingleChildScrollView(
          child: ConstrainedBox(
            constraints: const BoxConstraints(maxWidth: 360),
            child: Padding(
              padding: const EdgeInsets.all(24),
              child: Column(
                mainAxisSize: MainAxisSize.min,
                crossAxisAlignment: CrossAxisAlignment.stretch,
                children: [
                  const Center(child: PayneshLogo.full()),
                  const SizedBox(height: 16),
                  Text(
                    context.l10n.authBusinessCodeIntro,
                    textAlign: TextAlign.center,
                  ),
                  const SizedBox(height: 24),
                  TextField(
                    key: const Key('business-code'),
                    controller: _code,
                    decoration: InputDecoration(
                      labelText: context.l10n.authBusinessCodeLabel,
                    ),
                    autocorrect: false,
                    textInputAction: TextInputAction.go,
                    onSubmitted: (_) => _submit(),
                    enabled: !_busy,
                  ),
                  const SizedBox(height: 12),
                  if (_error != null)
                    Text(
                      _error!,
                      key: const Key('business-code-error'),
                      style: TextStyle(
                        color: Theme.of(context).colorScheme.error,
                      ),
                      textAlign: TextAlign.center,
                    ),
                  const SizedBox(height: 12),
                  FilledButton(
                    key: const Key('business-code-submit'),
                    onPressed: _busy ? null : _submit,
                    child: _busy
                        ? const SizedBox.square(
                            dimension: 20,
                            child: CircularProgressIndicator(strokeWidth: 2),
                          )
                        : Text(context.l10n.authContinue),
                  ),
                ],
              ),
            ),
          ),
        ),
      ),
    );
  }
}
