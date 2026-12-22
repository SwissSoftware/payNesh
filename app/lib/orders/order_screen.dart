import 'package:flutter/material.dart';
import 'package:flutter/services.dart';

import '../admin/tables_api.dart';
import '../api/api_client.dart';
import '../customers/customer_api.dart';
import '../customers/customer_models.dart';
import '../customers/customer_picker.dart';
import '../invoices/invoice_api.dart';
import '../l10n/language.dart';
import '../settings/currency_scope.dart';
import '../menu/menu_api.dart';
import '../menu/menu_browser.dart';
import '../menu/menu_models.dart';
import '../ui/phone_theme.dart';
import 'draft_store.dart';
import 'order_api.dart';
import 'order_models.dart';
import 'polling.dart';
import 'table_group_prefs.dart';
import 'table_picker_widgets.dart';
import 'text_dialog.dart';

final _tableLabel = RegExp(r'^[A-Za-z0-9]{1,10}$');

/// Taking an order: pick or type the table, tap menu tiles to build the order on
/// this device, adjust quantities and notes, and send it in one go. After a
/// successful send the screen is empty again; the order is in the history.
///
/// The order target follows the features (spec order-taking): a table while
/// [tables] is on; a customer while [customerApi] is set (customers on),
/// required when there are no tables and optional otherwise; neither for a
/// counter sale. With [invoiceApi] set (invoices on) and a customer, the main
/// button sends the order and issues its invoice in two steps, each with its
/// own idempotency key (spec invoicing, "Confirm and invoice in one step").
///
/// The orders being built live in [drafts], one per table, so they survive
/// switching sections and tables during the login (change
/// open-orders-per-table, design D1).
///
/// The chosen table is shown in one line; the table picker (group tabs,
/// favorite star, entry field, chips) opens in a bottom sheet from that line,
/// so the menu keeps the space (change add-table-groups, design D9). With
/// table groups, tabs filter the chips by group; the picker opens on the
/// waiter's favorite group from [groupPrefs] (design D5). A typed table is
/// still matched against all tables.
class OrderScreen extends StatefulWidget {
  const OrderScreen({
    super.key,
    required this.orderApi,
    required this.menuApi,
    required this.tablesApi,
    required this.drafts,
    this.tables = true,
    this.groupPrefs,
    this.customerApi,
    this.invoiceApi,
    this.sendTerm = 'Send',
  });

  final OrderApi orderApi;
  final MenuApi menuApi;
  final TablesApi tablesApi;

  /// The open orders of this login, per table.
  final DraftStore drafts;

  /// Whether orders belong to a table (feature `tables`).
  final bool tables;

  /// The logged-in user's favorite table group on this device.
  final TableGroupPrefs? groupPrefs;
  final CustomerApi? customerApi;
  final InvoiceApi? invoiceApi;

  /// The configured term for sending an order, e.g. "Send" or "Confirm".
  final String sendTerm;

  @override
  State<OrderScreen> createState() => _OrderScreenState();
}

class _OrderScreenState extends State<OrderScreen> with Polling {
  /// The picker's entry field only; the chosen table is in [_store].
  final _table = TextEditingController();

  DraftStore get _store => widget.drafts;
  OrderDraft get _draft => _store.current;
  List<DraftLine> get _lines => _draft.lines;

  /// Bumped on every state change, so an open table picker sheet shows the
  /// current tables, groups, and favorite (design D9).
  final _changes = ValueNotifier(0);
  bool _pickerOpen = false;

  /// The open picker sheet, closed when this screen goes away (for example
  /// when the session ends while the picker is open).
  Route<void>? _pickerRoute;

  /// Phone layout: the lines list can be shorter than the draft, so a newly
  /// added line is scrolled into view.
  final _linesScroll = ScrollController();
  List<MenuCategoryData>? _menu;

  /// Pieces left per item after a send was rejected for lack of stock; the
  /// affected lines show them until the next send (change
  /// add-optional-inventory, design D6).
  Map<int, int> _stockLeft = const {};
  List<TableData> _tables = const [];
  List<TableGroupData> _groups = const [];

  /// The selected group tab; null is "All". Screen state only: sending does
  /// not change it (design D5).
  int? _selectedGroupId;
  int? _favoriteGroupId;
  bool _favoriteLoaded = false;
  bool _tablesLoaded = false;
  String? _error;
  String? _tableError;

  /// Why the last send failed. Shown next to the send button rather than in a
  /// snack bar, which would cover the button needed to try again.
  String? _sendError;
  bool _offline = false;
  bool _sending = false;

  bool get _withCustomers => widget.customerApi != null;

  /// Without tables every order needs a customer while customers are on.
  bool get _customerRequired => _withCustomers && !widget.tables;

  /// Whether the main button also issues the invoice.
  /// Whether the main button also issues the invoice: with a customer (or where one is required). Without
  /// customer, invoicing is the secondary action (change invoices-without-customer, design D6).
  bool get _invoiceOnSend =>
      widget.invoiceApi != null && (_customerRequired || _customer != null);

  bool get _invoicing => widget.invoiceApi != null;

  /// The customer of the order being built, while customers are on.
  CustomerData? get _customer => _draft.customer;
  String? _customerError;

  @override
  void initState() {
    super.initState();
    _table.text = _store.currentKey ?? '';
    _store.addListener(_draftsChanged);
    poll();
    _loadFavorite();
  }

  void _draftsChanged() {
    if (mounted) setState(() {});
  }

  /// A new screen (app start or login) opens on the stored favorite.
  Future<void> _loadFavorite() async {
    int? favorite;
    try {
      favorite = await widget.groupPrefs?.loadFavorite();
    } on Exception {
      favorite = null;
    }
    if (!mounted) return;
    setState(() {
      _favoriteGroupId = favorite;
      _selectedGroupId = favorite;
      _favoriteLoaded = true;
      _dropHiddenGroup();
    });
  }

  /// Groups with at least one active table, in admin order; only these get a tab.
  List<TableGroupData> get _shownGroups => [
    for (final g in _groups)
      if (_tables.any((t) => t.groupId == g.id)) g,
  ];

  /// Falls back to "All" when the selected group is no longer shown. The
  /// stored favorite stays, so it applies again if the group comes back.
  void _dropHiddenGroup() {
    if (!_favoriteLoaded || !_tablesLoaded) return;
    final selected = _selectedGroupId;
    if (selected != null && !_shownGroups.any((g) => g.id == selected)) {
      _selectedGroupId = null;
    }
  }

  /// The tab the picker opens on: the group of a chosen table outside the
  /// favorite ("All" for one without group), otherwise the favorite ("All"
  /// without one). Change favorite-table-group-default, design D1, D2.
  int? _openingGroup() {
    final chosen = _store.currentKey;
    for (final t in _tables) {
      if (t.number == chosen && t.groupId != _favoriteGroupId) return t.groupId;
    }
    return _favoriteGroupId;
  }

  void _selectGroup(int? groupId) => setState(() => _selectedGroupId = groupId);

  /// Saves [groupId] as favorite and selects it, without touching the draft.
  void _setFavorite(int groupId) {
    setState(() {
      _favoriteGroupId = groupId;
      _selectedGroupId = groupId;
    });
    widget.groupPrefs?.saveFavorite(groupId);
  }

  /// The open table picker shows the polled tables (design D9).
  @override
  bool get pollWhileCovered => _pickerOpen;

  @override
  void setState(VoidCallback fn) {
    super.setState(fn);
    _changes.value++;
  }

  @override
  void dispose() {
    final route = _pickerRoute;
    if (route != null && route.isActive) {
      // The tree is locked during dispose; close the sheet right after.
      WidgetsBinding.instance.addPostFrameCallback((_) {
        if (route.isActive) route.navigator?.removeRoute(route);
      });
    }
    _store.removeListener(_draftsChanged);
    _changes.dispose();
    _table.dispose();
    _linesScroll.dispose();
    super.dispose();
  }

  /// Keeps the menu and the tables current and notices when the server is
  /// unreachable.
  @override
  Future<void> poll() async {
    try {
      final menu = await widget.menuApi.load();
      // No table list while tables are off (spec business-features).
      final tables = widget.tables
          ? await widget.tablesApi.active()
          : const <TableData>[];
      final groups = widget.tables
          ? await widget.tablesApi.groups()
          : const <TableGroupData>[];
      if (mounted) {
        setState(() {
          _menu = menu;
          _tables = tables;
          _groups = groups;
          _tablesLoaded = true;
          _dropHiddenGroup();
          _offline = false;
          _error = null;
        });
      }
    } on ApiError catch (e) {
      if (!mounted) return;
      setState(() {
        _offline = e.isConnectionError;
        if (!e.isConnectionError || _menu == null) _error = e.message;
      });
    }
  }

  /// Applies a change to the draft. Any change means a Order for the
  /// server, so it needs a new idempotency key.
  void _edit(VoidCallback change) {
    // The confirmation of the previous order would cover the send button.
    ScaffoldMessenger.of(context).hideCurrentSnackBar();
    setState(() {
      change();
      _draft.sendKey = null;
      _sendError = null;
    });
    _store.changed();
  }

  void _addItem(MenuItemData item) {
    _edit(() {
      // Tapping a tile again raises the quantity of its line, unless that line
      // has a note (then it is a different request from the guest).
      final existing = _lines.where(
        (l) => l.item.id == item.id && l.note == null && l.qty < 99,
      );
      if (existing.isEmpty) {
        _lines.add(DraftLine(item));
        WidgetsBinding.instance.addPostFrameCallback((_) {
          if (_linesScroll.hasClients) {
            _linesScroll.jumpTo(_linesScroll.position.maxScrollExtent);
          }
        });
      } else {
        existing.first.qty++;
      }
    });
  }

  /// Chooses the table [label] (design D2). Asks whether to take the lines
  /// along or leave them when the chosen table's order has lines; dismissing
  /// the question changes nothing. Lines without a table go along without a
  /// question.
  Future<void> _switchTo(String label) async {
    final target = DraftStore.keyOf(label);
    final from = _store.currentKey;
    if (target == null || target == from) {
      setState(() => _tableError = null);
      return;
    }
    var takeAlong = true;
    if (from != null && _lines.isNotEmpty) {
      final choice = await showDialog<bool>(
        context: context,
        builder: (context) =>
            _SwitchTableDialog(from: from, to: target, count: _draft.itemCount),
      );
      if (choice == null || !mounted) return;
      takeAlong = choice;
    }
    ScaffoldMessenger.of(context).hideCurrentSnackBar();
    setState(() {
      _tableError = null;
      _sendError = null;
    });
    if (takeAlong) {
      _store.takeAlongTo(target);
    } else {
      _store.switchTo(target);
    }
    _table.text = _store.currentKey ?? '';
  }

  /// Opens the table picker sheet. Picking a chip or confirming a typed label
  /// closes it; all state stays in this screen (design D9).
  Future<void> _openPicker() async {
    if (_pickerOpen || !mounted) return;
    _pickerOpen = true;
    // Typing does not choose a table until confirmed; start from the chosen one.
    _table.text = _store.currentKey ?? '';
    // A tab selected earlier does not carry over to the next opening.
    setState(() {
      _selectedGroupId = _openingGroup();
      _dropHiddenGroup();
    });
    await showModalBottomSheet<void>(
      context: context,
      isScrollControlled: true,
      showDragHandle: true,
      useSafeArea: true,
      constraints: BoxConstraints(
        maxHeight: MediaQuery.sizeOf(context).height * 0.8,
      ),
      builder: (sheetContext) => ValueListenableBuilder(
        valueListenable: _changes,
        builder: (context, _, _) {
          // This screen is gone; the sheet is being closed (see dispose).
          if (!mounted) return const SizedBox.shrink();
          _pickerRoute = ModalRoute.of(sheetContext);
          void close() => Navigator.of(sheetContext).pop();
          final groups = _shownGroups;
          final selectedGroup = groups.any((g) => g.id == _selectedGroupId)
              ? _selectedGroupId
              : null;
          return SafeArea(
            top: false,
            left: false,
            right: false,
            child: _TableSheet(
              table: _table,
              openTables: _store.openTables,
              tableError: _tableError,
              enabled: !_sending,
              tables: selectedGroup == null
                  ? _tables
                  : [
                      for (final t in _tables)
                        if (t.groupId == selectedGroup) t,
                    ],
              groups: groups,
              selectedGroupId: selectedGroup,
              favoriteGroupId: _favoriteGroupId,
              onSelectGroup: _selectGroup,
              onFavoriteGroup: _setFavorite,
              onPick: (t) {
                close();
                _switchTo(t.number);
              },
              onSubmitted: () {
                final label = _table.text.trim();
                if (_tableLabel.hasMatch(label)) {
                  setState(() => _tableError = null);
                  close();
                  _switchTo(label);
                } else {
                  setState(() => _tableError = context.l10n.orderTableInvalid);
                }
              },
            ),
          );
        },
      ),
    );
    _pickerOpen = false;
    _pickerRoute = null;
  }

  Future<void> _editNote(DraftLine line) async {
    final note = await showDialog<String>(
      context: context,
      builder: (_) => TextDialog(
        title: context.l10n.orderNoteTitle(line.item.name),
        label: context.l10n.orderNote,
        initial: line.note,
        action: context.l10n.commonSave,
      ),
    );
    if (note == null) return;
    _edit(() => line.note = note.isEmpty ? null : note);
  }

  Future<void> _pickCustomer() async {
    final picked = await showDialog<CustomerData>(
      context: context,
      builder: (_) => CustomerPickerDialog(api: widget.customerApi!),
    );
    if (picked == null) return;
    _edit(() {
      _draft.customer = picked;
      _customerError = null;
    });
  }

  /// Sends the order and, with [invoice], issues its invoice. If the order is
  /// sent but the invoice fails, the order stays sent and the reason is shown;
  /// the invoice can be issued later from the history.
  Future<void> _send({required bool invoice}) async {
    // The draft being sent; the UI is disabled while sending (design D3).
    final draft = _draft;
    final table = _store.currentKey ?? '';
    final customer = draft.customer;
    var valid = true;
    if (widget.tables && !_tableLabel.hasMatch(table)) {
      setState(
        () => _tableError = table.isEmpty
            ? context.l10n.orderChooseATable
            : context.l10n.orderTableInvalid,
      );
      valid = false;
      _openPicker();
    }
    if (_customerRequired && customer == null) {
      setState(() => _customerError = context.l10n.orderChooseACustomer);
      valid = false;
    }
    if (!valid) return;
    setState(() {
      _tableError = null;
      _customerError = null;
      _sendError = null;
      _stockLeft = const {};
      _sending = true;
    });
    final key = draft.sendKey ??= newIdempotencyKey();
    try {
      final order = await widget.orderApi.send(
        List.of(draft.lines),
        key,
        tableLabel: widget.tables ? table : null,
        customerId: customer?.id,
      );
      if (!mounted) return;
      // Only the sent table's order is cleared; other open orders stay.
      _store.clearSent(draft);
      _table.clear();
      setState(() => _offline = false);
      final l10n = context.l10n;
      final what = order.tableLabel != null
          ? l10n.orderForTable(order.tableLabel!)
          : customer != null
          ? l10n.orderForCustomer(customer.name)
          : l10n.orderPlain;
      final term = _termKey(widget.sendTerm);
      if (!invoice) {
        _message(l10n.orderSentMessage(what, term));
        return;
      }
      try {
        final issued = await widget.invoiceApi!.issue(
          order.id,
          newIdempotencyKey(),
        );
        if (!mounted) return;
        final receipt = issued.receipt;
        _message(
          issued.receipts.isEmpty
              ? l10n.orderInvoiceIssuedNoReceiptPrinter(issued.number)
              : issued.noReceiptPrinted
              ? l10n.orderInvoiceIssuedNoReceipt(
                  issued.number,
                  '${receipt?.error}',
                )
              : l10n.orderInvoiceIssued(issued.number),
        );
      } on ApiError catch (e) {
        if (!mounted) return;
        setState(() {
          _sendError = l10n.orderSentInvoiceFailed(what, term, e.message);
        });
      }
    } on ApiError catch (e) {
      if (!mounted) return;
      // Not enough stock: the draft stays, the lines show what is left, and
      // the refreshed menu marks sold-out items (spec inventory, "Waiter
      // adjusts the order").
      final shortages = e.details['insufficientStock'] as List?;
      if (shortages != null) {
        setState(() {
          _stockLeft = {
            for (final s in shortages.cast<Map<String, dynamic>>())
              s['menuItemId'] as int: s['available'] as int,
          };
        });
        await poll();
      }
      final inactive = (e.details['inactiveMenuItemIds'] as List?)?.cast<int>();
      if (inactive != null) {
        _edit(
          () => draft.lines.removeWhere((l) => inactive.contains(l.item.id)),
        );
        await poll();
      }
      setState(() {
        if (e.isConnectionError) _offline = true;
        if (e.details['inactiveCustomerId'] != null) {
          draft.customer = null;
          _customerError = e.message;
        } else if (e.fieldErrors['customerId'] != null) {
          _customerError = e.fieldErrors['customerId'];
        } else if (e.fieldErrors['tableLabel'] != null) {
          _tableError = e.fieldErrors['tableLabel'];
        } else {
          // The answer may have been lost after the order arrived. The kept
          // idempotency key makes sending again safe (spec order-taking,
          // "Clear message when sending may have failed").
          _sendError = e.isConnectionError
              ? context.l10n.orderSendMaybeFailed
              : e.message;
        }
      });
    } finally {
      if (mounted) setState(() => _sending = false);
    }
  }

  /// The send term as the key of the ICU select in `orderSentMessage`
  /// ("Send" -> "sent", "Bestätigen" -> "bestätigt"; other terms read "done"):
  /// lower case, umlauts spelled out, only the letters a to z.
  static String _termKey(String term) => term
      .toLowerCase()
      .replaceAll('ä', 'ae')
      .replaceAll('ö', 'oe')
      .replaceAll('ü', 'ue')
      .replaceAll(RegExp('[éèê]'), 'e')
      .replaceAll(RegExp('[^a-z]'), '');

  void _message(String text) =>
      ScaffoldMessenger.of(context).showSnackBar(SnackBar(content: Text(text)));

  @override
  Widget build(BuildContext context) {
    final menu = _menu;
    final wide = !isPhone(context);

    Widget body;
    if (_error != null && menu == null) {
      body = Center(
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            Text(_error!),
            TextButton(
              onPressed: () {
                setState(() => _error = null);
                poll();
              },
              child: Text(context.l10n.commonRetry),
            ),
          ],
        ),
      );
    } else if (menu == null) {
      body = const Center(child: CircularProgressIndicator());
    } else {
      final browser = MenuBrowser(
        categories: menu,
        imageUrl: widget.menuApi.imageUrl,
        onItemTap: _sending ? null : _addItem,
        forOrdering: true,
      );
      Widget panel({double? maxLinesHeight}) => _DraftPanel(
        compact: !wide,
        expanded: _store.expanded,
        onExpanded: (value) => _store.expanded = value,
        maxLinesHeight: maxLinesHeight,
        linesScroll: _linesScroll,
        tableLine: widget.tables
            ? _TableLine(
                number: _store.currentKey ?? '',
                tables: _tables,
                groups: _groups,
                error: _tableError,
                onTap: _sending ? null : _openPicker,
              )
            : null,
        customer: _withCustomers
            ? _CustomerField(
                customer: _customer,
                required: _customerRequired,
                error: _customerError,
                onTap: _sending ? null : _pickCustomer,
                onClear: _customerRequired || _sending
                    ? null
                    : () => _edit(() => _draft.customer = null),
              )
            : null,
        // Phones, collapsed: the table chip and customer button in the bar
        // (change denser-order-product-grid, design D4).
        tableChip: widget.tables
            ? _TableChip(
                number: _store.currentKey ?? '',
                error: _tableError,
                onTap: _sending ? null : _openPicker,
              )
            : null,
        customerButton: _withCustomers
            ? _CustomerButton(
                customer: _customer,
                error: _customerError,
                onTap: _sending ? null : _pickCustomer,
              )
            : null,
        customerError: _customerError,
        sendTerm: widget.sendTerm,
        invoiceOnSend: _invoiceOnSend,
        // The other choice next to the main button: send only, or send and invoice.
        onSecondary: _invoicing ? () => _send(invoice: !_invoiceOnSend) : null,
        sendError: _sendError,
        stockLeft: _stockLeft,
        lines: _lines,
        offline: _offline,
        sending: _sending,
        onSend: () => _send(invoice: _invoiceOnSend),
        onQty: (line, qty) => _edit(() => line.qty = qty),
        onRemove: (line) => _edit(() => _lines.remove(line)),
        onNote: _editNote,
      );
      body = wide
          ? Row(
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: [
                Expanded(child: browser),
                const VerticalDivider(width: 1),
                SizedBox(width: 400, child: panel()),
              ],
            )
          // Phone: the menu gets the space the draft does not need. Collapsed,
          // the draft is one bar; expanded, the lines grow up to half the
          // height, then scroll (design D5).
          : LayoutBuilder(
              builder: (context, constraints) => Column(
                children: [
                  Expanded(child: browser),
                  const Divider(height: 1),
                  panel(maxLinesHeight: constraints.maxHeight * 0.5),
                ],
              ),
            );
    }

    return Column(
      children: [
        if (_offline) const NoConnectionBanner(),
        Expanded(child: body),
      ],
    );
  }
}

class _DraftPanel extends StatelessWidget {
  const _DraftPanel({
    required this.compact,
    this.expanded = true,
    this.onExpanded,
    this.maxLinesHeight,
    required this.linesScroll,
    this.tableLine,
    required this.sendError,
    this.stockLeft = const {},
    required this.lines,
    required this.offline,
    required this.sending,
    required this.onSend,
    required this.onQty,
    required this.onRemove,
    required this.onNote,
    required this.sendTerm,
    required this.invoiceOnSend,
    this.customer,
    this.tableChip,
    this.customerButton,
    this.customerError,
    this.onSecondary,
  });

  /// While tables are on: the chosen table, opening the picker on tap.
  final Widget? tableLine;

  /// While customers are on: picks the order's customer.
  final Widget? customer;

  /// Phone layout, collapsed: replace [tableLine] and [customer] in the
  /// summary bar (change denser-order-product-grid, design D4).
  final Widget? tableChip;
  final Widget? customerButton;

  /// Shown above the send button while collapsed, as the customer field that
  /// would show it is hidden (design D5).
  final String? customerError;

  /// The configured term for sending, e.g. "Send" or "Confirm".
  final String sendTerm;

  /// The main button also issues the invoice.
  final bool invoiceOnSend;

  /// While invoices are on: the other choice, "send only" when the main button
  /// invoices, otherwise "send and invoice".
  final VoidCallback? onSecondary;

  /// Phone layout: the panel only takes the height it needs.
  final bool compact;

  /// Phone layout: whether the lines are shown; collapsed, the panel is one
  /// summary bar (design D5).
  final bool expanded;
  final void Function(bool expanded)? onExpanded;

  /// Phone layout: the lines list scrolls beyond this height.
  final double? maxLinesHeight;
  final ScrollController linesScroll;
  final String? sendError;

  /// Pieces left per item id after a rejection for lack of stock.
  final Map<int, int> stockLeft;
  final List<DraftLine> lines;
  final bool offline;
  final bool sending;
  final VoidCallback onSend;
  final void Function(DraftLine line, int qty) onQty;
  final void Function(DraftLine line) onRemove;
  final void Function(DraftLine line) onNote;

  @override
  Widget build(BuildContext context) {
    final text = Theme.of(context).textTheme;
    final l10n = context.l10n;
    final currency = CurrencyScope.of(context);
    final total = lines.fold(0, (sum, l) => sum + l.totalRappen);
    final count = lines.fold(0, (sum, l) => sum + l.qty);
    final tiles = [
      for (final (i, line) in lines.indexed)
        _DraftLineTile(
          index: i,
          line: line,
          stockLeft: stockLeft[line.item.id],
          dense: compact,
          enabled: !sending,
          onQty: onQty,
          onRemove: onRemove,
          onNote: onNote,
        ),
    ];
    final collapsed = compact && !expanded;
    final leading = collapsed
        ? [?tableChip, ?customerButton]
        : const <Widget>[];
    final errorStyle = TextStyle(color: Theme.of(context).colorScheme.error);
    final summary = Row(
      children: [
        // The total stays whole; the count gives way on narrow phones.
        Flexible(
          child: Text(
            l10n.orderItemCount(count),
            key: const Key('order-count'),
            style: text.titleMedium,
            maxLines: 1,
            overflow: TextOverflow.ellipsis,
          ),
        ),
        Text(' · ', style: text.titleMedium),
        Text(
          '${formatAmount(total)} $currency',
          key: const Key('order-total'),
          style: text.titleMedium,
        ),
        const Spacer(),
        Icon(
          expanded ? Icons.expand_more : Icons.expand_less,
          semanticLabel: expanded ? l10n.orderHideLines : l10n.orderShowLines,
        ),
      ],
    );
    void toggle() => onExpanded!(!expanded);
    return Column(
      key: const Key('order-panel'),
      mainAxisSize: compact ? MainAxisSize.min : MainAxisSize.max,
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        if (customer != null && !collapsed)
          Padding(
            padding: const EdgeInsets.fromLTRB(16, 12, 16, 4),
            child: customer,
          ),
        if (tableLine != null && !collapsed)
          Padding(
            padding: const EdgeInsets.fromLTRB(8, 4, 8, 0),
            child: tableLine,
          ),
        if (!compact)
          Expanded(
            child: lines.isEmpty
                ? Center(child: Text(l10n.orderTapToAdd))
                : ListView(children: tiles),
          )
        else if (expanded && lines.isNotEmpty)
          ConstrainedBox(
            constraints: BoxConstraints(
              maxHeight: maxLinesHeight ?? double.infinity,
            ),
            child: ListView(
              key: const Key('draft-lines'),
              controller: linesScroll,
              shrinkWrap: true,
              children: tiles,
            ),
          ),
        const Divider(height: 1),
        if (sendError != null)
          Padding(
            padding: const EdgeInsets.fromLTRB(16, 12, 16, 0),
            child: Text(
              sendError!,
              key: const Key('send-error'),
              style: errorStyle,
            ),
          ),
        if (collapsed && customerError != null && customerButton != null)
          Padding(
            padding: const EdgeInsets.fromLTRB(16, 12, 16, 0),
            child: Text(
              customerError!,
              key: const Key('customer-error'),
              style: errorStyle,
            ),
          ),
        if (!compact)
          Padding(
            padding: const EdgeInsets.fromLTRB(16, 12, 16, 4),
            child: Row(
              children: [
                Text(l10n.orderTotal, style: text.titleMedium),
                const Spacer(),
                Text(
                  '${formatAmount(total)} $currency',
                  key: const Key('order-total'),
                  style: text.titleLarge,
                ),
              ],
            ),
          )
        else if (leading.isEmpty)
          // The summary bar: item count and total; a tap shows or hides the lines.
          InkWell(
            key: const Key('order-expand'),
            onTap: onExpanded == null ? null : toggle,
            child: Padding(
              padding: const EdgeInsets.fromLTRB(16, 8, 8, 0),
              child: summary,
            ),
          )
        else
          // Collapsed with the table chip and customer button first; only the
          // count, total, and icon toggle the lines, so a tap on the chip or
          // the button does not (design D4).
          Padding(
            padding: const EdgeInsets.fromLTRB(8, 4, 0, 0),
            child: Row(
              spacing: 4,
              children: [
                ...leading,
                Expanded(
                  child: InkWell(
                    key: const Key('order-expand'),
                    onTap: onExpanded == null ? null : toggle,
                    child: ConstrainedBox(
                      constraints: const BoxConstraints(minHeight: 48),
                      child: Padding(
                        padding: const EdgeInsets.fromLTRB(4, 0, 8, 0),
                        child: Row(
                          children: [
                            Expanded(
                              child: _FittedSummary(
                                count: l10n.orderItemCount(count),
                                total: '${formatAmount(total)} $currency',
                                style: text.titleMedium,
                              ),
                            ),
                            Icon(
                              expanded ? Icons.expand_more : Icons.expand_less,
                              semanticLabel: expanded
                                  ? l10n.orderHideLines
                                  : l10n.orderShowLines,
                            ),
                          ],
                        ),
                      ),
                    ),
                  ),
                ),
              ],
            ),
          ),
        Padding(
          padding: EdgeInsets.fromLTRB(16, 8, 16, compact ? 8 : 16),
          child: SizedBox(
            height: compact ? 48 : 52,
            child: FilledButton.icon(
              key: const Key('order-send'),
              onPressed: !offline && !sending && lines.isNotEmpty
                  ? onSend
                  : null,
              icon: sending
                  ? const SizedBox.square(
                      dimension: 18,
                      child: CircularProgressIndicator(strokeWidth: 2),
                    )
                  : const Icon(Icons.send),
              label: Text(
                sending
                    ? l10n.orderSending(sendTerm)
                    : lines.isEmpty
                    ? l10n.orderNothingToSend(sendTerm.toLowerCase())
                    : invoiceOnSend
                    ? l10n.orderSendAndInvoiceCount(sendTerm, count)
                    : l10n.orderSendCount(sendTerm, count),
              ),
            ),
          ),
        ),
        if (onSecondary != null)
          Padding(
            padding: const EdgeInsets.fromLTRB(16, 0, 16, 12),
            child: TextButton(
              key: const Key('order-confirm-only'),
              onPressed: !offline && !sending && lines.isNotEmpty
                  ? onSecondary
                  : null,
              child: Text(
                invoiceOnSend
                    ? l10n.orderSendOnly(sendTerm)
                    : l10n.orderSendAndInvoice(sendTerm),
              ),
            ),
          ),
      ],
    );
  }
}

/// The chosen table in one line: number, name, and group, or a prompt to
/// choose one. Tapping it opens the table picker sheet (design D6).
class _TableLine extends StatelessWidget {
  const _TableLine({
    required this.number,
    required this.tables,
    required this.groups,
    required this.error,
    required this.onTap,
  });

  /// The chosen table label, upper-cased; empty for none.
  final String number;

  /// All active tables, to show the name and group of a typed number too.
  final List<TableData> tables;
  final List<TableGroupData> groups;
  final String? error;
  final VoidCallback? onTap;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    return Builder(
      builder: (context) {
        TableData? match;
        for (final t in tables) {
          if (t.number == number) match = t;
        }
        String? group;
        for (final g in groups) {
          if (g.id == match?.groupId) group = g.name;
        }
        final label = number.isEmpty
            ? context.l10n.orderChooseTable
            : [
                context.l10n.orderTableLabel(number),
                ?match?.name,
                ?group,
              ].join(' · ');
        return ListTile(
          key: const Key('table-line'),
          // Full height on phones (spec phone-usability, 48 px targets).
          dense: !isPhone(context),
          leading: Icon(
            Icons.table_restaurant_outlined,
            color: error != null ? theme.colorScheme.error : null,
          ),
          title: Text(
            label,
            key: const Key('table-line-label'),
            style: number.isEmpty
                ? theme.textTheme.titleMedium?.copyWith(
                    color: theme.colorScheme.primary,
                  )
                : theme.textTheme.titleMedium,
          ),
          subtitle: error == null
              ? null
              : Text(
                  error!,
                  key: const Key('table-line-error'),
                  style: TextStyle(color: theme.colorScheme.error),
                ),
          trailing: Text(
            number.isEmpty ? '' : context.l10n.orderChange,
            style: TextStyle(color: theme.colorScheme.primary),
          ),
          onTap: onTap,
        );
      },
    );
  }
}

/// "N items · total" in the collapsed bar next to the table chip and customer
/// button: the count shortens first, and only if the total alone does not fit
/// (large system text) is the text scaled down, so the bar never overflows
/// (change denser-order-product-grid, design D4).
class _FittedSummary extends StatelessWidget {
  const _FittedSummary({
    required this.count,
    required this.total,
    required this.style,
  });

  final String count;
  final String total;
  final TextStyle? style;

  @override
  Widget build(BuildContext context) {
    double widthOf(String value) {
      final painter = TextPainter(
        text: TextSpan(text: value, style: style),
        textDirection: Directionality.of(context),
        textScaler: MediaQuery.textScalerOf(context),
        maxLines: 1,
      )..layout();
      final width = painter.width;
      painter.dispose();
      return width;
    }

    return LayoutBuilder(
      builder: (context, box) {
        const separator = ' · ';
        final room = box.maxWidth - widthOf(separator) - widthOf(total);
        // Below one character the count is hidden, but stays readable for
        // screen readers through the send button's label.
        final showCount = room >= widthOf('0…');
        return FittedBox(
          fit: BoxFit.scaleDown,
          alignment: Alignment.centerLeft,
          child: Row(
            mainAxisSize: MainAxisSize.min,
            children: [
              // Clipped, so no ellipsis is painted while it is hidden.
              ClipRect(
                child: SizedBox(
                  width: showCount ? null : 0,
                  child: ConstrainedBox(
                    constraints: BoxConstraints(maxWidth: showCount ? room : 0),
                    child: Text(
                      count,
                      key: const Key('order-count'),
                      style: style,
                      maxLines: 1,
                      overflow: TextOverflow.ellipsis,
                    ),
                  ),
                ),
              ),
              if (showCount) Text(separator, style: style),
              Text(total, key: const Key('order-total'), style: style),
            ],
          ),
        );
      },
    );
  }
}

/// The chosen table as a compact chip in the collapsed order bar on phones:
/// the number, or "Table?" when none is chosen, in the error colour when the
/// table is missing or invalid (change denser-order-product-grid, design D4).
class _TableChip extends StatelessWidget {
  const _TableChip({
    required this.number,
    required this.error,
    required this.onTap,
  });

  /// The chosen table label, upper-cased; empty for none.
  final String number;
  final String? error;
  final VoidCallback? onTap;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final colors = theme.colorScheme;
    final failed = error != null;
    final color = failed
        ? colors.error
        : number.isEmpty
        ? colors.primary
        : null;
    return ActionChip(
      key: const Key('table-chip'),
      avatar: Icon(Icons.table_restaurant_outlined, color: color),
      // Long labels are cut, so the total keeps its place.
      label: ConstrainedBox(
        constraints: const BoxConstraints(maxWidth: 64),
        child: Text(
          number.isEmpty ? context.l10n.orderTableUnknown : number,
          key: const Key('table-chip-label'),
          maxLines: 1,
          overflow: TextOverflow.ellipsis,
          // At least 16 px on phones (spec phone-usability).
          style: theme.textTheme.titleMedium?.copyWith(color: color),
        ),
      ),
      tooltip: failed
          ? error
          : number.isEmpty
          ? context.l10n.orderChooseTable
          : context.l10n.orderTableLabel(number),
      side: failed ? BorderSide(color: colors.error, width: 2) : null,
      materialTapTargetSize: MaterialTapTargetSize.padded,
      onPressed: onTap,
    );
  }
}

/// The order's customer as an icon button in the collapsed order bar on
/// phones: filled with a customer, in the error colour when one is missing
/// (change denser-order-product-grid, design D4, D5).
class _CustomerButton extends StatelessWidget {
  const _CustomerButton({
    required this.customer,
    required this.error,
    required this.onTap,
  });

  final CustomerData? customer;
  final String? error;
  final VoidCallback? onTap;

  @override
  Widget build(BuildContext context) {
    final colors = Theme.of(context).colorScheme;
    final label = customer == null
        ? context.l10n.orderChooseACustomer
        : context.l10n.orderCustomerTooltip(customer!.name);
    return IconButton(
      key: const Key('order-customer-button'),
      tooltip: label,
      icon: Icon(
        customer == null ? Icons.person_outline : Icons.person,
        semanticLabel: label,
      ),
      color: error != null
          ? colors.error
          : customer != null
          ? colors.primary
          : null,
      onPressed: onTap,
    );
  }
}

/// The table picker in the bottom sheet: group tabs with the favorite star,
/// the narrow entry field, and the chips of the selected group (design D6, D9).
class _TableSheet extends StatelessWidget {
  const _TableSheet({
    required this.table,
    required this.openTables,
    required this.tableError,
    required this.enabled,
    required this.tables,
    required this.groups,
    required this.selectedGroupId,
    required this.favoriteGroupId,
    required this.onSelectGroup,
    required this.onFavoriteGroup,
    required this.onPick,
    required this.onSubmitted,
  });

  final TextEditingController table;

  /// Tables with an open order on this device, and their item counts.
  final Map<String, int> openTables;
  final String? tableError;
  final bool enabled;

  /// The tables of the selected group, or all active tables.
  final List<TableData> tables;

  /// The groups that get a tab; empty means no tabs.
  final List<TableGroupData> groups;
  final int? selectedGroupId;
  final int? favoriteGroupId;
  final void Function(int? groupId) onSelectGroup;
  final void Function(int groupId) onFavoriteGroup;
  final void Function(TableData table) onPick;
  final VoidCallback onSubmitted;

  @override
  Widget build(BuildContext context) {
    return Padding(
      key: const Key('table-sheet'),
      padding: EdgeInsets.fromLTRB(
        16,
        0,
        16,
        16 + MediaQuery.viewInsetsOf(context).bottom,
      ),
      child: Column(
        mainAxisSize: MainAxisSize.min,
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          if (groups.isNotEmpty) ...[
            TableGroupTabs(
              groups: groups,
              selectedId: selectedGroupId,
              favoriteId: favoriteGroupId,
              onSelect: onSelectGroup,
              onFavorite: onFavoriteGroup,
            ),
            const SizedBox(height: 12),
          ],
          // Narrow, sized for 10 characters (design D6).
          SizedBox(
            width: 110,
            child: TextField(
              key: const Key('table-input'),
              controller: table,
              enabled: enabled,
              onSubmitted: (_) => onSubmitted(),
              textInputAction: TextInputAction.done,
              decoration: InputDecoration(
                labelText: context.l10n.orderTable,
                errorText: tableError,
                errorMaxLines: 3,
                border: const OutlineInputBorder(),
              ),
              textCapitalization: TextCapitalization.characters,
              inputFormatters: [LengthLimitingTextInputFormatter(10)],
            ),
          ),
          if (tables.isNotEmpty) ...[
            const SizedBox(height: 12),
            Flexible(
              child: SingleChildScrollView(
                child: TablePickerChips(
                  tables: tables,
                  selected: table,
                  openTables: openTables,
                  onPick: enabled ? onPick : null,
                ),
              ),
            ),
          ],
        ],
      ),
    );
  }
}

/// Asks whether the lines of table [from] go along to table [to] (true) or
/// stay at [from] (false); dismissing returns null (design D2).
class _SwitchTableDialog extends StatelessWidget {
  const _SwitchTableDialog({
    required this.from,
    required this.to,
    required this.count,
  });

  final String from;
  final String to;
  final int count;

  @override
  Widget build(BuildContext context) {
    final l10n = context.l10n;
    return AlertDialog(
      key: const Key('table-switch'),
      title: Text(l10n.orderSwitchTitle(from, count)),
      content: Text(l10n.orderSwitchQuestion(from, to)),
      actions: [
        TextButton(
          key: const Key('table-switch-leave'),
          onPressed: () => Navigator.pop(context, false),
          child: Text(l10n.orderSwitchLeave(from)),
        ),
        FilledButton(
          key: const Key('table-switch-take'),
          onPressed: () => Navigator.pop(context, true),
          child: Text(l10n.orderSwitchTake(to)),
        ),
      ],
    );
  }
}

class _DraftLineTile extends StatelessWidget {
  const _DraftLineTile({
    required this.index,
    required this.line,
    this.stockLeft,
    this.dense = false,
    required this.enabled,
    required this.onQty,
    required this.onRemove,
    required this.onNote,
  });

  /// Position in the draft; draft lines have no server id yet.
  final int index;
  final DraftLine line;

  /// Pieces left of this item when the last send was rejected, or null.
  final int? stockLeft;

  /// Phone layout: the name and note on top at full width, the buttons in a
  /// row below, so each button keeps a full 48 px target (change
  /// phone-friendly-ui, design D3).
  final bool dense;
  final bool enabled;
  final void Function(DraftLine line, int qty) onQty;
  final void Function(DraftLine line) onRemove;
  final void Function(DraftLine line) onNote;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final name = Text(
      line.item.name,
      maxLines: 2,
      overflow: TextOverflow.ellipsis,
    );
    final left = stockLeft == null
        ? null
        : Text(
            context.l10n.orderStockLeft('$stockLeft'),
            key: Key('line-stock-$index'),
            style: TextStyle(color: theme.colorScheme.error, fontWeight: FontWeight.w600),
          );
    final note = line.note == null && left == null
        ? null
        : Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            mainAxisSize: MainAxisSize.min,
            children: [?left, if (line.note != null) Text(line.note!)],
          );
    final qty = Text('${line.qty}', key: Key('line-qty-$index'));
    final buttons = [
      IconButton(
        key: Key('line-dec-$index'),
        tooltip: context.l10n.orderOneLess,
        icon: const Icon(Icons.remove_circle_outline),
        onPressed: enabled && line.qty > 1
            ? () => onQty(line, line.qty - 1)
            : null,
      ),
      if (dense)
        ConstrainedBox(
          constraints: const BoxConstraints(minWidth: 32),
          child: DefaultTextStyle.merge(
            style: theme.textTheme.titleMedium,
            textAlign: TextAlign.center,
            child: qty,
          ),
        )
      else
        qty,
      IconButton(
        key: Key('line-inc-$index'),
        tooltip: context.l10n.orderOneMore,
        icon: const Icon(Icons.add_circle_outline),
        onPressed: enabled && line.qty < 99
            ? () => onQty(line, line.qty + 1)
            : null,
      ),
      IconButton(
        key: Key('line-note-$index'),
        tooltip: context.l10n.orderNote,
        icon: const Icon(Icons.edit_note),
        onPressed: enabled ? () => onNote(line) : null,
      ),
      IconButton(
        key: Key('line-remove-$index'),
        tooltip: context.l10n.orderRemove,
        icon: const Icon(Icons.delete_outline),
        onPressed: enabled ? () => onRemove(line) : null,
      ),
    ];
    if (!dense) {
      return ListTile(
        key: Key('draft-line-$index'),
        title: name,
        subtitle: note,
        trailing: Row(mainAxisSize: MainAxisSize.min, children: buttons),
      );
    }
    return Padding(
      key: Key('draft-line-$index'),
      padding: const EdgeInsets.fromLTRB(16, 8, 8, 0),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          DefaultTextStyle.merge(style: theme.textTheme.bodyLarge, child: name),
          if (note != null)
            DefaultTextStyle.merge(
              style: theme.textTheme.bodyMedium?.copyWith(
                color: theme.colorScheme.onSurfaceVariant,
              ),
              child: note,
            ),
          Row(
            mainAxisAlignment: MainAxisAlignment.end,
            spacing: 4,
            children: buttons,
          ),
        ],
      ),
    );
  }
}

/// The customer of the order, tap to pick another. Optional customers can be
/// removed again.
class _CustomerField extends StatelessWidget {
  const _CustomerField({
    required this.customer,
    required this.required,
    required this.error,
    required this.onTap,
    this.onClear,
  });

  final CustomerData? customer;
  final bool required;
  final String? error;
  final VoidCallback? onTap;
  final VoidCallback? onClear;

  @override
  Widget build(BuildContext context) {
    return InkWell(
      key: const Key('order-customer'),
      onTap: onTap,
      child: InputDecorator(
        decoration: InputDecoration(
          labelText: required
              ? context.l10n.orderCustomer
              : context.l10n.orderCustomerOptional,
          errorText: error,
          prefixIcon: const Icon(Icons.person),
          suffixIcon: customer != null && onClear != null
              ? IconButton(
                  key: const Key('order-customer-clear'),
                  tooltip: context.l10n.orderNoCustomer,
                  icon: const Icon(Icons.clear),
                  onPressed: onClear,
                )
              : const Icon(Icons.search),
          border: const OutlineInputBorder(),
        ),
        child: Text(
          customer == null
              ? context.l10n.orderChooseACustomer
              : context.l10n.orderCustomerWithNumber(
                  customer!.name,
                  '${customer!.number}',
                ),
        ),
      ),
    );
  }
}
