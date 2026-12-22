import 'dart:async';

import 'package:flutter/material.dart';
import 'package:qr_flutter/qr_flutter.dart';

import '../l10n/language.dart';
import 'guest_api.dart';
import 'guest_cart_store.dart';

/// Screens narrower than this get the one-column phone layout (spec
/// phone-usability), as in the staff app.
const guestPhoneBreakpoint = 720.0;

enum _Phase { loading, blocked, ordering, paying, confirming, confirmed }

/// The guest ordering page (spec self-ordering, "Guest ordering page",
/// "Confirmation page", "Ordering monitor"; change self-ordering, tasks 7.1 to
/// 7.3): menu, cart with notes, guest name, payment, and confirmation. On the
/// monitor, the payment page is shown as a QR code for the guest's phone, the
/// order status is polled every 2 s, and after 15 s of confirmation or 90 s
/// without input a new, empty order starts.
class GuestPage extends StatefulWidget {
  const GuestPage({
    super.key,
    required this.api,
    required this.token,
    this.guestKey,
    this.result,
    this.monitor = false,
    required this.store,
    required this.redirect,
    required this.language,
    this.languageKnown = true,
    required this.onLanguage,
    required this.onEntry,
  });

  final GuestApi api;
  final String? token;
  final String? guestKey;
  final String? result;
  final bool monitor;
  final GuestCartStore store;
  final Future<void> Function(String url) redirect;
  final AppLanguage language;
  final bool languageKnown;
  final void Function(AppLanguage) onLanguage;
  final void Function(GuestEntry) onEntry;

  static const pollInterval = Duration(seconds: 2);
  static const confirmationTime = Duration(seconds: 15);
  static const inactivityTime = Duration(seconds: 90);

  @override
  State<GuestPage> createState() => _GuestPageState();
}

class _GuestPageState extends State<GuestPage> {
  final _name = TextEditingController();
  final _scroll = ScrollController();
  final _cartKey = GlobalKey();

  _Phase _phase = _Phase.loading;
  GuestEntry? _entry;
  List<GuestCategory> _menu = const [];
  final List<GuestCartLine> _cart = [];

  /// The state that blocks ordering (from the entry), or null.
  String? _blockedState;

  /// A message above the cart: a server error or the payment result.
  String? _message;
  bool _nameError = false;
  bool _busy = false;

  /// The idempotency key of the submit in progress, kept until it succeeded
  /// so a retry after a lost answer gets the same order.
  String? _submitKey;

  String? _guestKey;
  String? _paymentUrl;
  GuestOrder? _order;
  Timer? _poll;
  Timer? _confirmationTimer;
  Timer? _inactivity;

  @override
  void initState() {
    super.initState();
    _guestKey = widget.monitor ? null : widget.guestKey;
    _start();
  }

  @override
  void dispose() {
    _poll?.cancel();
    _confirmationTimer?.cancel();
    _inactivity?.cancel();
    _name.dispose();
    _scroll.dispose();
    super.dispose();
  }

  // --- loading

  Future<void> _start() async {
    final token = widget.token;
    if (token == null || token.isEmpty) {
      setState(() {
        _phase = _Phase.blocked;
        _blockedState = 'invalid_code';
      });
      return;
    }
    try {
      final entry = await widget.api.entry(token);
      widget.onEntry(entry);
      if (!mounted) return;
      _entry = entry;
      if (!entry.ok) {
        setState(() {
          _phase = _Phase.blocked;
          _blockedState = entry.state;
        });
        return;
      }
      _menu = await widget.api.menu(token);
      if (!mounted) return;
      if (_guestKey != null) {
        await _returnFromPayment();
      } else {
        setState(() => _phase = _Phase.ordering);
      }
      _touch();
    } on GuestApiError catch (e) {
      if (!mounted) return;
      setState(() {
        _phase = _Phase.blocked;
        _blockedState = e.details['state'] as String?;
        _message = _blockedState == null ? e.message : null;
      });
    }
  }

  Future<void> _reloadMenu() async {
    try {
      final menu = await widget.api.menu(widget.token!);
      if (mounted) setState(() => _menu = menu);
    } on GuestApiError {
      // The cart stays as it is; the next submit says what is wrong.
    }
  }

  GuestItem? _item(int id) {
    for (final c in _menu) {
      for (final i in c.items) {
        if (i.id == id) return i;
      }
    }
    return null;
  }

  /// The guest came back from the payment page (design D4: the server asks
  /// the provider while the order waits for payment).
  Future<void> _returnFromPayment() async {
    final saved = await widget.store.read();
    if (saved != null && saved.token == widget.token) {
      _name.text = saved.guestName;
      _cart
        ..clear()
        ..addAll([
          for (final l in saved.lines)
            if (_item(l.itemId) case final item?) GuestCartLine(item, qty: l.qty, note: l.note),
        ]);
    }
    if (!mounted) return;
    final l10n = context.l10n;
    if (widget.result == 'cancel' || widget.result == 'failed') {
      // Lets the server ask the provider, which releases the unpaid order's stock.
      unawaited(widget.api.order(_guestKey!).then((_) {}, onError: (_) {}));
      setState(() {
        _phase = _Phase.ordering;
        _message = widget.result == 'cancel' ? l10n.guestPaymentCancelled : l10n.guestPaymentFailed;
        _guestKey = null;
      });
      return;
    }
    setState(() => _phase = _Phase.confirming);
    _startPolling();
  }

  // --- monitor inactivity (design D9)

  void _touch() {
    if (!widget.monitor) return;
    _inactivity?.cancel();
    _inactivity = Timer(GuestPage.inactivityTime, _reset);
  }

  /// Starts a new, empty order: nothing of the previous guest stays.
  void _reset() {
    _poll?.cancel();
    _confirmationTimer?.cancel();
    if (!mounted) return;
    setState(() {
      _cart.clear();
      _name.clear();
      _message = null;
      _nameError = false;
      _submitKey = null;
      _guestKey = null;
      _paymentUrl = null;
      _order = null;
      _phase = _Phase.ordering;
    });
    if (_scroll.hasClients) _scroll.jumpTo(0);
    _reloadMenu();
    _touch();
  }

  // --- cart

  void _add(GuestItem item) {
    setState(() {
      _message = null;
      for (final line in _cart) {
        if (line.item.id == item.id && line.note == null) {
          if (line.qty < 99) line.qty++;
          return;
        }
      }
      _cart.add(GuestCartLine(item));
    });
  }

  void _changeQty(GuestCartLine line, int delta) => setState(() {
        line.qty += delta;
        if (line.qty <= 0) _cart.remove(line);
        if (line.qty > 99) line.qty = 99;
      });

  Future<void> _editNote(GuestCartLine line) async {
    final note = await showDialog<String>(
      context: context,
      builder: (_) => _NoteDialog(title: line.item.name, note: line.note),
    );
    if (note == null) return;
    setState(() => line.note = note.trim().isEmpty ? null : note.trim());
  }

  int get _totalRappen => _cart.fold(0, (sum, l) => sum + l.totalRappen);

  String _amount(String value) => '$value ${_entry?.currency ?? ''}'.trim();

  // --- submit and payment

  Future<void> _submit() async {
    final name = _name.text.trim();
    if (name.isEmpty) {
      setState(() => _nameError = true);
      return;
    }
    if (_cart.isEmpty || _busy) return;
    setState(() {
      _busy = true;
      _nameError = false;
      _message = null;
    });
    _submitKey ??= newGuestKey();
    try {
      final submitted = await widget.api.submit(
        token: widget.token!,
        guestName: name,
        lines: _cart,
        key: _submitKey!,
      );
      _submitKey = null;
      _guestKey = submitted.guestKey;
      if (widget.monitor) {
        setState(() {
          _paymentUrl = submitted.paymentUrl;
          _phase = _Phase.paying;
        });
        _startPolling();
      } else {
        await widget.store.write(SavedCart(
          token: widget.token!,
          guestName: name,
          lines: [for (final l in _cart) (itemId: l.item.id, qty: l.qty, note: l.note)],
        ));
        await widget.redirect(submitted.paymentUrl);
      }
    } on GuestApiError catch (e) {
      if (!mounted) return;
      if (!e.isConnectionError) _submitKey = null;
      setState(() => _message = e.message);
      if (e.status == 409) await _reloadMenu();
    } finally {
      if (mounted) setState(() => _busy = false);
    }
  }

  void _startPolling() {
    _poll?.cancel();
    _checkOrder();
    _poll = Timer.periodic(GuestPage.pollInterval, (_) => _checkOrder());
  }

  Future<void> _checkOrder() async {
    final key = _guestKey;
    if (key == null) return;
    try {
      final order = await widget.api.order(key);
      if (!mounted || key != _guestKey) return;
      if (order.paid) {
        _poll?.cancel();
        if (!widget.monitor) await widget.store.clear();
        setState(() {
          _order = order;
          _phase = _Phase.confirmed;
        });
        if (widget.monitor) {
          _confirmationTimer = Timer(GuestPage.confirmationTime, _reset);
        }
      } else if (order.status == 'expired') {
        _poll?.cancel();
        if (widget.monitor) {
          _reset();
        } else {
          setState(() {
            _phase = _Phase.ordering;
            _guestKey = null;
            _message = context.l10n.guestExpired;
          });
        }
      }
    } on GuestApiError {
      // Try again with the next poll.
    }
  }

  void _newOrder() {
    widget.store.clear();
    _reset();
  }

  // --- views

  String _stateMessage(String? state) {
    final l10n = context.l10n;
    return switch (state) {
      'not_available' => l10n.guestStateNotAvailable,
      'scan_table_code' => l10n.guestStateScanTableCode,
      'order_with_staff' => l10n.guestStateOrderWithStaff,
      'invalid_code' => l10n.guestStateInvalidCode,
      _ => _message ?? l10n.guestStateNotAvailable,
    };
  }

  Widget _languageMenu() => PopupMenuButton<AppLanguage>(
        key: const Key('guest-language'),
        tooltip: context.l10n.guestLanguage,
        icon: const Icon(Icons.language),
        onSelected: widget.onLanguage,
        itemBuilder: (_) => [
          for (final language in AppLanguage.values)
            CheckedPopupMenuItem(
              key: Key('guest-language-${language.code}'),
              value: language,
              checked: language == widget.language,
              child: Text(language.nativeName),
            ),
        ],
      );

  Widget _placeLine(BuildContext context) {
    final entry = _entry!;
    final l10n = context.l10n;
    final text = entry.tableNumber != null
        ? [l10n.guestTable(entry.tableNumber!), if (entry.tableName != null) entry.tableName!].join(' · ')
        : l10n.guestCounterPickup;
    return Padding(
      padding: const EdgeInsets.fromLTRB(16, 8, 16, 0),
      child: Row(
        children: [
          Icon(entry.tableNumber != null ? Icons.table_restaurant : Icons.storefront, size: 20),
          const SizedBox(width: 8),
          Expanded(child: Text(text, key: const Key('guest-place'), style: Theme.of(context).textTheme.titleMedium)),
        ],
      ),
    );
  }

  Widget _menuList(BuildContext context, {required bool shrinkWrap}) {
    final l10n = context.l10n;
    final children = <Widget>[];
    for (final category in _menu) {
      children.add(Padding(
        padding: const EdgeInsets.fromLTRB(16, 16, 16, 4),
        child: Text(category.name, style: Theme.of(context).textTheme.titleLarge),
      ));
      for (final item in category.items) {
        children.add(ListTile(
          key: Key('guest-item-${item.id}'),
          leading: item.imageUrl == null
              ? null
              : ClipRRect(
                  borderRadius: BorderRadius.circular(6),
                  child: Image.network(
                    widget.api.resolve(item.imageUrl!),
                    width: 56,
                    height: 56,
                    fit: BoxFit.cover,
                    errorBuilder: (_, _, _) => const SizedBox(width: 56, height: 56),
                  ),
                ),
          title: Text(item.name),
          subtitle: Text(
            [if (item.description != null && item.description!.isNotEmpty) item.description!, _amount(item.price)]
                .join('\n'),
          ),
          isThreeLine: item.description != null && item.description!.isNotEmpty,
          trailing: item.soldOut
              ? Text(l10n.guestSoldOut, key: Key('guest-sold-out-${item.id}'))
              : IconButton.filledTonal(
                  key: Key('guest-add-${item.id}'),
                  tooltip: l10n.guestAdd,
                  icon: const Icon(Icons.add),
                  onPressed: () => _add(item),
                ),
          onTap: item.soldOut ? null : () => _add(item),
        ));
      }
    }
    return ListView(
      controller: shrinkWrap ? null : _scroll,
      shrinkWrap: shrinkWrap,
      physics: shrinkWrap ? const NeverScrollableScrollPhysics() : null,
      children: children,
    );
  }

  Widget _cartPanel(BuildContext context) {
    final l10n = context.l10n;
    final colors = Theme.of(context).colorScheme;
    return Padding(
      key: _cartKey,
      padding: const EdgeInsets.all(16),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        mainAxisSize: MainAxisSize.min,
        children: [
          Text(l10n.guestCart, style: Theme.of(context).textTheme.titleLarge),
          if (_message != null)
            Padding(
              padding: const EdgeInsets.only(top: 8),
              child: Text(_message!, key: const Key('guest-message'), style: TextStyle(color: colors.error)),
            ),
          const SizedBox(height: 8),
          if (_cart.isEmpty) Text(l10n.guestCartEmpty, key: const Key('guest-cart-empty')),
          for (final (i, line) in _cart.indexed)
            Padding(
              key: Key('guest-line-$i'),
              padding: const EdgeInsets.symmetric(vertical: 4),
              child: Row(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  IconButton(
                    key: Key('guest-minus-$i'),
                    visualDensity: VisualDensity.compact,
                    icon: const Icon(Icons.remove_circle_outline),
                    onPressed: () => _changeQty(line, -1),
                  ),
                  Padding(
                    padding: const EdgeInsets.only(top: 10),
                    child: Text('${line.qty}', key: Key('guest-qty-$i')),
                  ),
                  IconButton(
                    key: Key('guest-plus-$i'),
                    visualDensity: VisualDensity.compact,
                    icon: const Icon(Icons.add_circle_outline),
                    onPressed: () => _changeQty(line, 1),
                  ),
                  Expanded(
                    child: Padding(
                      padding: const EdgeInsets.only(top: 10),
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Text(line.item.name),
                          if (line.note != null)
                            Text('> ${line.note}',
                                key: Key('guest-line-note-$i'), style: Theme.of(context).textTheme.bodySmall),
                          TextButton(
                            key: Key('guest-note-$i'),
                            style: TextButton.styleFrom(padding: EdgeInsets.zero, visualDensity: VisualDensity.compact),
                            onPressed: () => _editNote(line),
                            child: Text(line.note == null ? l10n.guestAddNote : l10n.guestEditNote),
                          ),
                        ],
                      ),
                    ),
                  ),
                  Padding(
                    padding: const EdgeInsets.only(top: 10),
                    child: Text(_amount(formatRappen(line.totalRappen))),
                  ),
                ],
              ),
            ),
          const Divider(),
          Row(
            children: [
              Expanded(child: Text(l10n.guestTotal, style: Theme.of(context).textTheme.titleMedium)),
              Text(_amount(formatRappen(_totalRappen)),
                  key: const Key('guest-total'), style: Theme.of(context).textTheme.titleMedium),
            ],
          ),
          const SizedBox(height: 12),
          TextField(
            key: const Key('guest-name'),
            controller: _name,
            maxLength: 40,
            textCapitalization: TextCapitalization.words,
            decoration: InputDecoration(
              labelText: l10n.guestName,
              errorText: _nameError ? l10n.guestNameRequired : null,
              border: const OutlineInputBorder(),
            ),
            onChanged: (_) {
              if (_nameError) setState(() => _nameError = false);
            },
          ),
          const SizedBox(height: 8),
          FilledButton.icon(
            key: const Key('guest-pay'),
            onPressed: _cart.isEmpty || _busy ? null : _submit,
            icon: _busy
                ? const SizedBox(width: 18, height: 18, child: CircularProgressIndicator(strokeWidth: 2))
                : const Icon(Icons.payment),
            label: Text(l10n.guestPay(_amount(formatRappen(_totalRappen)))),
          ),
        ],
      ),
    );
  }

  Widget _ordering(BuildContext context) {
    return LayoutBuilder(builder: (context, constraints) {
      if (constraints.maxWidth < guestPhoneBreakpoint) {
        return Column(
          children: [
            Expanded(
              child: SingleChildScrollView(
                controller: _scroll,
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.stretch,
                  children: [
                    _placeLine(context),
                    _menuList(context, shrinkWrap: true),
                    const Divider(),
                    _cartPanel(context),
                  ],
                ),
              ),
            ),
            if (_cart.isNotEmpty)
              SafeArea(
                child: Padding(
                  padding: const EdgeInsets.all(8),
                  child: FilledButton.tonal(
                    key: const Key('guest-to-cart'),
                    style: FilledButton.styleFrom(minimumSize: const Size.fromHeight(48)),
                    onPressed: () => Scrollable.ensureVisible(_cartKey.currentContext!,
                        duration: const Duration(milliseconds: 300)),
                    child: Text(l10nToCart(context)),
                  ),
                ),
              ),
          ],
        );
      }
      return Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          _placeLine(context),
          Expanded(
            child: Row(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Expanded(flex: 3, child: _menuList(context, shrinkWrap: false)),
                const VerticalDivider(width: 1),
                Expanded(flex: 2, child: SingleChildScrollView(child: _cartPanel(context))),
              ],
            ),
          ),
        ],
      );
    });
  }

  String l10nToCart(BuildContext context) {
    final count = _cart.fold(0, (sum, l) => sum + l.qty);
    return context.l10n.guestToCart(count, _amount(formatRappen(_totalRappen)));
  }

  Widget _centered(List<Widget> children) => Center(
        child: SingleChildScrollView(
          padding: const EdgeInsets.all(24),
          child: ConstrainedBox(
            constraints: const BoxConstraints(maxWidth: 480),
            child: Column(mainAxisSize: MainAxisSize.min, children: children),
          ),
        ),
      );

  Widget _paying(BuildContext context) {
    final l10n = context.l10n;
    return _centered([
      Text(l10n.guestScanToPay, textAlign: TextAlign.center, style: Theme.of(context).textTheme.headlineSmall),
      const SizedBox(height: 16),
      Container(
        color: Colors.white,
        padding: const EdgeInsets.all(12),
        child: QrImageView(key: const Key('guest-payment-qr'), data: _paymentUrl!, size: 280),
      ),
      const SizedBox(height: 16),
      Text(l10n.guestWaitingForPayment, key: const Key('guest-waiting')),
      const SizedBox(height: 16),
      OutlinedButton(key: const Key('guest-new-order'), onPressed: _reset, child: Text(l10n.guestNewOrder)),
    ]);
  }

  Widget _confirmed(BuildContext context) {
    final l10n = context.l10n;
    final order = _order!;
    final local = order.time.toLocal();
    final time = '${local.hour.toString().padLeft(2, '0')}:${local.minute.toString().padLeft(2, '0')}';
    final text = Theme.of(context).textTheme;
    return _centered([
      Icon(Icons.check_circle, size: 64, color: Theme.of(context).colorScheme.primary),
      const SizedBox(height: 8),
      Text(l10n.guestConfirmationTitle, key: const Key('guest-confirmation'), style: text.headlineSmall,
          textAlign: TextAlign.center),
      const SizedBox(height: 16),
      Text(l10n.guestOrderNumber(order.orderNumber), style: text.titleLarge),
      if (order.guestName != null) Text(order.guestName!, key: const Key('guest-confirmation-name')),
      Text(time, key: const Key('guest-confirmation-time')),
      const SizedBox(height: 8),
      Text(
        order.tableNumber != null ? l10n.guestServedAtTable(order.tableNumber!) : l10n.guestPickupHint,
        key: const Key('guest-confirmation-place'),
        textAlign: TextAlign.center,
        style: text.titleMedium,
      ),
      const Divider(height: 32),
      for (final line in order.lines)
        Padding(
          padding: const EdgeInsets.symmetric(vertical: 2),
          child: Row(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Expanded(
                child: Text([
                  '${line.qty} × ${line.name}',
                  if (line.note != null) '> ${line.note}',
                ].join('\n')),
              ),
              Text('${line.total} ${order.currency}'),
            ],
          ),
        ),
      const Divider(height: 24),
      Text(l10n.guestPaidAmount('${order.total} ${order.currency}'),
          key: const Key('guest-confirmation-total'), style: text.titleMedium),
      if (!widget.monitor) ...[
        const SizedBox(height: 24),
        OutlinedButton(key: const Key('guest-new-order'), onPressed: _newOrder, child: Text(l10n.guestNewOrder)),
      ],
    ]);
  }

  @override
  Widget build(BuildContext context) {
    final entry = _entry;
    final Widget body = switch (_phase) {
      _Phase.loading => const Center(child: CircularProgressIndicator()),
      _Phase.blocked => _centered([
          const Icon(Icons.info_outline, size: 48),
          const SizedBox(height: 16),
          Text(_stateMessage(_blockedState),
              key: const Key('guest-blocked'),
              textAlign: TextAlign.center,
              style: Theme.of(context).textTheme.titleLarge),
        ]),
      _Phase.ordering => _ordering(context),
      _Phase.paying => _paying(context),
      _Phase.confirming => _centered([
          const CircularProgressIndicator(),
          const SizedBox(height: 16),
          Text(context.l10n.guestWaitingForPayment, key: const Key('guest-waiting')),
        ]),
      _Phase.confirmed => _confirmed(context),
    };
    return Listener(
      behavior: HitTestBehavior.translucent,
      onPointerDown: (_) => _touch(),
      child: Scaffold(
        appBar: AppBar(
          title: Row(
            children: [
              if (entry?.logoUrl != null)
                Padding(
                  padding: const EdgeInsets.only(right: 12),
                  child: Image.network(widget.api.resolve(entry!.logoUrl!),
                      height: 32, errorBuilder: (_, _, _) => const SizedBox()),
                ),
              Flexible(child: Text(entry?.businessName ?? context.l10n.guestTitle, overflow: TextOverflow.ellipsis)),
            ],
          ),
          actions: [if (!widget.monitor || _phase == _Phase.ordering) _languageMenu()],
        ),
        body: body,
      ),
    );
  }
}

/// Edits the note of a cart line; owns its text controller.
class _NoteDialog extends StatefulWidget {
  const _NoteDialog({required this.title, this.note});

  final String title;
  final String? note;

  @override
  State<_NoteDialog> createState() => _NoteDialogState();
}

class _NoteDialogState extends State<_NoteDialog> {
  late final _controller = TextEditingController(text: widget.note ?? '');

  @override
  void dispose() {
    _controller.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) => AlertDialog(
        title: Text(widget.title),
        content: TextField(
          key: const Key('guest-note-field'),
          controller: _controller,
          autofocus: true,
          maxLength: 140,
          decoration: InputDecoration(labelText: context.l10n.guestNote, hintText: context.l10n.guestNoteHint),
          onSubmitted: (value) => Navigator.pop(context, value),
        ),
        actions: [
          TextButton(onPressed: () => Navigator.pop(context), child: Text(context.l10n.commonCancel)),
          FilledButton(
            key: const Key('guest-note-save'),
            onPressed: () => Navigator.pop(context, _controller.text),
            child: Text(context.l10n.commonSave),
          ),
        ],
      );
}
