import 'package:flutter/material.dart';

import '../api/api_client.dart';
import '../invoices/invoices_screen.dart' show monthLabel;
import '../l10n/language.dart';
import '../orders/order_history_screen.dart' show formatDate, formatTime;
import '../ui/phone_theme.dart';
import 'inventory_api.dart';

/// The inventory for admins (spec inventory, "Inventory screen"; change
/// add-optional-inventory, design D6): all items by category with stock,
/// minimum, and the low mark, a "Low stock" filter, and per item tracking,
/// goods receipt, stock count, and the journal. List and detail are side by
/// side from 720 px, one after the other below.
class InventoryScreen extends StatefulWidget {
  const InventoryScreen({super.key, required this.api, this.now});

  final InventoryApi api;

  /// Today; tests pass a fixed date.
  final DateTime Function()? now;

  @override
  State<InventoryScreen> createState() => _InventoryScreenState();
}

class _InventoryScreenState extends State<InventoryScreen> {
  InventoryList? _list;
  String? _error;
  bool _lowOnly = false;
  int? _selectedId;

  @override
  void initState() {
    super.initState();
    _load();
  }

  Future<void> _load() async {
    try {
      final list = await widget.api.items();
      if (mounted) {
        setState(() {
          _list = list;
          _error = null;
        });
      }
    } on ApiError catch (e) {
      if (mounted) setState(() => _error = e.message);
    }
  }

  StockItem? get _selected {
    for (final c in _list?.categories ?? const <StockCategory>[]) {
      for (final i in c.items) {
        if (i.id == _selectedId) return i;
      }
    }
    return null;
  }

  void _openJournal({StockItem? item}) {
    Navigator.of(context).push(
      MaterialPageRoute<void>(
        builder: (_) => InventoryJournalScreen(api: widget.api, item: item, now: widget.now),
      ),
    );
  }

  Future<void> _open(StockItem item, bool wide) async {
    if (wide) {
      setState(() => _selectedId = item.id);
      return;
    }
    await Navigator.of(context).push(
      MaterialPageRoute<void>(
        builder: (_) => Scaffold(
          appBar: AppBar(title: Text(item.name)),
          body: _ItemDetail(
            key: const Key('inventory-detail'),
            api: widget.api,
            item: item,
            onChanged: _load,
            onJournal: () => _openJournal(item: item),
          ),
        ),
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    final l10n = context.l10n;
    final list = _list;
    if (_error != null) return Center(child: Text(_error!));
    if (list == null) return const Center(child: CircularProgressIndicator());
    return LayoutBuilder(
      builder: (context, constraints) {
        final wide = constraints.maxWidth >= phoneBreakpoint;
        final header = Padding(
          padding: const EdgeInsets.fromLTRB(16, 8, 16, 0),
          child: Wrap(
            spacing: 8,
            runSpacing: 4,
            crossAxisAlignment: WrapCrossAlignment.center,
            children: [
              Text(
                l10n.inventoryLowCount(list.lowCount),
                key: const Key('inventory-low-count'),
                style: TextStyle(
                  color: list.lowCount > 0 ? Theme.of(context).colorScheme.error : null,
                ),
              ),
              FilterChip(
                key: const Key('inventory-filter-low'),
                label: Text(l10n.inventoryFilterLow),
                selected: _lowOnly,
                onSelected: (on) => setState(() => _lowOnly = on),
              ),
              TextButton.icon(
                key: const Key('inventory-journal'),
                onPressed: () => _openJournal(),
                icon: const Icon(Icons.history),
                label: Text(l10n.inventoryJournal),
              ),
            ],
          ),
        );
        final items = _ItemList(
          list: list,
          lowOnly: _lowOnly,
          selectedId: wide ? _selectedId : null,
          onTap: (item) => _open(item, wide),
          onRefresh: _load,
        );
        if (!wide) {
          return Column(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [header, Expanded(child: items)],
          );
        }
        final selected = _selected;
        return Row(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            SizedBox(
              width: 380,
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.stretch,
                children: [header, Expanded(child: items)],
              ),
            ),
            const VerticalDivider(width: 1),
            Expanded(
              child: selected == null
                  ? Center(child: Text(l10n.inventorySelectItem))
                  : _ItemDetail(
                      key: ValueKey('inventory-detail-${selected.id}'),
                      api: widget.api,
                      item: selected,
                      onChanged: _load,
                      onJournal: () => _openJournal(item: selected),
                    ),
            ),
          ],
        );
      },
    );
  }
}

/// "Stock 24 · minimum 6", "Stock 24", or "Not tracked", followed by
/// "· 3 reserved" while guest orders wait for payment.
String stockLine(AppLocalizations l10n, StockItem item) {
  if (!item.tracked) return l10n.inventoryNotTracked;
  final stock = item.minStock == null
      ? l10n.inventoryStock('${item.stock}')
      : l10n.inventoryStockMin('${item.stock}', '${item.minStock}');
  return item.reserved > 0 ? '$stock · ${l10n.inventoryReserved('${item.reserved}')}' : stock;
}

class _ItemList extends StatelessWidget {
  const _ItemList({
    required this.list,
    required this.lowOnly,
    required this.selectedId,
    required this.onTap,
    required this.onRefresh,
  });

  final InventoryList list;
  final bool lowOnly;
  final int? selectedId;
  final void Function(StockItem) onTap;
  final Future<void> Function() onRefresh;

  @override
  Widget build(BuildContext context) {
    final l10n = context.l10n;
    final categories = [
      for (final c in list.categories)
        (c, [for (final i in c.items) if (!lowOnly || i.low) i]),
    ].where((e) => e.$2.isNotEmpty).toList();
    if (categories.isEmpty) {
      return Center(child: Text(lowOnly ? l10n.inventoryNoLowItems : l10n.inventoryEmpty));
    }
    return RefreshIndicator(
      onRefresh: onRefresh,
      child: ListView(
        key: const Key('inventory-list'),
        children: [
          for (final (category, items) in categories) ...[
            Padding(
              padding: const EdgeInsets.fromLTRB(16, 16, 16, 4),
              child: Text(category.name, style: Theme.of(context).textTheme.titleSmall),
            ),
            for (final item in items)
              ListTile(
                key: Key('inventory-item-${item.id}'),
                selected: item.id == selectedId,
                title: Text(item.name),
                subtitle: Text(stockLine(l10n, item)),
                trailing: item.low ? _LowMark(key: Key('inventory-low-${item.id}')) : null,
                onTap: () => onTap(item),
              ),
          ],
        ],
      ),
    );
  }
}

class _LowMark extends StatelessWidget {
  const _LowMark({super.key});

  @override
  Widget build(BuildContext context) {
    final scheme = Theme.of(context).colorScheme;
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 2),
      decoration: BoxDecoration(
        color: scheme.errorContainer,
        borderRadius: BorderRadius.circular(8),
      ),
      child: Text(context.l10n.inventoryLow, style: TextStyle(color: scheme.onErrorContainer)),
    );
  }
}

/// Stock and actions of one item. Keeps its own copy of [item] so it shows
/// the result of an action at once, also on a pushed page.
class _ItemDetail extends StatefulWidget {
  const _ItemDetail({
    super.key,
    required this.api,
    required this.item,
    required this.onChanged,
    required this.onJournal,
  });

  final InventoryApi api;
  final StockItem item;
  final Future<void> Function() onChanged;
  final VoidCallback onJournal;

  @override
  State<_ItemDetail> createState() => _ItemDetailState();
}

class _ItemDetailState extends State<_ItemDetail> {
  late StockItem _item = widget.item;

  @override
  void didUpdateWidget(_ItemDetail old) {
    super.didUpdateWidget(old);
    if (old.item != widget.item) _item = widget.item;
  }

  Future<void> _run(Future<StockItem?> Function() action) async {
    final updated = await action();
    if (updated == null || !mounted) return;
    setState(() => _item = updated);
    await widget.onChanged();
  }

  Future<StockItem?> _track() => showStockDialog(
    context,
    key: const Key('tracking-dialog'),
    title: context.l10n.inventoryTrack,
    fields: [
      StockField.number('stock', context.l10n.inventoryStartStock, min: 0, required: true),
      StockField.number('minStock', context.l10n.inventoryMinOptional, min: 0),
    ],
    save: (v) => widget.api.track(_item.id, stock: v.number('stock'), minStock: v.number('minStock')),
  );

  Future<StockItem?> _editMin() => showStockDialog(
    context,
    key: const Key('min-dialog'),
    title: context.l10n.inventoryEditMin,
    fields: [
      StockField.number(
        'minStock',
        context.l10n.inventoryMinOptional,
        min: 0,
        initial: _item.minStock?.toString(),
      ),
    ],
    save: (v) => widget.api.track(_item.id, minStock: v.number('minStock')),
  );

  Future<StockItem?> _receipt() => showStockDialog(
    context,
    key: const Key('receipt-dialog'),
    title: context.l10n.inventoryReceipt,
    fields: [
      StockField.number('qty', context.l10n.inventoryQty, min: 1, required: true),
      StockField.text('note', context.l10n.inventoryNoteOptional),
    ],
    save: (v) => widget.api.receipt(_item.id, v.number('qty')!, note: v.text('note')),
  );

  Future<StockItem?> _count() => showStockDialog(
    context,
    key: const Key('count-dialog'),
    title: context.l10n.inventoryCount,
    fields: [
      StockField.number(
        'stock',
        context.l10n.inventoryCounted,
        min: 0,
        required: true,
        initial: _item.stock?.toString(),
      ),
      StockField.text('reason', context.l10n.inventoryReason, required: true),
    ],
    save: (v) => widget.api.count(_item.id, v.number('stock')!, v.text('reason')!),
  );

  Future<StockItem?> _untrack() async {
    final l10n = context.l10n;
    final ok = await showDialog<bool>(
      context: context,
      builder: (context) => AlertDialog(
        title: Text(l10n.inventoryUntrackTitle(_item.name)),
        content: Text(l10n.inventoryUntrackMessage),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(context, false),
            child: Text(l10n.commonCancel),
          ),
          FilledButton(
            key: const Key('untrack-confirm'),
            onPressed: () => Navigator.pop(context, true),
            child: Text(l10n.inventoryUntrack),
          ),
        ],
      ),
    );
    if (ok != true) return null;
    try {
      return await widget.api.untrack(_item.id);
    } on ApiError catch (e) {
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(SnackBar(content: Text(e.message)));
      }
      return null;
    }
  }

  @override
  Widget build(BuildContext context) {
    final l10n = context.l10n;
    final text = Theme.of(context).textTheme;
    final item = _item;
    return ListView(
      padding: const EdgeInsets.all(16),
      children: [
        Text(item.name, style: text.titleLarge),
        const SizedBox(height: 4),
        Row(
          children: [
            Flexible(child: Text(stockLine(l10n, item), key: const Key('inventory-detail-stock'))),
            if (item.low) ...[const SizedBox(width: 8), const _LowMark()],
          ],
        ),
        const SizedBox(height: 16),
        Wrap(
          spacing: 8,
          runSpacing: 8,
          children: item.tracked
              ? [
                  FilledButton.icon(
                    key: const Key('inventory-receipt'),
                    onPressed: () => _run(_receipt),
                    icon: const Icon(Icons.add_box),
                    label: Text(l10n.inventoryReceipt),
                  ),
                  FilledButton.tonalIcon(
                    key: const Key('inventory-count'),
                    onPressed: () => _run(_count),
                    icon: const Icon(Icons.fact_check),
                    label: Text(l10n.inventoryCount),
                  ),
                  OutlinedButton.icon(
                    key: const Key('inventory-min'),
                    onPressed: () => _run(_editMin),
                    icon: const Icon(Icons.low_priority),
                    label: Text(l10n.inventoryEditMin),
                  ),
                  OutlinedButton.icon(
                    key: const Key('inventory-item-journal'),
                    onPressed: widget.onJournal,
                    icon: const Icon(Icons.history),
                    label: Text(l10n.inventoryJournal),
                  ),
                  TextButton.icon(
                    key: const Key('inventory-untrack'),
                    onPressed: () => _run(_untrack),
                    icon: const Icon(Icons.block),
                    label: Text(l10n.inventoryUntrack),
                  ),
                ]
              : [
                  FilledButton.icon(
                    key: const Key('inventory-track'),
                    onPressed: () => _run(_track),
                    icon: const Icon(Icons.inventory),
                    label: Text(l10n.inventoryTrack),
                  ),
                  OutlinedButton.icon(
                    key: const Key('inventory-item-journal'),
                    onPressed: widget.onJournal,
                    icon: const Icon(Icons.history),
                    label: Text(l10n.inventoryJournal),
                  ),
                ],
        ),
      ],
    );
  }
}

/// A field of [showStockDialog]: whole pieces from [min] to 99 999, or a text
/// of at most 140 characters.
class StockField {
  const StockField.number(this.name, this.label, {this.min = 0, this.required = false, this.initial})
    : isNumber = true;

  const StockField.text(this.name, this.label, {this.required = false})
    : isNumber = false,
      min = 0,
      initial = null;

  final String name;
  final String label;
  final bool isNumber;
  final int min;
  final bool required;
  final String? initial;
}

/// The entered values of a [showStockDialog], already checked.
class StockValues {
  StockValues(this._values);

  final Map<String, String> _values;

  int? number(String name) {
    final v = _values[name]?.trim() ?? '';
    return v.isEmpty ? null : int.parse(v);
  }

  String? text(String name) {
    final v = _values[name]?.trim() ?? '';
    return v.isEmpty ? null : v;
  }
}

/// A dialog that checks [fields] on the device, then calls [save]; server
/// field errors are shown under their fields and keep the dialog open.
/// Returns what [save] returned, or null when cancelled.
Future<StockItem?> showStockDialog(
  BuildContext context, {
  required Key key,
  required String title,
  required List<StockField> fields,
  required Future<StockItem> Function(StockValues values) save,
}) => showDialog<StockItem>(
  context: context,
  builder: (_) => _StockDialog(key: key, title: title, fields: fields, save: save),
);

class _StockDialog extends StatefulWidget {
  const _StockDialog({super.key, required this.title, required this.fields, required this.save});

  final String title;
  final List<StockField> fields;
  final Future<StockItem> Function(StockValues values) save;

  @override
  State<_StockDialog> createState() => _StockDialogState();
}

class _StockDialogState extends State<_StockDialog> {
  late final Map<String, TextEditingController> _controllers = {
    for (final f in widget.fields) f.name: TextEditingController(text: f.initial ?? ''),
  };
  Map<String, String> _errors = const {};
  String? _message;
  bool _busy = false;

  @override
  void dispose() {
    for (final c in _controllers.values) {
      c.dispose();
    }
    super.dispose();
  }

  String? _check(StockField f) {
    final l10n = context.l10n;
    final v = _controllers[f.name]!.text.trim();
    if (v.isEmpty) {
      if (!f.required) return null;
      return f.isNumber ? l10n.inventoryWholeNumber('${f.min}') : l10n.inventoryReasonRequired;
    }
    if (f.isNumber) {
      final n = RegExp(r'^\d+$').hasMatch(v) ? int.tryParse(v) : null;
      if (n == null || n < f.min || n > 99999) return l10n.inventoryWholeNumber('${f.min}');
    }
    // Texts are limited to 140 characters by the field itself.
    return null;
  }

  Future<void> _save() async {
    final errors = {
      for (final f in widget.fields)
        if (_check(f) case final String e) f.name: e,
    };
    setState(() {
      _errors = errors;
      _message = null;
    });
    if (errors.isNotEmpty) return;
    setState(() => _busy = true);
    try {
      final saved = await widget.save(
        StockValues({for (final e in _controllers.entries) e.key: e.value.text}),
      );
      if (mounted) Navigator.pop(context, saved);
    } on ApiError catch (e) {
      if (!mounted) return;
      setState(() {
        _busy = false;
        _errors = {
          for (final f in widget.fields)
            if (e.fieldErrors[f.name] case final String m) f.name: m,
        };
        _message = _errors.isEmpty ? e.message : null;
      });
    }
  }

  @override
  Widget build(BuildContext context) {
    final l10n = context.l10n;
    final narrow = isPhone(context);
    return AlertDialog(
      insetPadding: narrow
          ? const EdgeInsets.symmetric(horizontal: 12, vertical: 24)
          : const EdgeInsets.symmetric(horizontal: 40, vertical: 24),
      title: Text(widget.title),
      content: SizedBox(
        width: 360,
        child: SingleChildScrollView(
          child: Column(
            mainAxisSize: MainAxisSize.min,
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              for (final (i, f) in widget.fields.indexed)
                Padding(
                  padding: const EdgeInsets.only(bottom: 12),
                  child: TextField(
                    key: Key('${(widget.key as ValueKey<String>).value}-${f.name}'),
                    controller: _controllers[f.name],
                    autofocus: i == 0,
                    keyboardType: f.isNumber ? TextInputType.number : TextInputType.text,
                    maxLength: f.isNumber ? null : 140,
                    decoration: InputDecoration(labelText: f.label, errorText: _errors[f.name]),
                    onSubmitted: (_) => _save(),
                  ),
                ),
              if (_message != null)
                Text(_message!, style: TextStyle(color: Theme.of(context).colorScheme.error)),
            ],
          ),
        ),
      ),
      actions: [
        TextButton(
          onPressed: _busy ? null : () => Navigator.pop(context),
          child: Text(l10n.commonCancel),
        ),
        FilledButton(
          key: Key('${(widget.key as ValueKey<String>).value}-save'),
          onPressed: _busy ? null : _save,
          child: Text(l10n.commonSave),
        ),
      ],
    );
  }
}

/// The journal of one item or of all items for a month or a date range, with
/// the Excel export of the period for all items (spec inventory, "Movement
/// journal" and "Inventory Excel export").
class InventoryJournalScreen extends StatefulWidget {
  const InventoryJournalScreen({super.key, required this.api, this.item, this.now});

  final InventoryApi api;

  /// The item, or null for all items.
  final StockItem? item;

  final DateTime Function()? now;

  @override
  State<InventoryJournalScreen> createState() => _InventoryJournalScreenState();
}

class _InventoryJournalScreenState extends State<InventoryJournalScreen> {
  late DateTime _from;
  late DateTime _to;
  bool _monthMode = true;
  List<StockMovement>? _movements;
  String? _error;
  bool _downloading = false;

  @override
  void initState() {
    super.initState();
    final now = (widget.now ?? DateTime.now)();
    _setMonth(DateTime(now.year, now.month));
    _load();
  }

  void _setMonth(DateTime month) {
    _from = DateTime(month.year, month.month);
    _to = DateTime(month.year, month.month + 1, 0);
    _monthMode = true;
  }

  Future<void> _load() async {
    setState(() => _movements = null);
    try {
      final m = await widget.api.movements(_from, _to, itemId: widget.item?.id);
      if (mounted) {
        setState(() {
          _movements = m;
          _error = null;
        });
      }
    } on ApiError catch (e) {
      if (mounted) setState(() => _error = e.message);
    }
  }

  void _shift(int months) {
    setState(() => _setMonth(DateTime(_from.year, _from.month + months)));
    _load();
  }

  Future<void> _pickRange() async {
    final range = await showDateRangePicker(
      context: context,
      firstDate: DateTime(2020),
      lastDate: DateTime(2100),
      initialDateRange: DateTimeRange(start: _from, end: _to),
    );
    if (range == null) return;
    setState(() {
      _from = range.start;
      _to = range.end;
      _monthMode = false;
    });
    await _load();
  }

  Future<void> _excel() async {
    setState(() => _downloading = true);
    try {
      final name = await widget.api.downloadExcel(_from, _to);
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(SnackBar(content: Text(context.l10n.reportSaved(name))));
      }
    } on ApiError catch (e) {
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(SnackBar(content: Text(e.message)));
      }
    } finally {
      if (mounted) setState(() => _downloading = false);
    }
  }

  static String _kind(AppLocalizations l10n, MovementKind kind) => switch (kind) {
    MovementKind.start => l10n.inventoryKindStart,
    MovementKind.receipt => l10n.inventoryKindReceipt,
    MovementKind.count => l10n.inventoryKindCount,
    MovementKind.sale => l10n.inventoryKindSale,
    MovementKind.cancel => l10n.inventoryKindCancel,
  };

  @override
  Widget build(BuildContext context) {
    final l10n = context.l10n;
    final item = widget.item;
    final movements = _movements;
    return Scaffold(
      appBar: AppBar(
        title: Text(item == null ? l10n.inventoryJournalAll : l10n.inventoryJournalOf(item.name)),
      ),
      body: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          Padding(
            padding: const EdgeInsets.fromLTRB(8, 8, 16, 0),
            child: Wrap(
              crossAxisAlignment: WrapCrossAlignment.center,
              spacing: 4,
              children: [
                IconButton(
                  key: const Key('journal-prev'),
                  tooltip: l10n.reportPrevMonth,
                  icon: const Icon(Icons.chevron_left),
                  onPressed: () => _shift(-1),
                ),
                Text(
                  _monthMode ? monthLabel(_from, l10n) : '${formatDate(_from)} – ${formatDate(_to)}',
                  key: const Key('journal-period'),
                ),
                IconButton(
                  key: const Key('journal-next'),
                  tooltip: l10n.reportNextMonth,
                  icon: const Icon(Icons.chevron_right),
                  onPressed: () => _shift(1),
                ),
                TextButton.icon(
                  key: const Key('journal-range'),
                  onPressed: _pickRange,
                  icon: const Icon(Icons.date_range),
                  label: Text(l10n.reportDateRange),
                ),
                if (item == null)
                  FilledButton.tonalIcon(
                    key: const Key('inventory-excel'),
                    onPressed: _downloading ? null : _excel,
                    icon: const Icon(Icons.table_view),
                    label: Text(l10n.reportExcel),
                  ),
              ],
            ),
          ),
          if (_error != null)
            Expanded(child: Center(child: Text(_error!)))
          else if (movements == null)
            const Expanded(child: Center(child: CircularProgressIndicator()))
          else if (movements.isEmpty)
            Expanded(child: Center(child: Text(l10n.inventoryNoMovements)))
          else
            Expanded(
              child: ListView(
                key: const Key('journal-list'),
                children: [
                  for (final m in movements)
                    ListTile(
                      key: Key('journal-${m.id}'),
                      title: Text(item == null ? '${m.itemName} · ${_kind(l10n, m.kind)}' : _kind(l10n, m.kind)),
                      subtitle: Text(
                        [
                          '${formatDate(m.createdAt)} ${formatTime(m.createdAt)}',
                          // Sales of guest orders have no staff member (change self-ordering).
                          m.staffName.isEmpty ? l10n.inventoryGuestSale : m.staffName,
                          if (m.note != null) m.note!,
                          if (m.orderId != null) l10n.inventoryOrderRef('${m.orderId}'),
                        ].join(' · '),
                      ),
                      trailing: Text(
                        '${m.delta > 0 ? '+' : ''}${m.delta} → ${m.stockAfter}',
                        style: Theme.of(context).textTheme.titleSmall,
                      ),
                    ),
                ],
              ),
            ),
        ],
      ),
    );
  }
}
