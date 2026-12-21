import '../l10n/language.dart';
import '../menu/menu_models.dart';

/// One row of the order history.
class OrderSummary {
  OrderSummary({
    required this.id,
    required this.tableLabel,
    required this.status,
    required this.waiter,
    required this.sentAt,
    required this.total,
    this.printStatus,
    this.printError,
    this.customerNumber,
    this.customerName,
    this.invoice,
    this.guest = false,
    this.guestName,
  });

  factory OrderSummary.fromJson(Map<String, dynamic> json) => OrderSummary(
    id: json['id'] as int,
    tableLabel: json['tableLabel'] as String?,
    customerNumber: json['customerNumber'] as int?,
    customerName: json['customerName'] as String?,
    invoice: InvoiceRef.fromJsonOrNull(json['invoice']),
    status: OrderStatus.values.byName(json['status'] as String),
    waiter: json['waiter'] as String? ?? '',
    sentAt: DateTime.parse(json['sentAt'] as String),
    total: json['total'] as String,
    printStatus: switch (json['printStatus'] as String?) {
      final s? => TicketStatus.values.byName(s),
      null => null,
    },
    printError: json['printError'] as String?,
    guest: json['source'] == 'guest',
    guestName: json['guestName'] as String?,
  );

  final int id;

  /// Event mode; salon orders have a customer instead.
  final String? tableLabel;
  final int? customerNumber;
  final String? customerName;

  /// The invoice of an order with a customer, or null while it is not invoiced.
  final InvoiceRef? invoice;
  final OrderStatus status;
  final String waiter;
  final DateTime sentAt;
  final String total;

  /// Ordered and paid by a guest (change self-ordering); [guestName] is shown
  /// in place of the waiter, null once removed after 90 days.
  final bool guest;
  final String? guestName;

  /// "Table 12", the customer's name, both, or "Order 42" for a counter sale.
  String title(AppLocalizations l10n) => orderTitle(
    l10n,
    id: id,
    tableLabel: tableLabel,
    customerName: customerName,
  );

  /// The state of the order's tickets, ignoring tickets that were reprinted:
  /// failed if any failed, else unclear if any may or may not have printed,
  /// else pending if any is waiting or printing. [printError] is the error, or
  /// the reason a ticket waits (e.g. "paper end"). Null without tickets.
  final TicketStatus? printStatus;
  final String? printError;
}

enum OrderStatus { sent, voided }

/// A paid guest order whose tickets are not printed 5 minutes after the
/// payment (change self-ordering, design D13). [problems] name the printers and
/// why, e.g. "Kitchen: paper end".
class UnprintedGuestOrder {
  UnprintedGuestOrder({
    required this.orderId,
    this.guestName,
    this.tableLabel,
    required this.sentAt,
    required this.problems,
  });

  factory UnprintedGuestOrder.fromJson(Map<String, dynamic> json) => UnprintedGuestOrder(
    orderId: json['orderId'] as int,
    guestName: json['guestName'] as String?,
    tableLabel: json['tableLabel'] as String?,
    sentAt: DateTime.parse(json['sentAt'] as String),
    problems: [for (final p in json['problems'] as List) p as String],
  );

  final int orderId;
  final String? guestName;
  final String? tableLabel;
  final DateTime sentAt;
  final List<String> problems;
}

/// The invoice of a salon order: the one that is not cancelled, else the latest
/// cancelled one. [status] is open, paid, or cancelled.
class InvoiceRef {
  InvoiceRef({required this.id, required this.number, required this.status});

  static InvoiceRef? fromJsonOrNull(Object? json) => switch (json) {
    final Map<String, dynamic> j => InvoiceRef(
      id: j['id'] as int,
      number: j['number'] as String,
      status: j['status'] as String,
    ),
    _ => null,
  };

  final int id;
  final String number;
  final String status;

  /// "2026-0042 · paid".
  String label(AppLocalizations l10n) =>
      '$number · ${invoiceStatusLabel(l10n, status)}';
}

/// pending: waiting for its turn or for the printer (offline, paper end);
/// printing: at the printer right now; unclear: may or may not have printed;
/// failed: certainly not printed, the configuration must be fixed.
enum TicketStatus { pending, printing, printed, unclear, failed }

enum TicketKind { normal, storno, reprint }

/// A production ticket of an order, for one printer.
class TicketData {
  TicketData({
    required this.id,
    required this.kind,
    required this.status,
    required this.reprinted,
    this.printer,
    this.error,
    this.waitingReason,
    this.label,
    this.resolution,
  });

  factory TicketData.fromJson(Map<String, dynamic> json) => TicketData(
    id: json['id'] as int,
    kind: TicketKind.values.byName(json['kind'] as String),
    printer: json['printer'] as String?,
    status: TicketStatus.values.byName(json['status'] as String),
    error: json['error'] as String?,
    waitingReason: json['waitingReason'] as String?,
    label: json['label'] as String?,
    resolution: json['resolution'] as String?,
    reprinted: json['reprinted'] as bool? ?? false,
  );

  final int id;
  final TicketKind kind;

  /// Null only for old tickets that were created without a printer.
  final String? printer;
  final TicketStatus status;
  final String? error;

  /// Why a pending ticket waits, e.g. "paper end".
  final String? waitingReason;

  /// The running ticket number, e.g. "BAR 0142".
  final String? label;

  /// How station staff resolved an unclear ticket ("printed" or "reprint").
  final String? resolution;

  /// A later reprint replaces this ticket.
  final bool reprinted;

  /// Waiting or at the printer, so it cannot be reprinted yet.
  bool get inProgress =>
      status == TicketStatus.pending || status == TicketStatus.printing;

  /// Failed, or unclear and not yet resolved, and not replaced by a reprint:
  /// staff need to act.
  bool get needsAttention =>
      !reprinted &&
      (status == TicketStatus.failed ||
          (status == TicketStatus.unclear && resolution == null));
}

enum LineStatus { sent, cancelled }

class OrderLineData {
  OrderLineData({
    required this.id,
    required this.menuItemId,
    required this.name,
    required this.unitPrice,
    required this.qty,
    required this.status,
    required this.lineTotal,
    this.note,
    this.cancelReason,
    this.cancelledBy,
    this.cancelledAtStation,
  });

  factory OrderLineData.fromJson(Map<String, dynamic> json) => OrderLineData(
    id: json['id'] as int,
    menuItemId: json['menuItemId'] as int,
    name: json['name'] as String,
    unitPrice: json['unitPrice'] as String,
    qty: json['qty'] as int,
    note: json['note'] as String?,
    status: LineStatus.values.byName(json['status'] as String),
    lineTotal: json['lineTotal'] as String,
    cancelReason: json['cancelReason'] as String?,
    cancelledBy: json['cancelledBy'] as String?,
    cancelledAtStation: json['cancelledAtStation'] as String?,
  );

  final int id;
  final int menuItemId;
  final String name;
  final String unitPrice;
  final int qty;
  final String? note;
  final LineStatus status;
  final String lineTotal;
  final String? cancelReason;

  /// Who cancelled the line, and the station where it was confirmed (if any).
  final String? cancelledBy;
  final String? cancelledAtStation;
}

/// A sent order. It is final; only an admin can cancel lines or void it.
class OrderData {
  OrderData({
    required this.id,
    required this.tableLabel,
    required this.status,
    required this.waiter,
    required this.sentAt,
    required this.version,
    required this.total,
    required this.lines,
    this.tickets = const [],
    this.voidReason,
    this.voidedBy,
    this.voidedAtStation,
    this.customerId,
    this.customerNumber,
    this.customerName,
    this.invoice,
  });

  factory OrderData.fromJson(Map<String, dynamic> json) => OrderData(
    id: json['id'] as int,
    tableLabel: json['tableLabel'] as String?,
    customerId: json['customerId'] as int?,
    customerNumber: json['customerNumber'] as int?,
    customerName: json['customerName'] as String?,
    invoice: InvoiceRef.fromJsonOrNull(json['invoice']),
    status: OrderStatus.values.byName(json['status'] as String),
    waiter: json['waiter'] as String,
    sentAt: DateTime.parse(json['sentAt'] as String),
    version: json['version'] as int,
    total: json['total'] as String,
    voidReason: json['voidReason'] as String?,
    voidedBy: json['voidedBy'] as String?,
    voidedAtStation: json['voidedAtStation'] as String?,
    lines: [
      for (final l in json['lines'] as List)
        OrderLineData.fromJson(l as Map<String, dynamic>),
    ],
    tickets: [
      for (final t in json['tickets'] as List? ?? const [])
        TicketData.fromJson(t as Map<String, dynamic>),
    ],
  );

  final int id;

  /// Event mode; salon orders have a customer instead.
  final String? tableLabel;
  final int? customerId;
  final int? customerNumber;
  final String? customerName;

  /// The invoice of a salon order, or null while it is not invoiced.
  final InvoiceRef? invoice;
  final OrderStatus status;
  final String waiter;
  final DateTime sentAt;

  bool get hasCustomer => customerId != null;

  /// "Table 12", the customer's name, both, or "Order 42" for a counter sale.
  String title(AppLocalizations l10n) => orderTitle(
    l10n,
    id: id,
    tableLabel: tableLabel,
    customerName: customerName,
  );

  /// Sent back when voiding, so cancellations made meanwhile are not overlooked.
  final int version;
  final String total;
  final List<OrderLineData> lines;
  final List<TicketData> tickets;
  final String? voidReason;
  final String? voidedBy;
  final String? voidedAtStation;
}

/// "Table 12", the customer's name, both, or "Order 42" for a counter sale.
String orderTitle(
  AppLocalizations l10n, {
  required int id,
  String? tableLabel,
  String? customerName,
}) => [
  if (tableLabel != null) l10n.orderTableLabel(tableLabel),
  ?customerName,
].join(' · ').ifEmpty(l10n.orderNumberTitle('$id'));

/// The invoice status sent by the server ("open", "paid", "cancelled") in the
/// app language; an unknown status as it is.
String invoiceStatusLabel(AppLocalizations l10n, String status) =>
    switch (status) {
      'open' => l10n.orderInvoiceStatusOpen,
      'paid' => l10n.orderInvoiceStatusPaid,
      'cancelled' => l10n.orderInvoiceStatusCancelled,
      _ => status,
    };

/// "Cancelled by Anna at Station Bar", "Cancelled by Boss", or just
/// "Cancelled" when unknown. [action] is already translated, e.g.
/// `l10n.orderCancelled`; with [l10n] the "by"/"at" parts are translated too
/// (without, they stay English for older callers).
String withWhom(
  String action,
  String? who,
  String? station, {
  AppLocalizations? l10n,
}) => [
  action,
  if (who != null) l10n?.orderByWho(who) ?? 'by $who',
  if (station != null) l10n?.orderAtStation(station) ?? 'at $station',
].join(' ');

/// A line of the order being built on this device. Nothing is stored on the
/// server until the whole order is sent.
class DraftLine {
  DraftLine(this.item, {this.qty = 1, this.note});

  final MenuItemData item;
  int qty;
  String? note;

  int get totalRappen => qty * amountInMinorUnits(item.price);

  Map<String, dynamic> toJson() => {
    'menuItemId': item.id,
    'qty': qty,
    'note': note,
  };
}

/// "4.50" → 450.
int amountInMinorUnits(String amount) {
  final [wholeUnits, fractionalUnits] = amount.contains('.')
      ? amount.split('.')
      : [amount, '0'];
  return int.parse(wholeUnits) * 100 +
      int.parse(fractionalUnits.padRight(2, '0'));
}

/// 450 → "4.50".
String formatAmount(int minorUnits) =>
    '${minorUnits ~/ 100}.${(minorUnits % 100).toString().padLeft(2, '0')}';

extension on String {
  String ifEmpty(String other) => isEmpty ? other : this;
}
