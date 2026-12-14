import 'package:flutter/material.dart';
import 'package:flutter/services.dart';

import '../api/api_client.dart';
import '../auth/session.dart';
import '../l10n/language.dart';
import '../settings/settings_models.dart';
import 'staff_api.dart';

/// Admin: list, create, edit/deactivate staff and reset PINs.
class StaffScreen extends StatefulWidget {
  const StaffScreen({
    super.key,
    required this.api,
    required this.me,
    this.terms = Terms.standard,
    this.stations = true,
  });

  final StaffApi api;
  final Me me;

  /// The configured name of the `waiter` role (spec business-features).
  final Terms terms;

  /// Whether station accounts can be created (feature `stations`).
  final bool stations;

  @override
  State<StaffScreen> createState() => _StaffScreenState();
}

class _StaffScreenState extends State<StaffScreen> {
  List<StaffMember>? _staff;
  String? _error;

  @override
  void initState() {
    super.initState();
    _load();
  }

  Future<void> _load() async {
    try {
      final staff = await widget.api.list();
      if (mounted) {
        setState(() {
          _staff = staff;
          _error = null;
        });
      }
    } on ApiError catch (e) {
      if (mounted) setState(() => _error = e.message);
    }
  }

  Future<void> _openForm([StaffMember? member]) async {
    final saved = await showDialog<bool>(
      context: context,
      builder: (_) => _StaffFormDialog(
        api: widget.api,
        member: member,
        terms: widget.terms,
        stations: widget.stations,
      ),
    );
    if (saved == true) await _load();
  }

  Future<void> _resetPin(StaffMember member) async {
    final done = await showDialog<bool>(
      context: context,
      builder: (_) => _ResetPinDialog(api: widget.api, member: member),
    );
    if (done == true && mounted) {
      ScaffoldMessenger.of(context)
          .showSnackBar(SnackBar(content: Text(context.l10n.staffPinWasReset(member.displayName))));
    }
  }

  @override
  Widget build(BuildContext context) {
    final staff = _staff;
    final l10n = context.l10n;
    return Scaffold(
      floatingActionButton: FloatingActionButton.extended(
        key: const Key('staff-add'),
        onPressed: () => _openForm(),
        icon: const Icon(Icons.person_add),
        label: Text(l10n.staffAdd),
      ),
      body: _error != null
          ? Center(child: Text(_error!))
          : staff == null
          ? const Center(child: CircularProgressIndicator())
          : ListView(
              padding: const EdgeInsets.only(bottom: 88),
              children: [
                for (final m in staff)
                  ListTile(
                    key: Key('staff-${m.username}'),
                    leading: Icon(switch (m.role) {
                      Role.admin => Icons.admin_panel_settings,
                      Role.station => Icons.print,
                      Role.waiter => Icons.person,
                    }),
                    title: Text(
                      m.displayName,
                      style: m.active
                          ? null
                          : const TextStyle(decoration: TextDecoration.lineThrough),
                    ),
                    subtitle: Text(
                      [
                        m.username,
                        l10n.staffRoleInText(
                          _roleLabel(l10n, m.role, widget.terms).toLowerCase(),
                          _roleLabel(l10n, m.role, widget.terms),
                        ),
                        if (!m.active) l10n.staffInactive,
                      ].join(' · '),
                    ),
                    onTap: () => _openForm(m),
                    trailing: IconButton(
                      tooltip: l10n.staffResetPin,
                      icon: const Icon(Icons.password),
                      onPressed: () => _resetPin(m),
                    ),
                  ),
              ],
            ),
    );
  }
}

// PINs set here belong to someone else, so they are shown in plain text (the
// admin passes them on) and are not offered to password managers.
final _pinFormatters = [
  FilteringTextInputFormatter.digitsOnly,
  LengthLimitingTextInputFormatter(8),
];

class _StaffFormDialog extends StatefulWidget {
  const _StaffFormDialog({
    required this.api,
    this.member,
    required this.terms,
    required this.stations,
  });

  final StaffApi api;
  final StaffMember? member;
  final Terms terms;
  final bool stations;

  @override
  State<_StaffFormDialog> createState() => _StaffFormDialogState();
}

class _StaffFormDialogState extends State<_StaffFormDialog> {
  late final _username = TextEditingController(text: widget.member?.username);
  late final _displayName = TextEditingController(text: widget.member?.displayName);
  final _pin = TextEditingController();
  late Role _role = widget.member?.role ?? Role.waiter;
  late bool _active = widget.member?.active ?? true;
  late final Set<int> _printerIds = {...?widget.member?.printerIds};
  List<({int id, String name})>? _printers;

  @override
  void initState() {
    super.initState();
    widget.api.printers().then((p) {
      if (mounted) setState(() => _printers = p);
    }, onError: (_) {});
  }

  /// Only stations show printers; the backend drops them for other roles.
  List<int> get _assigned => _role == Role.station ? _printerIds.toList() : const [];
  Map<String, String> _fieldErrors = {};
  String? _error;
  bool _busy = false;

  bool get _isNew => widget.member == null;

  Future<void> _save() async {
    setState(() {
      _busy = true;
      _error = null;
      _fieldErrors = {};
    });
    try {
      if (_isNew) {
        await widget.api.create(
          username: _username.text.trim(),
          displayName: _displayName.text.trim(),
          role: _role,
          pin: _pin.text,
          printerIds: _assigned,
        );
      } else {
        await widget.api.update(
          widget.member!.id,
          displayName: _displayName.text.trim(),
          role: _role,
          active: _active,
          printerIds: _assigned,
        );
      }
      if (mounted) Navigator.pop(context, true);
    } on ApiError catch (e) {
      if (mounted) {
        setState(() {
          _fieldErrors = e.fieldErrors;
          _error = e.fieldErrors.isEmpty ? e.message : null;
        });
      }
    } finally {
      if (mounted) setState(() => _busy = false);
    }
  }

  @override
  Widget build(BuildContext context) {
    final l10n = context.l10n;
    return AlertDialog(
      title: Text(
        _isNew ? l10n.staffAdd : l10n.staffEdit(widget.member!.displayName),
      ),
      content: SizedBox(
        width: 360,
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            TextField(
              key: const Key('staff-username'),
              controller: _username,
              enabled: _isNew,
              decoration: InputDecoration(
                labelText: l10n.staffUsername,
                errorText: _fieldErrors['username'],
              ),
            ),
            TextField(
              key: const Key('staff-display-name'),
              controller: _displayName,
              decoration: InputDecoration(
                labelText: l10n.staffDisplayName,
                errorText: _fieldErrors['displayName'],
              ),
            ),
            if (_isNew)
              TextField(
                key: const Key('staff-pin'),
                controller: _pin,
                keyboardType: TextInputType.number,
                autofillHints: const [],
                inputFormatters: _pinFormatters,
                decoration: InputDecoration(
                  labelText: l10n.staffPin,
                  errorText: _fieldErrors['pin'],
                ),
              ),
            const SizedBox(height: 16),
            SegmentedButton<Role>(
              segments: [
                for (final role in [Role.waiter, Role.admin, Role.station])
                  // No station view while stations are off (spec staff-access).
                  if (role != Role.station || widget.stations || _role == Role.station)
                    ButtonSegment(
                      value: role,
                      label: Text(_roleLabel(l10n, role, widget.terms)),
                    ),
              ],
              selected: {_role},
              onSelectionChanged: (s) => setState(() => _role = s.first),
            ),
            if (_role == Role.station) ...[
              const SizedBox(height: 12),
              Text(l10n.staffStationPrinters),
              Wrap(
                spacing: 8,
                children: [
                  for (final p in _printers ?? const <({int id, String name})>[])
                    FilterChip(
                      key: Key('staff-printer-${p.name}'),
                      label: Text(p.name),
                      selected: _printerIds.contains(p.id),
                      onSelected: (on) =>
                          setState(() => on ? _printerIds.add(p.id) : _printerIds.remove(p.id)),
                    ),
                ],
              ),
              if (_fieldErrors['printerIds'] != null)
                Text(
                  _fieldErrors['printerIds']!,
                  key: const Key('staff-printers-error'),
                  style: TextStyle(color: Theme.of(context).colorScheme.error),
                ),
            ],
            if (!_isNew)
              SwitchListTile(
                key: const Key('staff-active'),
                title: Text(l10n.staffActive),
                subtitle: Text(l10n.staffInactiveHint),
                value: _active,
                onChanged: (v) => setState(() => _active = v),
              ),
            if (_error != null) ...[
              const SizedBox(height: 8),
              Text(_error!, style: TextStyle(color: Theme.of(context).colorScheme.error)),
            ],
          ],
        ),
      ),
      actions: [
        TextButton(
          onPressed: () => Navigator.pop(context, false),
          child: Text(l10n.commonCancel),
        ),
        FilledButton(
          key: const Key('staff-save'),
          onPressed: _busy ? null : _save,
          child: Text(l10n.commonSave),
        ),
      ],
    );
  }
}

class _ResetPinDialog extends StatefulWidget {
  const _ResetPinDialog({required this.api, required this.member});

  final StaffApi api;
  final StaffMember member;

  @override
  State<_ResetPinDialog> createState() => _ResetPinDialogState();
}

class _ResetPinDialogState extends State<_ResetPinDialog> {
  final _pin = TextEditingController();
  String? _error;

  Future<void> _save() async {
    try {
      await widget.api.resetPin(widget.member.id, _pin.text);
      if (mounted) Navigator.pop(context, true);
    } on ApiError catch (e) {
      setState(() => _error = e.fieldErrors['pin'] ?? e.message);
    }
  }

  @override
  Widget build(BuildContext context) {
    final l10n = context.l10n;
    return AlertDialog(
      title: Text(l10n.staffResetPinFor(widget.member.displayName)),
      content: TextField(
        key: const Key('reset-pin'),
        controller: _pin,
        keyboardType: TextInputType.number,
        autofillHints: const [],
        autofocus: true,
        inputFormatters: _pinFormatters,
        decoration: InputDecoration(labelText: l10n.staffNewPin, errorText: _error),
      ),
      actions: [
        TextButton(
          onPressed: () => Navigator.pop(context, false),
          child: Text(l10n.commonCancel),
        ),
        FilledButton(
          key: const Key('reset-pin-save'),
          onPressed: _save,
          child: Text(l10n.commonSave),
        ),
      ],
    );
  }
}

/// The `waiter` role is shown with its configured name (spec business-features).
String _roleLabel(AppLocalizations l10n, Role role, Terms terms) =>
    switch (role) {
      Role.waiter => terms.waiter,
      Role.admin => l10n.roleAdmin,
      Role.station => l10n.roleStation,
    };
