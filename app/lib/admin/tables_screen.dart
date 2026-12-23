import 'package:flutter/material.dart';
import 'package:flutter/services.dart';

import '../api/api_client.dart';
import '../floorplan/floor_plan_api.dart';
import '../floorplan/floor_plan_draft.dart';
import '../floorplan/floor_plan_editor.dart';
import '../floorplan/floor_plan_export.dart';
import '../floorplan/floor_plan_view.dart';
import '../home/section_guard.dart';
import '../l10n/language.dart';
import '../ui/phone_theme.dart';
import 'tables_admin_prefs.dart';
import 'tables_api.dart';

/// Admin: the restaurant's tables, which waiters pick when taking an order,
/// and the groups (rows or areas) that sort them into tabs on the order screen.
/// Sent orders keep their table number as text, so editing or deleting a
/// table or group never changes them.
class TablesScreen extends StatefulWidget {
  const TablesScreen({
    super.key,
    required this.api,
    this.selfOrdering = false,
    this.prefs,
    this.floorPlanApi,
  });

  final TablesApi api;

  /// With it, a "List | Plan" switch shows the floor plan editor (change
  /// add-floor-plan, design D5).
  final FloorPlanApi? floorPlanApi;

  /// Remembers the collapsed sections on this device (change
  /// collapsible-table-groups, design D1). Without it they last only while
  /// the screen is open.
  final TablesAdminPrefs? prefs;

  /// While `self-ordering` is on, the QR code cards can be downloaded and a
  /// table's QR code regenerated (change self-ordering, task 6.3).
  final bool selfOrdering;

  @override
  State<TablesScreen> createState() => _TablesScreenState();
}

class _TablesScreenState extends State<TablesScreen> {
  List<TableData>? _tables;
  List<TableGroupData> _groups = const [];
  String? _error;

  /// The ids of the tables selected for deleting, or null outside of
  /// selection mode (design D8).
  Set<int>? _selected;

  /// The keys of the collapsed sections: group ids and `none` for "No group"
  /// (change collapsible-table-groups, design D1).
  Set<String> _collapsed = {};
  bool _collapsedLoaded = false;

  /// "Plan" is shown instead of the list (change add-floor-plan).
  bool _planView = false;
  final _draft = FloorPlanDraft();
  bool _planLoaded = false;
  String? _planError;
  SectionGuard? _guard;

  @override
  void initState() {
    super.initState();
    _load();
  }

  @override
  void didChangeDependencies() {
    super.didChangeDependencies();
    final guard = SectionGuardScope.maybeOf(context);
    if (guard != _guard) {
      _guard?.unregister(_mayLeave);
      _guard = guard?..register(_mayLeave);
    }
  }

  @override
  void dispose() {
    _guard?.unregister(_mayLeave);
    _draft.dispose();
    super.dispose();
  }

  Future<void> _loadPlan() async {
    try {
      final plan = await widget.floorPlanApi!.adminPlan();
      // The table list too, for numbers, names, and groups changed meanwhile.
      await _load();
      if (mounted) {
        _draft.reset(plan);
        setState(() {
          _planLoaded = true;
          _planError = null;
        });
      }
    } on ApiError catch (e) {
      if (mounted) setState(() => _planError = e.message);
    }
  }

  /// Asks before unsaved plan changes are dropped (spec floor-plan, "Leave
  /// with unsaved changes"); true when the admin may go on.
  Future<bool> _mayLeave() async {
    if (!_planView || !_draft.dirty) return true;
    final discard = await showDialog<bool>(
      context: context,
      builder: (context) => AlertDialog(
        title: Text(context.l10n.floorPlanDiscardTitle),
        content: Text(context.l10n.floorPlanDiscardText),
        actions: [
          TextButton(
            key: const Key('plan-leave-stay'),
            onPressed: () => Navigator.pop(context, false),
            child: Text(context.l10n.floorPlanStay),
          ),
          FilledButton(
            key: const Key('plan-leave-discard'),
            onPressed: () => Navigator.pop(context, true),
            child: Text(context.l10n.floorPlanDiscardConfirm),
          ),
        ],
      ),
    );
    if (discard != true) return false;
    _draft.discard();
    return true;
  }

  Future<void> _showPlan(bool plan) async {
    if (plan == _planView) return;
    if (!plan && !await _mayLeave()) return;
    if (!mounted) return;
    setState(() => _planView = plan);
    if (plan) await _loadPlan();
  }

  Widget _viewSwitch() => Padding(
        padding: const EdgeInsets.fromLTRB(8, 8, 8, 0),
        child: Align(
          alignment: Alignment.centerLeft,
          child: SegmentedButton<bool>(
            segments: [
              ButtonSegment(
                value: false,
                icon: const Icon(Icons.list),
                label: Text(context.l10n.adminTablesViewList, key: const Key('tables-view-list')),
              ),
              ButtonSegment(
                value: true,
                icon: const Icon(Icons.map_outlined),
                label: Text(context.l10n.adminTablesViewPlan, key: const Key('tables-view-plan')),
              ),
            ],
            selected: {_planView},
            showSelectedIcon: false,
            onSelectionChanged: (s) => _showPlan(s.single),
          ),
        ),
      );

  /// The editor on wide screens; on phones the plan read-only with a hint
  /// (spec floor-plan, "Plan editing needs a wide screen").
  Widget _plan() {
    if (_planError != null && !_planLoaded) {
      return Center(
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            Text(_planError!),
            TextButton(onPressed: _loadPlan, child: Text(context.l10n.commonRetry)),
          ],
        ),
      );
    }
    if (!_planLoaded) return const Center(child: CircularProgressIndicator());
    if (isPhone(context)) {
      return Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          Padding(
            padding: const EdgeInsets.fromLTRB(16, 8, 8, 8),
            child: Row(
              children: [
                Expanded(child: Text(context.l10n.floorPlanPhoneHint, key: const Key('plan-phone-hint'))),
                if (!_draft.saved.isEmpty) FloorPlanExportButton(api: widget.floorPlanApi!),
              ],
            ),
          ),
          Expanded(child: FloorPlanView(plan: _draft.saved)),
        ],
      );
    }
    return PopScope(
      canPop: !_draft.dirty,
      onPopInvokedWithResult: (didPop, _) async {
        if (didPop) return;
        final navigator = Navigator.of(context);
        if (await _mayLeave()) navigator.pop();
      },
      child: FloorPlanEditor(
        api: widget.floorPlanApi!,
        draft: _draft,
        tables: _tables ?? const [],
        groups: _groups,
        onReload: _loadPlan,
      ),
    );
  }

  Future<void> _load() async {
    try {
      final tables = await widget.api.list();
      final groups = await widget.api.adminGroups();
      if (!_collapsedLoaded) {
        _collapsedLoaded = true;
        try {
          _collapsed = await widget.prefs?.loadCollapsed() ?? {};
        } catch (_) {
          // The sections just start expanded.
        }
      }
      if (mounted) {
        setState(() {
          _tables = tables;
          _groups = groups;
          _error = null;
          // Tables deleted meanwhile cannot stay selected.
          _selected?.retainAll({for (final t in tables) t.id});
          // Remembered groups that no longer exist are ignored; the next
          // save drops them.
          _collapsed.retainAll({'none', for (final g in groups) '${g.id}'});
        });
      }
    } on ApiError catch (e) {
      if (mounted) setState(() => _error = e.message);
    }
  }

  Future<void> _openForm([TableData? table]) async {
    final saved = await showDialog<bool>(
      context: context,
      builder: (_) => _TableFormDialog(api: widget.api, table: table, groups: _groups),
    );
    if (saved == true) await _load();
  }

  Future<void> _openGroupForm([TableGroupData? group]) async {
    final saved = await showDialog<bool>(
      context: context,
      builder: (_) => _GroupFormDialog(api: widget.api, group: group),
    );
    if (saved == true) await _load();
  }

  /// Moves [group] one place up ([delta] -1) or down (+1).
  Future<void> _moveGroup(TableGroupData group, int delta) async {
    final ids = [for (final g in _groups) g.id];
    final from = ids.indexOf(group.id);
    final to = from + delta;
    if (to < 0 || to >= ids.length) return;
    ids
      ..removeAt(from)
      ..insert(to, group.id);
    await _run(() => widget.api.reorderGroups(ids));
  }

  Future<void> _deleteGroup(TableGroupData group) async {
    final confirmed = await showDialog<bool>(
      context: context,
      builder: (context) => AlertDialog(
        title: Text(context.l10n.adminTablesDeleteGroupTitle(group.name)),
        content: Text(context.l10n.adminTablesDeleteGroupText),
        actions: [
          TextButton(
              onPressed: () => Navigator.pop(context, false),
              child: Text(context.l10n.commonCancel)),
          FilledButton(
              key: const Key('group-delete-confirm'),
              onPressed: () => Navigator.pop(context, true),
              child: Text(context.l10n.commonDelete)),
        ],
      ),
    );
    if (confirmed != true) return;
    await _run(() => widget.api.deleteGroup(group.id));
  }

  /// Runs an admin change, shows its error, and reloads.
  Future<void> _run(Future<void> Function() change) async {
    try {
      await change();
    } on ApiError catch (e) {
      if (mounted) {
        ScaffoldMessenger.of(context)
            .showSnackBar(SnackBar(content: Text(e.message)));
      }
    }
    await _load();
  }

  Future<void> _delete(TableData table) async {
    final confirmed = await showDialog<bool>(
      context: context,
      builder: (context) => AlertDialog(
        title: Text(context.l10n.adminTablesDeleteTitle(table.number)),
        content: Text(context.l10n.adminTablesDeleteText),
        actions: [
          TextButton(
              onPressed: () => Navigator.pop(context, false),
              child: Text(context.l10n.commonCancel)),
          FilledButton(
              key: const Key('table-delete-confirm'),
              onPressed: () => Navigator.pop(context, true),
              child: Text(context.l10n.commonDelete)),
        ],
      ),
    );
    if (confirmed != true) return;
    await _run(() => widget.api.delete(table.id));
  }

  /// Asks first, then gives [table] a new QR code (spec table-management,
  /// "Regenerate a table's QR code").
  Future<void> _regenerateQr(TableData table) async {
    final confirmed = await showDialog<bool>(
      context: context,
      builder: (context) => AlertDialog(
        title: Text(context.l10n.adminTablesQrRegenerateTitle(table.number)),
        content: Text(context.l10n.adminTablesQrRegenerateText),
        actions: [
          TextButton(
              onPressed: () => Navigator.pop(context, false),
              child: Text(context.l10n.commonCancel)),
          FilledButton(
              key: const Key('table-qr-confirm'),
              onPressed: () => Navigator.pop(context, true),
              child: Text(context.l10n.adminTablesQrRegenerate)),
        ],
      ),
    );
    if (confirmed != true) return;
    String message;
    try {
      await widget.api.regenerateQr(table.id);
      message = mounted ? context.l10n.adminTablesQrRegenerated(table.number) : '';
    } on ApiError catch (e) {
      message = e.message;
    }
    if (mounted) ScaffoldMessenger.of(context).showSnackBar(SnackBar(content: Text(message)));
  }

  Future<void> _downloadQrCodes() async {
    try {
      final name = await widget.api.downloadQrCodes();
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(SnackBar(content: Text(context.l10n.invoiceSaved(name))));
      }
    } on ApiError catch (e) {
      if (mounted) ScaffoldMessenger.of(context).showSnackBar(SnackBar(content: Text(e.message)));
    }
  }

  /// Collapses or expands one section and remembers it.
  void _toggleCollapsed(String key) {
    setState(() {
      if (!_collapsed.remove(key)) _collapsed.add(key);
    });
    _saveCollapsed();
  }

  /// The keys of the sections shown for [tables]: all groups, and "No group"
  /// when it has tables.
  List<String> _sectionKeys(List<TableData> tables) {
    final groupIds = {for (final g in _groups) g.id};
    return [
      for (final g in _groups) '${g.id}',
      if (tables.any((t) => !groupIds.contains(t.groupId))) 'none',
    ];
  }

  /// Collapses all shown sections, or expands all when all are collapsed
  /// (design D3).
  void _toggleCollapseAll(List<String> keys) {
    setState(() {
      _collapsed = keys.every(_collapsed.contains) ? {} : {...keys};
    });
    _saveCollapsed();
  }

  Future<void> _saveCollapsed() async {
    try {
      await widget.prefs?.saveCollapsed({..._collapsed});
    } catch (_) {
      // The state stays in memory for this session.
    }
  }

  void _toggle(TableData table) => setState(() {
        final selected = _selected ??= {};
        if (!selected.remove(table.id)) selected.add(table.id);
      });

  /// Selects all [tables] of a section, or clears them when all are selected.
  void _toggleAll(List<TableData> tables) => setState(() {
        final selected = _selected ??= {};
        final ids = [for (final t in tables) t.id];
        if (ids.every(selected.contains)) {
          selected.removeAll(ids);
        } else {
          selected.addAll(ids);
        }
      });

  Future<void> _deleteSelected() async {
    final ids = _selected?.toList() ?? const <int>[];
    if (ids.isEmpty) return;
    final confirmed = await showDialog<bool>(
      context: context,
      builder: (context) => AlertDialog(
        title: Text(context.l10n.adminTablesDeleteCount(ids.length)),
        content: Text(context.l10n.adminTablesDeleteText),
        actions: [
          TextButton(
              onPressed: () => Navigator.pop(context, false),
              child: Text(context.l10n.commonCancel)),
          FilledButton(
              key: const Key('tables-delete-confirm'),
              onPressed: () => Navigator.pop(context, true),
              child: Text(context.l10n.commonDelete)),
        ],
      ),
    );
    if (confirmed != true) return;
    setState(() => _selected = null);
    await _run(() => widget.api.deleteMany(ids));
  }

  /// True when all, false when none, null when some of [tables] are selected.
  bool? _sectionState(List<TableData> tables) {
    final selected = _selected ?? const <int>{};
    final count = tables.where((t) => selected.contains(t.id)).length;
    if (count == 0) return false;
    return count == tables.length ? true : null;
  }

  /// The header of a group's section, or of "No group" when [group] is null.
  Widget _sectionHeader(BuildContext context, TableGroupData? group, int index,
      List<TableData> tables) {
    final selecting = _selected != null;
    final l10n = context.l10n;
    final id = group == null ? 'none' : '${group.id}';
    final collapsed = _collapsed.contains(id);
    final chevron = IconButton(
      key: Key('group-collapse-$id'),
      tooltip: collapsed ? l10n.adminTablesExpand : l10n.adminTablesCollapse,
      icon: Icon(collapsed ? Icons.chevron_right : Icons.expand_more),
      onPressed: () => _toggleCollapsed(id),
    );
    final name = group?.name ?? l10n.adminTablesNoGroup;
    final count = l10n.adminTablesCount(tables.length);
    final actions = [
      chevron,
      if (group != null && !selecting) ...[
        IconButton(
          key: Key('group-up-${group.id}'),
          tooltip: l10n.adminTablesMoveUp,
          icon: const Icon(Icons.arrow_upward),
          onPressed: index == 0 ? null : () => _moveGroup(group, -1),
        ),
        IconButton(
          key: Key('group-down-${group.id}'),
          tooltip: l10n.adminTablesMoveDown,
          icon: const Icon(Icons.arrow_downward),
          onPressed: index == _groups.length - 1 ? null : () => _moveGroup(group, 1),
        ),
        IconButton(
          key: Key('group-delete-${group.id}'),
          tooltip: l10n.adminTablesDeleteGroup,
          icon: const Icon(Icons.delete_outline),
          onPressed: () => _deleteGroup(group),
        ),
      ],
    ];
    final phone = isPhone(context);
    final theme = Theme.of(context);
    final tile = ListTile(
      key: Key('group-$id'),
      leading: selecting
          ? Checkbox(
              key: Key('group-check-$id'),
              semanticLabel: name,
              tristate: true,
              value: _sectionState(tables),
              onChanged: tables.isEmpty ? null : (_) => _toggleAll(tables),
            )
          : Icon(group == null ? Icons.folder_off_outlined : Icons.folder_outlined),
      // On phones the count sits right after the name, which gives up its
      // width first (change phone-table-group-header, design D1 and D3).
      title: phone
          ? Row(
              crossAxisAlignment: CrossAxisAlignment.baseline,
              textBaseline: TextBaseline.alphabetic,
              children: [
                Flexible(
                  child: Text(name,
                      maxLines: 1, overflow: TextOverflow.ellipsis, style: theme.textTheme.titleMedium),
                ),
                const SizedBox(width: 8),
                Text(count,
                    key: Key('group-count-$id'),
                    maxLines: 1,
                    softWrap: false,
                    style: theme.textTheme.bodyMedium
                        ?.copyWith(color: theme.colorScheme.onSurfaceVariant)),
              ],
            )
          : Text(name, style: theme.textTheme.titleMedium),
      subtitle: phone ? null : Text(count, key: Key('group-count-$id')),
      onTap: selecting
          ? (tables.isEmpty ? null : () => _toggleAll(tables))
          : group == null
              ? null
              : () => _openGroupForm(group),
      trailing: phone
          ? null
          : actions.length == 1
              ? chevron
              : Row(mainAxisSize: MainAxisSize.min, children: actions),
    );
    if (!phone) return tile;
    // The actions in their own row below the name, outside the tile so a tap
    // between two buttons does not rename the group (design D1, D2). 44 px
    // lines up the first icon with the name: 16 padding + 24 leading + 16 gap
    // − 12 icon button padding.
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        tile,
        Padding(
          padding: const EdgeInsets.only(left: 44),
          child: Row(mainAxisSize: MainAxisSize.min, children: actions),
        ),
      ],
    );
  }

  Widget _tableTile(TableData t) {
    final selecting = _selected != null;
    return ListTile(
      key: Key('table-${t.number}'),
      contentPadding: const EdgeInsets.only(left: 32, right: 16),
      leading: selecting
          ? Checkbox(
              key: Key('table-check-${t.number}'),
              semanticLabel: t.name ?? context.l10n.adminTablesTable(t.number),
              value: _selected!.contains(t.id),
              onChanged: (_) => _toggle(t),
            )
          : CircleAvatar(child: Text(t.number, maxLines: 1)),
      title: Text(t.name ?? context.l10n.adminTablesTable(t.number),
          style: t.active ? null : const TextStyle(decoration: TextDecoration.lineThrough)),
      subtitle: t.active ? null : Text(context.l10n.adminTablesInactive, key: Key('table-subtitle-${t.number}')),
      onTap: selecting ? () => _toggle(t) : () => _openForm(t),
      onLongPress: selecting ? null : () => _toggle(t),
      trailing: selecting
          ? null
          : Row(
              mainAxisSize: MainAxisSize.min,
              children: [
                if (widget.selfOrdering)
                  IconButton(
                    key: Key('table-qr-${t.number}'),
                    tooltip: context.l10n.adminTablesQrRegenerate,
                    icon: const Icon(Icons.qr_code_2),
                    onPressed: () => _regenerateQr(t),
                  ),
                IconButton(
                  key: Key('table-delete-${t.number}'),
                  tooltip: context.l10n.commonDelete,
                  icon: const Icon(Icons.delete_outline),
                  onPressed: () => _delete(t),
                ),
              ],
            ),
    );
  }

  /// One section per group in admin order, then "No group" if it has tables
  /// (design D7). Tables keep the natural order of the list.
  List<Widget> _sections(BuildContext context, List<TableData> tables) {
    final groupIds = {for (final g in _groups) g.id};
    final ungrouped = [
      for (final t in tables)
        if (!groupIds.contains(t.groupId)) t,
    ];
    return [
      for (final (i, g) in _groups.indexed) ...() {
        final members = [
          for (final t in tables)
            if (t.groupId == g.id) t,
        ];
        return [
          _sectionHeader(context, g, i, members),
          if (!_collapsed.contains('${g.id}'))
            for (final t in members) _tableTile(t),
        ];
      }(),
      if (ungrouped.isNotEmpty) ...[
        _sectionHeader(context, null, -1, ungrouped),
        if (!_collapsed.contains('none'))
          for (final t in ungrouped) _tableTile(t),
      ],
    ];
  }

  Widget _toolbar() {
    final selecting = _selected != null;
    final keys = _sectionKeys(_tables ?? const []);
    final allCollapsed = keys.every(_collapsed.contains);
    final collapseLabel = allCollapsed
        ? context.l10n.adminTablesExpandAll
        : context.l10n.adminTablesCollapseAll;
    return Padding(
      padding: const EdgeInsets.fromLTRB(8, 8, 8, 0),
      // Flexible buttons: the phone theme's larger labels must fit 360 px at
      // 130 % text (change phone-friendly-ui).
      child: Row(
        mainAxisAlignment: MainAxisAlignment.spaceBetween,
        children: [
          // Expanded so the hint wraps on phones (change
          // fix-phone-table-selection-overflow, design D1).
          if (selecting)
            Expanded(
              child: Padding(
                padding: const EdgeInsets.only(left: 8),
                child: Text(context.l10n.adminTablesSelectHint,
                    style: Theme.of(context).textTheme.bodyMedium),
              ),
            )
          else ...[
            Flexible(
              child: TextButton.icon(
                key: const Key('table-select'),
                onPressed: _tables?.isEmpty ?? true ? null : () => setState(() => _selected = {}),
                icon: const Icon(Icons.checklist),
                label: Text(context.l10n.adminTablesSelect),
              ),
            ),
            if (widget.selfOrdering)
              Flexible(
                child: TextButton.icon(
                  key: const Key('tables-qr-download'),
                  onPressed: _tables?.any((t) => t.active) ?? false ? _downloadQrCodes : null,
                  icon: const Icon(Icons.qr_code),
                  label: Text(context.l10n.adminTablesQrDownload),
                ),
              ),
            // Icon-only on phones, where a fourth label does not fit next to
            // the others (change collapsible-table-groups, design D3).
            if (keys.isNotEmpty && isPhone(context))
              IconButton(
                key: const Key('tables-collapse-all'),
                tooltip: collapseLabel,
                onPressed: () => _toggleCollapseAll(keys),
                icon: Icon(allCollapsed ? Icons.unfold_more : Icons.unfold_less),
              )
            else if (keys.isNotEmpty)
              Flexible(
                child: TextButton.icon(
                  key: const Key('tables-collapse-all'),
                  onPressed: () => _toggleCollapseAll(keys),
                  icon: Icon(allCollapsed ? Icons.unfold_more : Icons.unfold_less),
                  label: Text(collapseLabel),
                ),
              ),
            Flexible(
              child: TextButton.icon(
                key: const Key('group-add'),
                onPressed: () => _openGroupForm(),
                icon: const Icon(Icons.add),
                label: Text(context.l10n.adminTablesAddGroup),
              ),
            ),
          ],
        ],
      ),
    );
  }

  Widget? _selectionBar() {
    final selected = _selected;
    if (selected == null) return null;
    final phone = isPhone(context);
    final count = Text(context.l10n.adminTablesSelected(selected.length), key: const Key('tables-selected-count'));
    final buttons = [
      // An ✕ on phones, where a text button next to the delete button does
      // not fit (design D2).
      if (phone)
        IconButton(
          key: const Key('table-select-cancel'),
          tooltip: context.l10n.commonCancel,
          onPressed: () => setState(() => _selected = null),
          icon: const Icon(Icons.close),
        )
      else
        TextButton(
          key: const Key('table-select-cancel'),
          onPressed: () => setState(() => _selected = null),
          child: Text(context.l10n.commonCancel),
        ),
      const SizedBox(width: 8),
      Flexible(
        child: FilledButton.icon(
          key: const Key('table-delete-selected'),
          onPressed: selected.isEmpty ? null : _deleteSelected,
          icon: const Icon(Icons.delete_outline),
          label: Text(context.l10n.adminTablesDeleteSelected(selected.length),
              maxLines: 1, overflow: TextOverflow.ellipsis),
        ),
      ),
    ];
    return SafeArea(
      child: Material(
        elevation: 8,
        child: Padding(
          padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 8),
          // On phones the count gets its own line, so long languages at
          // large text still fit next to the buttons (change add-floor-plan,
          // task 6.1).
          child: phone
              ? Column(
                  mainAxisSize: MainAxisSize.min,
                  crossAxisAlignment: CrossAxisAlignment.stretch,
                  children: [
                    count,
                    Row(mainAxisAlignment: MainAxisAlignment.end, children: buttons),
                  ],
                )
              : Row(children: [Expanded(child: count), ...buttons]),
        ),
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    final tables = _tables;
    final list = _error != null
        ? Center(child: Text(_error!))
        : tables == null
            ? const Center(child: CircularProgressIndicator())
            : ListView(
                padding: const EdgeInsets.only(bottom: 88),
                children: [
                  _toolbar(),
                  if (tables.isEmpty)
                    Padding(
                      padding: const EdgeInsets.all(24),
                      child: Center(child: Text(context.l10n.adminTablesEmpty)),
                    ),
                  ..._sections(context, tables),
                ],
              );
    return Scaffold(
      floatingActionButton: _selected != null || _planView
          ? null
          : FloatingActionButton.extended(
              key: const Key('table-add'),
              onPressed: () => _openForm(),
              icon: const Icon(Icons.add),
              label: Text(context.l10n.adminTablesAdd),
            ),
      bottomNavigationBar: _planView ? null : _selectionBar(),
      body: widget.floorPlanApi == null
          ? list
          : Column(
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: [
                // Hidden while selecting tables, whose hint takes the space.
                if (_selected == null) _viewSwitch(),
                Expanded(child: _planView ? _plan() : list),
              ],
            ),
    );
  }
}

class _TableFormDialog extends StatefulWidget {
  const _TableFormDialog({required this.api, this.table, required this.groups});

  final TablesApi api;
  final TableData? table;
  final List<TableGroupData> groups;

  @override
  State<_TableFormDialog> createState() => _TableFormDialogState();
}

class _TableFormDialogState extends State<_TableFormDialog> {
  late final _number = TextEditingController(text: widget.table?.number);
  late final _name = TextEditingController(text: widget.table?.name);
  late bool _active = widget.table?.active ?? true;
  late int? _groupId = widget.table?.groupId;
  Map<String, String> _fieldErrors = {};
  String? _error;
  bool _busy = false;

  bool get _isNew => widget.table == null;

  Future<void> _save() async {
    setState(() {
      _busy = true;
      _error = null;
      _fieldErrors = {};
    });
    final number = _number.text.trim();
    final name = _name.text.trim().isEmpty ? null : _name.text.trim();
    try {
      if (_isNew) {
        await widget.api.create(number: number, name: name, groupId: _groupId);
      } else {
        await widget.api.update(widget.table!.id,
            number: number, name: name, active: _active, groupId: _groupId);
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
      scrollable: true,
      title: Text(_isNew ? l10n.adminTablesAdd : l10n.adminTablesEdit(widget.table!.number)),
      content: SizedBox(
        width: 360,
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            TextField(
              key: const Key('table-number'),
              controller: _number,
              autofocus: true,
              textCapitalization: TextCapitalization.characters,
              inputFormatters: [LengthLimitingTextInputFormatter(10)],
              decoration: InputDecoration(
                  labelText: l10n.adminTablesNumber,
                  helperText: l10n.adminTablesNumberHelper,
                  errorText: _fieldErrors['number']),
            ),
            TextField(
              key: const Key('table-name'),
              controller: _name,
              inputFormatters: [LengthLimitingTextInputFormatter(60)],
              decoration: InputDecoration(
                  labelText: l10n.adminTablesNameOptional,
                  hintText: l10n.adminTablesNameHint,
                  errorText: _fieldErrors['name']),
            ),
            if (widget.groups.isNotEmpty)
              DropdownButtonFormField<int?>(
                key: const Key('table-group'),
                initialValue: _groupId,
                decoration: InputDecoration(
                    labelText: l10n.adminTablesGroup, errorText: _fieldErrors['groupId']),
                items: [
                  DropdownMenuItem(value: null, child: Text(l10n.adminTablesNoGroup)),
                  for (final g in widget.groups)
                    DropdownMenuItem(value: g.id, child: Text(g.name)),
                ],
                onChanged: (v) => setState(() => _groupId = v),
              ),
            if (!_isNew)
              SwitchListTile(
                key: const Key('table-active'),
                title: Text(l10n.adminTablesActive),
                subtitle: Text(l10n.adminTablesInactiveHint),
                value: _active,
                onChanged: (v) => setState(() => _active = v),
              ),
            if (_error != null) ...[
              const SizedBox(height: 8),
              Text(_error!,
                  style: TextStyle(color: Theme.of(context).colorScheme.error)),
            ],
          ],
        ),
      ),
      actions: [
        TextButton(
            onPressed: () => Navigator.pop(context, false),
            child: Text(l10n.commonCancel)),
        FilledButton(
            key: const Key('table-save'),
            onPressed: _busy ? null : _save,
            child: Text(l10n.commonSave)),
      ],
    );
  }
}

class _GroupFormDialog extends StatefulWidget {
  const _GroupFormDialog({required this.api, this.group});

  final TablesApi api;
  final TableGroupData? group;

  @override
  State<_GroupFormDialog> createState() => _GroupFormDialogState();
}

class _GroupFormDialogState extends State<_GroupFormDialog> {
  late final _name = TextEditingController(text: widget.group?.name);
  Map<String, String> _fieldErrors = {};
  String? _error;
  bool _busy = false;

  bool get _isNew => widget.group == null;

  Future<void> _save() async {
    setState(() {
      _busy = true;
      _error = null;
      _fieldErrors = {};
    });
    final name = _name.text.trim();
    try {
      if (_isNew) {
        await widget.api.createGroup(name);
      } else {
        await widget.api.renameGroup(widget.group!.id, name);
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
      title: Text(_isNew ? l10n.adminTablesAddGroup : l10n.adminTablesRenameGroup(widget.group!.name)),
      content: SizedBox(
        width: 360,
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            TextField(
              key: const Key('group-name'),
              controller: _name,
              autofocus: true,
              inputFormatters: [LengthLimitingTextInputFormatter(60)],
              decoration: InputDecoration(
                  labelText: l10n.adminTablesName,
                  hintText: l10n.adminTablesGroupNameHint,
                  errorText: _fieldErrors['name']),
              onSubmitted: (_) => _busy ? null : _save(),
            ),
            if (_error != null) ...[
              const SizedBox(height: 8),
              Text(_error!,
                  style: TextStyle(color: Theme.of(context).colorScheme.error)),
            ],
          ],
        ),
      ),
      actions: [
        TextButton(
            onPressed: () => Navigator.pop(context, false),
            child: Text(l10n.commonCancel)),
        FilledButton(
            key: const Key('group-save'),
            onPressed: _busy ? null : _save,
            child: Text(l10n.commonSave)),
      ],
    );
  }
}
