// ignore: unused_import
import 'package:intl/intl.dart' as intl;

import 'app_localizations.dart';

// ignore_for_file: type=lint

/// The translations for English (`en`).
class AppLocalizationsEn extends AppLocalizations {
  AppLocalizationsEn([String locale = 'en']) : super(locale);

  @override
  String get languageName => 'English';

  @override
  String get commonCancel => 'Cancel';

  @override
  String get commonSave => 'Save';

  @override
  String get commonDelete => 'Delete';

  @override
  String get commonClose => 'Close';

  @override
  String get commonOk => 'OK';

  @override
  String get commonRetry => 'Retry';

  @override
  String get commonEdit => 'Edit';

  @override
  String get commonAdd => 'Add';

  @override
  String get commonBack => 'Back';

  @override
  String get commonYes => 'Yes';

  @override
  String get commonNo => 'No';

  @override
  String get commonConfirm => 'Confirm';

  @override
  String get authBusinessCodeRequired => 'Enter the business code';

  @override
  String get authConnectBusinessTitle => 'Connect to this business?';

  @override
  String get authConnect => 'Connect';

  @override
  String get authBusinessCodeIntro =>
      'Enter the code of your business. Your admin knows it.';

  @override
  String get authBusinessCodeLabel => 'Business code';

  @override
  String get authContinue => 'Continue';

  @override
  String get authBusinessNotFound => 'Business code not found';

  @override
  String get authBusinessNotAvailable =>
      'This business is currently not available';

  @override
  String get authBusinessNoConnection =>
      'No connection. Check the internet connection and try again.';

  @override
  String get authLoginRequired => 'Enter username and PIN';

  @override
  String get authUsername => 'Username';

  @override
  String get authPin => 'PIN';

  @override
  String get authLogIn => 'Log in';

  @override
  String get authChangeBusiness => 'Change business';

  @override
  String get authSessionEnded => 'Your session has ended. Please log in again.';

  @override
  String get homeSectionOrder => 'Order';

  @override
  String get homeSectionHistory => 'History';

  @override
  String get homeSectionCustomer => 'Customer';

  @override
  String get homeSectionInvoices => 'Invoices';

  @override
  String get homeSectionReport => 'Report';

  @override
  String homeSectionItemsSetup(String items) {
    return '$items setup';
  }

  @override
  String get homeSectionTables => 'Tables';

  @override
  String get homeSectionPrinters => 'Printers';

  @override
  String get homeSectionStaff => 'Staff';

  @override
  String get homeSectionSettings => 'Settings';

  @override
  String get homeSectionStation => 'Station';

  @override
  String get homeMore => 'More';

  @override
  String get homeLogOut => 'Log out';

  @override
  String homeBusinessLogoLabel(String name) {
    return '$name logo';
  }

  @override
  String get homeBusinessLogo => 'Business logo';

  @override
  String stationAlertStatus(String printer, String status) {
    return '$printer: $status';
  }

  @override
  String stationAlertStatusWaiting(String printer, String status, int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '$count tickets',
      one: '1 ticket',
    );
    return '$printer: $status, $_temp0 waiting';
  }

  @override
  String stationAlertWaitingLong(String printer, int count, String seconds) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '$count tickets',
      one: '1 ticket',
    );
    return '$printer: $_temp0 waiting for $seconds s';
  }

  @override
  String stationAlertUnclear(String printer, int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '$count unclear tickets',
      one: '1 unclear ticket',
    );
    return '$printer: $_temp0, check the pile';
  }

  @override
  String get stationNoPrinter => 'No printer is assigned to this station.';

  @override
  String get stationNoTickets => 'No tickets yet today.';

  @override
  String get stationArmSound => 'Tap to enable sound alerts';

  @override
  String stationLastPrinted(String label) {
    return 'last $label';
  }

  @override
  String get stationKindStorno => 'STORNO';

  @override
  String get stationKindReprint => 'reprint';

  @override
  String stationStatusWaitingReason(String reason) {
    return 'Waiting: $reason';
  }

  @override
  String get stationStatusWaiting => 'Waiting';

  @override
  String get stationStatusPrinting => 'Printing…';

  @override
  String get stationStatusPrinted => 'Printed';

  @override
  String stationStatusUnclearOpen(String error) {
    return 'UNCLEAR: $error';
  }

  @override
  String get stationStatusUnclearResolved => 'Unclear, resolved';

  @override
  String stationStatusFailed(String error) {
    return 'Failed: $error';
  }

  @override
  String stationTicketTable(String table) {
    return 'Table $table';
  }

  @override
  String stationTicketSubtitle(String waiter, int count, String status) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '$count lines',
      one: '1 line',
    );
    return '$waiter · $_temp0 · $status';
  }

  @override
  String get stationWasPrinted => 'Was printed';

  @override
  String get stationReprint => 'Reprint';

  @override
  String get stationOrderTitle => 'Order';

  @override
  String stationOrderTitleTable(String table, String id) {
    return 'Table $table · #$id';
  }

  @override
  String stationVoidTitle(String table) {
    return 'Void the order for table $table?';
  }

  @override
  String get stationVoidOrder => 'Void order';

  @override
  String stationDone(String action) {
    return '$action: done';
  }

  @override
  String get stationVoided => 'Voided';

  @override
  String stationVoidedBy(String who) {
    return 'Voided by $who';
  }

  @override
  String stationVoidedAt(String station) {
    return 'Voided at $station';
  }

  @override
  String stationVoidedByAt(String who, String station) {
    return 'Voided by $who at $station';
  }

  @override
  String get stationCancelled => 'Cancelled';

  @override
  String stationCancelledBy(String who) {
    return 'Cancelled by $who';
  }

  @override
  String stationCancelledAt(String station) {
    return 'Cancelled at $station';
  }

  @override
  String stationCancelledByAt(String who, String station) {
    return 'Cancelled by $who at $station';
  }

  @override
  String stationCancelTitle(String qty, String name) {
    return 'Cancel $qty × $name?';
  }

  @override
  String get stationCancelLine => 'Cancel line';

  @override
  String get stationCancelButton => 'Cancel';

  @override
  String get stationConfirmRequired => 'Reason, username, and PIN are required';

  @override
  String get stationReason => 'Reason';

  @override
  String get stationYourUsername => 'Your username';

  @override
  String get stationYourPin => 'Your PIN';

  @override
  String get bridgeTitle => 'Print bridge';

  @override
  String get bridgeEmpty =>
      'No USB printer is paired with this device. An admin pairs one on the Printers page.';

  @override
  String get bridgeRunsTitle => 'USB printing runs while the app is running';

  @override
  String get bridgeRunsHint =>
      'You do not need to keep this screen open. Keep the app in the foreground; browsers may delay printing from hidden tabs.';

  @override
  String get bridgeHiddenTitle => 'This screen was in the background';

  @override
  String get bridgeHiddenHint =>
      'Browsers may slow down hidden tabs, so tickets can print late. Keep the app open and the tab visible when possible.';

  @override
  String get bridgeDismiss => 'Dismiss';

  @override
  String get bridgeRemoved =>
      'This printer was deleted or paired with another device. This device no longer prints it.';

  @override
  String get bridgeForget => 'Remove from this device';

  @override
  String bridgeStatus(String status) {
    return 'Status: $status';
  }

  @override
  String bridgeWaiting(String count) {
    return 'Waiting: $count';
  }

  @override
  String bridgeServerUnreachable(String error) {
    return 'Server not reachable ($error); trying again.';
  }

  @override
  String bridgeServerErrorStatus(String status) {
    return 'Server error $status';
  }

  @override
  String bridgeTicketPrinted(String time) {
    return 'Ticket printed at $time';
  }

  @override
  String bridgeTicketWaits(String reason, String time) {
    return 'Ticket waits: $reason ($time)';
  }

  @override
  String bridgeTicketUnclear(String reason, String time) {
    return 'Ticket unclear: $reason ($time)';
  }

  @override
  String bridgeTestPrinted(String time) {
    return 'Test print printed at $time';
  }

  @override
  String bridgeTestWaits(String reason, String time) {
    return 'Test print waits: $reason ($time)';
  }

  @override
  String bridgeTestUnclear(String reason, String time) {
    return 'Test print unclear: $reason ($time)';
  }

  @override
  String get bridgeStateReady => 'ready';

  @override
  String get bridgeStateOffline => 'offline';

  @override
  String get bridgeStatePaperEnd => 'paper end';

  @override
  String get bridgeStateCoverOpen => 'cover open';

  @override
  String get bridgeStatePaperNearEnd => 'paper near end';

  @override
  String get bridgeStateUnknown => 'unknown';

  @override
  String get bridgeDetailNotConnected => 'USB printer not connected';

  @override
  String get bridgeReasonOffline => 'printer offline';

  @override
  String get bridgeReasonConnectionLost => 'USB connection lost while printing';

  @override
  String get bridgeReasonPaperEndPrinting => 'paper end while printing';

  @override
  String get apiNoConnection => 'No connection to the server';

  @override
  String apiErrorStatus(String status) {
    return 'Error $status';
  }

  @override
  String orderTableLabel(String table) {
    return 'Table $table';
  }

  @override
  String orderNumberTitle(String id) {
    return 'Order $id';
  }

  @override
  String get orderInvoiceStatusOpen => 'open';

  @override
  String get orderInvoiceStatusPaid => 'paid';

  @override
  String get orderInvoiceStatusCancelled => 'cancelled';

  @override
  String orderByWho(String who) {
    return 'by $who';
  }

  @override
  String orderAtStation(String station) {
    return 'at $station';
  }

  @override
  String get orderVoided => 'Voided';

  @override
  String get orderCancelled => 'Cancelled';

  @override
  String orderFieldRequired(String label) {
    return '$label is required';
  }

  @override
  String get orderNoConnection =>
      'No connection to the server. Orders cannot be sent until it is back.';

  @override
  String get orderSendMaybeFailed =>
      'Connection lost: the order may or may not have arrived. Sending again is safe and cannot create a second order.';

  @override
  String get orderTableInvalid => '1 to 10 letters or digits';

  @override
  String orderNoteTitle(String item) {
    return 'Note for $item';
  }

  @override
  String get orderNote => 'Note';

  @override
  String get orderChooseATable => 'Choose a table';

  @override
  String get orderChooseACustomer => 'Choose a customer';

  @override
  String orderForTable(String table) {
    return 'Order for table $table';
  }

  @override
  String orderForCustomer(String name) {
    return 'Order for $name';
  }

  @override
  String get orderPlain => 'Order';

  @override
  String orderSentMessage(String what, String send) {
    String _temp0 = intl.Intl.selectLogic(send, {
      'send': 'sent',
      'confirm': 'confirmed',
      'sell': 'sold',
      'other': 'done',
    });
    return '$what $_temp0';
  }

  @override
  String orderSentInvoiceFailed(String what, String send, String error) {
    String _temp0 = intl.Intl.selectLogic(send, {
      'send': 'sent',
      'confirm': 'confirmed',
      'sell': 'sold',
      'other': 'done',
    });
    return '$what $_temp0, but the invoice was not issued: $error. Issue it from the history.';
  }

  @override
  String orderInvoiceIssued(String number) {
    return 'Invoice $number issued';
  }

  @override
  String orderInvoiceIssuedNoReceiptPrinter(String number) {
    return 'Invoice $number issued, but no receipt was printed: no printer has receipts switched on';
  }

  @override
  String orderInvoiceIssuedNoReceipt(String number, String error) {
    return 'Invoice $number issued, but no receipt was printed: $error';
  }

  @override
  String orderItemCount(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '$count items',
      one: '1 item',
    );
    return '$_temp0';
  }

  @override
  String get orderHideLines => 'Hide lines';

  @override
  String get orderShowLines => 'Show lines';

  @override
  String get orderTapToAdd => 'Tap items to add them.';

  @override
  String get orderTotal => 'Total';

  @override
  String orderSending(String send) {
    return '$send…';
  }

  @override
  String orderNothingToSend(String send) {
    return 'Nothing to $send';
  }

  @override
  String orderSendAndInvoiceCount(String send, int count) {
    return '$send and invoice ($count)';
  }

  @override
  String orderSendCount(String send, int count) {
    return '$send ($count)';
  }

  @override
  String orderSendOnly(String send) {
    return '$send only, invoice later';
  }

  @override
  String orderSendAndInvoice(String send) {
    return '$send and invoice';
  }

  @override
  String get orderChooseTable => 'Choose table';

  @override
  String get orderChange => 'Change';

  @override
  String get orderTableUnknown => 'Table?';

  @override
  String orderCustomerTooltip(String name) {
    return 'Customer: $name';
  }

  @override
  String get orderTable => 'Table';

  @override
  String orderSwitchTitle(String from, int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '$count items',
      one: '1 item',
    );
    return 'Table $from has $_temp0';
  }

  @override
  String orderSwitchQuestion(String from, String to) {
    return 'Take them along to table $to, or leave them at table $from?';
  }

  @override
  String orderSwitchLeave(String from) {
    return 'Leave at table $from';
  }

  @override
  String orderSwitchTake(String to) {
    return 'Take along to table $to';
  }

  @override
  String get orderOneLess => 'One less';

  @override
  String get orderOneMore => 'One more';

  @override
  String get orderRemove => 'Remove';

  @override
  String get orderCustomer => 'Customer';

  @override
  String get orderCustomerOptional => 'Customer (optional)';

  @override
  String get orderNoCustomer => 'No customer';

  @override
  String orderCustomerWithNumber(String name, String number) {
    return '$name (No. $number)';
  }

  @override
  String get orderReason => 'Reason';

  @override
  String orderCancelLineTitle(String qty, String name) {
    return 'Cancel $qty × $name?';
  }

  @override
  String get orderCancelLine => 'Cancel line';

  @override
  String orderVoidTableTitle(String table) {
    return 'Void the order for table $table?';
  }

  @override
  String orderVoidCustomerTitle(String name) {
    return 'Void the order of $name?';
  }

  @override
  String get orderVoidThisTitle => 'Void this order?';

  @override
  String get orderVoidOrder => 'Void order';

  @override
  String orderSentInfo(String date, String time, String waiter) {
    return 'Sent $date $time by $waiter';
  }

  @override
  String orderTicketUnclear(String ticket, String error) {
    return '$ticket unclear: $error';
  }

  @override
  String orderTicketFailed(String ticket, String error) {
    return '$ticket failed: $error';
  }

  @override
  String get orderCheckTickets =>
      'Check the tickets at the printer. Reprint only if it is missing.';

  @override
  String get orderFixPrinter => 'Fix the printer, then reprint the ticket.';

  @override
  String get orderReprint => 'Reprint';

  @override
  String get orderNotInvoiced => 'Not invoiced';

  @override
  String orderInvoiceLabel(String invoice) {
    return 'Invoice $invoice';
  }

  @override
  String get orderIssueInvoice => 'Issue invoice';

  @override
  String get orderOpenInvoice => 'Open invoice';

  @override
  String get orderTickets => 'Tickets';

  @override
  String get orderTicketName => 'Ticket';

  @override
  String orderPrinterTicket(String printer) {
    return '$printer ticket';
  }

  @override
  String get orderStorno => 'STORNO';

  @override
  String orderPrinterStorno(String printer) {
    return '$printer STORNO';
  }

  @override
  String get orderReprintName => 'Reprint';

  @override
  String orderPrinterReprint(String printer) {
    return '$printer reprint';
  }

  @override
  String get orderTicketReprinted => 'reprinted';

  @override
  String get orderTicketFoundPrinted => 'found printed';

  @override
  String orderTicketWaiting(String reason) {
    return 'Waiting: $reason';
  }

  @override
  String get orderTicketPrinting => 'Printing…';

  @override
  String get orderTicketPrinted => 'Printed';

  @override
  String orderTicketUnclearStatus(String error) {
    return 'Unclear: $error';
  }

  @override
  String orderTicketFailedStatus(String error) {
    return 'Failed: $error';
  }

  @override
  String get historySelectTime => 'Select time';

  @override
  String get historyUseSelectedTime => 'Use selected time';

  @override
  String historyDownloaded(String file) {
    return 'Downloaded $file';
  }

  @override
  String get historyPreviousDay => 'Previous day';

  @override
  String get historyNextDay => 'Next day';

  @override
  String get historyToday => 'Today';

  @override
  String get historyExportCsv => 'Export as CSV';

  @override
  String get historySelectTable => 'Select table';

  @override
  String get historyTime => 'Time';

  @override
  String historyAmount(String currency) {
    return 'Amount ($currency)';
  }

  @override
  String get historyClearFilters => 'Clear filters';

  @override
  String get historyEmpty => 'No orders sent on this day.';

  @override
  String get historyNoMatch => 'No orders match the filters.';

  @override
  String get historyNoTables => 'No active tables.';

  @override
  String historyTicketFailed(String error) {
    return 'Ticket failed: $error';
  }

  @override
  String historyTicketUnclear(String error) {
    return 'Ticket unclear: $error';
  }

  @override
  String historyTicketWaiting(String error) {
    return 'Ticket waiting: $error';
  }

  @override
  String get historyNotInvoiced => 'not invoiced';

  @override
  String get historyTicketFailedShort => 'Ticket failed';

  @override
  String get historyTicketUnclearShort => 'Ticket unclear';

  @override
  String get historyPrinting => 'Printing';

  @override
  String get tablePickerAll => 'All';

  @override
  String get tablePickerFavorite => 'Favorite group';

  @override
  String get tablePickerMakeFavorite => 'Make this group my favorite';

  @override
  String get menuEmpty => 'The menu is empty.';

  @override
  String get menuAll => 'All';

  @override
  String get menuProductsPerRow => 'Products per row';

  @override
  String get menuAuto => 'Auto';

  @override
  String menuDuration(String minutes) {
    return '$minutes min';
  }

  @override
  String get customerTitle => 'Customer';

  @override
  String get customerSearchHint => 'Name, number, phone, or email';

  @override
  String get customerNoneFound => 'No customers found.';

  @override
  String customerNumberShort(String number) {
    return 'No. $number';
  }

  @override
  String get customerNew => 'New customer';

  @override
  String get customerFirstName => 'First name';

  @override
  String get customerLastName => 'Last name';

  @override
  String get customerPhone => 'Phone';

  @override
  String get customerEmail => 'Email';

  @override
  String get customerStreet => 'Street';

  @override
  String get customerPostalCode => 'Postal code';

  @override
  String get customerCity => 'City';

  @override
  String get customerNote => 'Note';

  @override
  String get customerNameRequired => 'First name or last name is required';

  @override
  String customerEditTitle(String name) {
    return 'Edit $name';
  }

  @override
  String get customerDuplicateTitle => 'This customer may already exist';

  @override
  String get customerDuplicateHint =>
      'Tap a customer to use it, or create a new one anyway.';

  @override
  String get customerCreateAnyway => 'Create new anyway';

  @override
  String get customerShowInactive => 'Show inactive customers';

  @override
  String get customerInactive => 'inactive';

  @override
  String customerDeleteTitle(String name) {
    return 'Delete $name?';
  }

  @override
  String get customerDeleteText =>
      'A customer without orders is removed. A customer with orders is anonymized: name and contact details are removed, issued invoices keep their copy for the retention period.';

  @override
  String get customerAnonymized => 'Customer anonymized';

  @override
  String customerSaved(String name) {
    return 'Saved $name';
  }

  @override
  String get customerDeactivate => 'Deactivate';

  @override
  String get customerReactivate => 'Reactivate';

  @override
  String get customerExport => 'Export data';

  @override
  String customerNumberLine(String number) {
    return 'Customer no. $number';
  }

  @override
  String get customerInvoices => 'Invoices';

  @override
  String customerRevenue(String currency, String amount) {
    return 'Revenue $currency $amount';
  }

  @override
  String get customerNoInvoices => 'No invoices yet.';

  @override
  String get invoiceStatusOpen => 'open';

  @override
  String get invoiceStatusPaid => 'paid';

  @override
  String get invoiceStatusCancelled => 'cancelled';

  @override
  String get invoicesFilterAll => 'all';

  @override
  String get invoicesPrevMonth => 'Previous month';

  @override
  String get invoicesNextMonth => 'Next month';

  @override
  String get invoicesSearchHint => 'Number or customer';

  @override
  String get invoicesEmpty => 'No invoices.';

  @override
  String get invoiceMonthJanuary => 'January';

  @override
  String get invoiceMonthFebruary => 'February';

  @override
  String get invoiceMonthMarch => 'March';

  @override
  String get invoiceMonthApril => 'April';

  @override
  String get invoiceMonthMay => 'May';

  @override
  String get invoiceMonthJune => 'June';

  @override
  String get invoiceMonthJuly => 'July';

  @override
  String get invoiceMonthAugust => 'August';

  @override
  String get invoiceMonthSeptember => 'September';

  @override
  String get invoiceMonthOctober => 'October';

  @override
  String get invoiceMonthNovember => 'November';

  @override
  String get invoiceMonthDecember => 'December';

  @override
  String get invoiceReason => 'Reason';

  @override
  String get invoiceMarkedPaid => 'Marked as paid';

  @override
  String invoiceCancelTitle(String number) {
    return 'Cancel invoice $number?';
  }

  @override
  String get invoiceCancelAction => 'Cancel invoice';

  @override
  String get invoiceCancelled => 'Invoice cancelled';

  @override
  String invoiceUndoTitle(String number) {
    return 'Set $number back to open?';
  }

  @override
  String get invoiceUndoPayment => 'Undo payment';

  @override
  String get invoicePaymentRemoved => 'Payment removed';

  @override
  String get invoiceTitle => 'Invoice';

  @override
  String invoiceTitleNumber(String number) {
    return 'Invoice $number';
  }

  @override
  String invoiceCancelledBy(String name, String reason) {
    return 'Cancelled by $name: $reason';
  }

  @override
  String invoiceCancelledReason(String reason) {
    return 'Cancelled: $reason';
  }

  @override
  String invoiceTotal(String currency) {
    return 'Total $currency';
  }

  @override
  String invoiceVatNumber(String uid) {
    return 'VAT no. $uid';
  }

  @override
  String invoiceVatRow(String rate, String vat, String net) {
    return 'VAT $rate %: $vat (net $net)';
  }

  @override
  String invoicePaidOn(String date, String method, String user) {
    return 'Paid on $date by $method (recorded by $user)';
  }

  @override
  String invoiceRemovedPayment(
    String method,
    String date,
    String reason,
    String user,
  ) {
    return 'Removed payment: $method, $date – $reason ($user)';
  }

  @override
  String get invoiceNoReceipt =>
      'No receipt printed: no printer has receipts switched on';

  @override
  String get invoiceCopySent => 'Copy sent to the receipt printer';

  @override
  String invoiceSaved(String name) {
    return 'Saved $name';
  }

  @override
  String get invoicePrintCopy => 'Print copy';

  @override
  String get invoiceDownloadPdf => 'Download PDF';

  @override
  String get invoiceMarkPaid => 'Mark as paid';

  @override
  String get paymentCash => 'Cash';

  @override
  String get paymentCard => 'Card';

  @override
  String get paymentTwint => 'TWINT';

  @override
  String get paymentBankTransfer => 'Bank transfer';

  @override
  String get invoiceWithoutCustomer => 'Ohne Kunde';

  @override
  String get invoiceReceiptPrinted => 'Receipt printed';

  @override
  String get invoiceReceiptWaiting => 'Receipt waiting';

  @override
  String invoiceReceiptWaitingReason(String reason) {
    return 'Receipt waiting: $reason';
  }

  @override
  String get invoiceReceiptPrinting => 'Receipt printing';

  @override
  String get invoiceReceiptUnclear =>
      'Receipt unclear: check the receipt and print a copy if needed';

  @override
  String invoiceReceiptFailed(String error) {
    return 'Receipt failed: $error';
  }

  @override
  String get invoiceReceiptUnknownError => 'unknown error';

  @override
  String invoiceReceiptOnPrinter(String printer, String status) {
    return '$printer: $status';
  }

  @override
  String get adminMenuAddCategory => 'Add category';

  @override
  String get adminMenuRenameCategory => 'Rename category';

  @override
  String adminMenuDeleteItemTitle(String name) {
    return 'Delete $name?';
  }

  @override
  String adminMenuDeleteItemText(String item, String items) {
    String _temp0 = intl.Intl.selectLogic(items, {
      'other':
          'The $item is removed for good. This is only possible if it was never ordered.',
    });
    return '$_temp0';
  }

  @override
  String adminMenuAddItem(String item, String items) {
    String _temp0 = intl.Intl.selectLogic(items, {'other': 'Add $item'});
    return '$_temp0';
  }

  @override
  String adminMenuInactiveHint(String itemsLower, String items) {
    String _temp0 = intl.Intl.selectLogic(items, {
      'other': 'Inactive $itemsLower are not offered when taking orders',
    });
    return '$_temp0';
  }

  @override
  String get adminMenuCategories => 'Categories';

  @override
  String get adminMenuRename => 'Rename';

  @override
  String get adminMenuStart => 'Add a category to start.';

  @override
  String get adminMenuCategoryEmpty => 'No items in this category yet.';

  @override
  String get adminMenuInactive => 'inactive';

  @override
  String adminMenuCannotDelete(String name) {
    return 'Cannot delete $name';
  }

  @override
  String get adminMenuDeactivateInstead => 'Deactivate instead';

  @override
  String get adminMenuName => 'Name';

  @override
  String get adminMenuReplaceImage => 'Replace image';

  @override
  String get adminMenuChooseImage => 'Choose image';

  @override
  String get adminMenuRemoveImage => 'Remove image';

  @override
  String get adminMenuImageFormats => 'JPEG, PNG or WebP, max. 5 MB';

  @override
  String get adminMenuTileColour => 'Tile colour without image';

  @override
  String adminMenuEditItem(String name) {
    return 'Edit $name';
  }

  @override
  String get adminMenuPrice => 'Price';

  @override
  String get adminMenuDuration => 'Duration (optional)';

  @override
  String get adminMenuMinutes => 'min';

  @override
  String get adminMenuVatRate => 'VAT rate';

  @override
  String get adminMenuCategory => 'Category';

  @override
  String get adminMenuDescription => 'Short description (optional)';

  @override
  String get adminMenuActive => 'Active';

  @override
  String get adminMenuColourAutomatic => 'Automatic';

  @override
  String adminMenuColourNumber(int number) {
    return 'Colour $number';
  }

  @override
  String staffPinWasReset(String name) {
    return 'PIN for $name was reset';
  }

  @override
  String get staffAdd => 'Add staff';

  @override
  String staffRoleInText(String roleLower, String role) {
    String _temp0 = intl.Intl.selectLogic(role, {'other': '$roleLower'});
    return '$_temp0';
  }

  @override
  String get staffInactive => 'inactive';

  @override
  String get staffResetPin => 'Reset PIN';

  @override
  String staffEdit(String name) {
    return 'Edit $name';
  }

  @override
  String get staffUsername => 'Username';

  @override
  String get staffDisplayName => 'Display name';

  @override
  String get staffPin => 'PIN (4–8 digits)';

  @override
  String get staffStationPrinters => 'Printers this station shows';

  @override
  String get staffActive => 'Active';

  @override
  String get staffInactiveHint => 'Inactive staff cannot log in';

  @override
  String staffResetPinFor(String name) {
    return 'Reset PIN for $name';
  }

  @override
  String get staffNewPin => 'New PIN (4–8 digits)';

  @override
  String get roleAdmin => 'Admin';

  @override
  String get roleStation => 'Station';

  @override
  String adminTablesDeleteGroupTitle(String name) {
    return 'Delete group $name?';
  }

  @override
  String get adminTablesDeleteGroupText =>
      'Its tables are kept without a group.';

  @override
  String adminTablesDeleteTitle(String number) {
    return 'Delete table $number?';
  }

  @override
  String get adminTablesDeleteText =>
      'Orders already sent keep their table number.';

  @override
  String adminTablesDeleteCount(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '$count tables',
      one: '1 table',
    );
    return 'Delete $_temp0?';
  }

  @override
  String get adminTablesNoGroup => 'No group';

  @override
  String adminTablesCount(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '$count tables',
      one: '1 table',
      zero: 'No tables',
    );
    return '$_temp0';
  }

  @override
  String get adminTablesMoveUp => 'Move up';

  @override
  String get adminTablesMoveDown => 'Move down';

  @override
  String get adminTablesDeleteGroup => 'Delete group';

  @override
  String get adminTablesCollapse => 'Collapse';

  @override
  String get adminTablesExpand => 'Expand';

  @override
  String get adminTablesCollapseAll => 'Collapse all';

  @override
  String get adminTablesExpandAll => 'Expand all';

  @override
  String adminTablesTable(String number) {
    return 'Table $number';
  }

  @override
  String get adminTablesInactive => 'inactive';

  @override
  String get adminTablesSelectHint => 'Tap tables or a group to select them';

  @override
  String get adminTablesSelect => 'Select';

  @override
  String get adminTablesAddGroup => 'Add group';

  @override
  String adminTablesSelected(int count) {
    return '$count selected';
  }

  @override
  String adminTablesDeleteSelected(int count) {
    return 'Delete $count';
  }

  @override
  String get adminTablesAdd => 'Add table';

  @override
  String get adminTablesEmpty =>
      'No tables yet. Waiters type the table by hand until you add some.';

  @override
  String adminTablesEdit(String number) {
    return 'Edit table $number';
  }

  @override
  String get adminTablesNumber => 'Number';

  @override
  String get adminTablesNumberHelper => 'Shown on orders and tickets';

  @override
  String get adminTablesNameOptional => 'Name (optional)';

  @override
  String get adminTablesNameHint => 'e.g. Terrace window';

  @override
  String get adminTablesGroup => 'Group';

  @override
  String get adminTablesActive => 'Active';

  @override
  String get adminTablesInactiveHint =>
      'Inactive tables are hidden from waiters';

  @override
  String adminTablesRenameGroup(String name) {
    return 'Rename group $name';
  }

  @override
  String get adminTablesName => 'Name';

  @override
  String get adminTablesGroupNameHint => 'e.g. Row 1 or Terrace';

  @override
  String get printerNoUsbConnected =>
      'No USB printer is connected to this device';

  @override
  String get printerWhichUsb => 'Which USB printer?';

  @override
  String printerPairedWithDevice(String name) {
    return '$name is paired with this device';
  }

  @override
  String get printerUsbPrinters => 'USB printers';

  @override
  String get printerUsbOnThisDevice => 'USB printer on this device';

  @override
  String get printerUsbPrintersOnThisDevice => 'USB printers on this device';

  @override
  String get printerUsbNone => 'No USB printer connected or allowed yet';

  @override
  String printerPairedName(String name) {
    return 'Paired: $name';
  }

  @override
  String get printerUsbKeepRunning =>
      'Paired USB printers print automatically while this app is running. Keep the app in the foreground; hidden browser tabs may delay printing.';

  @override
  String get printerOpenBridge => 'Open print bridge';

  @override
  String printerTestSent(String name) {
    return 'Test print sent to $name';
  }

  @override
  String printerTestFailed(String name, String error) {
    return 'Test print on $name failed: $error';
  }

  @override
  String get printerAdd => 'Add printer';

  @override
  String get printerFindInNetwork => 'Find printers in the network';

  @override
  String get printerNeedsDevice => 'Printing needs a device in the restaurant';

  @override
  String get printerCloudHint =>
      'This installation runs in the cloud and cannot search for network printers. USB printers paired to a running device remain available to this business and can be test-printed here.';

  @override
  String printerNotPrinted(String categories) {
    return 'Not printed: $categories';
  }

  @override
  String get printerNotPrintedHint =>
      'No active printer prints these categories. Assign them to a printer if their tickets are needed.';

  @override
  String get printerInactive => 'inactive';

  @override
  String get printerPairedHere => 'Paired with this device';

  @override
  String get printerPairedElsewhere => 'Paired with another device';

  @override
  String get printerStationNeverConnected => 'never connected';

  @override
  String printerStationLastSeen(String time) {
    return 'last seen $time';
  }

  @override
  String printerStatusLine(String status) {
    return 'Status: $status';
  }

  @override
  String get printerStateReady => 'ready';

  @override
  String get printerStateOffline => 'offline';

  @override
  String get printerStatePaperEnd => 'paper end';

  @override
  String get printerStateCoverOpen => 'cover open';

  @override
  String get printerStatePaperNearEnd => 'paper near end';

  @override
  String get printerStateUnknown => 'unknown';

  @override
  String get printerTest => 'Test';

  @override
  String printerPrintsTickets(String categories) {
    return 'Tickets: $categories';
  }

  @override
  String get printerNoCategories => 'no categories';

  @override
  String get printerReceipts => 'Receipts';

  @override
  String get printerPrintsNothing => 'Prints nothing';

  @override
  String printerEdit(String name) {
    return 'Edit $name';
  }

  @override
  String get printerName => 'Name';

  @override
  String get printerNameHint => 'e.g. Kitchen';

  @override
  String get printerTickets => 'Tickets';

  @override
  String get printerTicketsHint =>
      'Prints the lines of the selected categories';

  @override
  String get printerReceiptsHint => 'Prints invoice receipts';

  @override
  String get printerActive => 'Active';

  @override
  String printerConnectionValue(String connection) {
    return 'Connection: $connection';
  }

  @override
  String get printerConnectionFromNewerApp =>
      'Set up with a newer app; it stays as it is.';

  @override
  String get printerConnection => 'Connection';

  @override
  String get printerConnectionEscpos => 'ESC/POS in the network';

  @override
  String get printerConnectionUsb => 'USB on a device';

  @override
  String get printerAddress => 'Address';

  @override
  String get printerAddressHint => 'e.g. 192.168.1.50';

  @override
  String get printerDeviceId => 'ePOS device ID';

  @override
  String get printerPort => 'Port';

  @override
  String get printerUsbOnADevice => 'USB printer on a device';

  @override
  String get printerUsbBridgeHint =>
      'Prints while the Print bridge screen is open on that device.';

  @override
  String get printerPairAgain => 'Pair again';

  @override
  String get printerPaperWidth => 'Paper width';

  @override
  String get printerPaper80 => '80 mm (48 characters)';

  @override
  String get printerPaper58 => '58 mm (32 characters)';

  @override
  String get printerAddressPublic =>
      'This address is not in a local network. Check for a typo, e.g. 192.1.168.x instead of 192.168.1.x.';

  @override
  String printerAddressInUse(String names, int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: 'use',
      one: 'uses',
    );
    return '$names already $_temp0 this address.';
  }

  @override
  String get printerNoCategoriesYet =>
      'No categories yet. Create them in the menu first.';

  @override
  String printerDeleteTitle(String name) {
    return 'Delete $name?';
  }

  @override
  String get printerDeleteText =>
      'Tickets it already printed keep its name. Its categories are no longer printed unless another printer has them.';

  @override
  String printerAddedAs(String name) {
    return 'Added as $name';
  }

  @override
  String get printerEposReady => 'ePOS-Print ready';

  @override
  String get printerEscposReady => 'ESC/POS ready (port 9100)';

  @override
  String get printerEposOff =>
      'Epson printer, ePOS-Print off: enable it in its web configuration, then search again';

  @override
  String get printerOpenSetup => 'Open setup';

  @override
  String get printerNotAnswering => 'Not answering';

  @override
  String get printerNotEpson => 'Not an Epson printer';

  @override
  String get printerReasonNoConnection => 'no connection';

  @override
  String get printerReasonNoAnswerInTime => 'no answer in time';

  @override
  String get printerReasonNotEpson => 'not an Epson printer';

  @override
  String get printerNetwork => 'Network';

  @override
  String get printerNetworkHint =>
      'This device\'s network, e.g. 192.168.1, or one printer address';

  @override
  String get printerSearch => 'Search';

  @override
  String printerSearchSlow(int count) {
    return '$count answered slowly';
  }

  @override
  String printerSearchChecked(String address, String seconds) {
    return 'Checked $address in $seconds s';
  }

  @override
  String printerSearchSearched(String network, String seconds) {
    return 'Searched $network.x in $seconds s';
  }

  @override
  String get printerFindPrinters => 'Find printers';

  @override
  String get printerSearching => 'Searching… nothing is printed';

  @override
  String printerSearchEmpty(String network) {
    return 'No printers found in $network.x.';
  }

  @override
  String get printerFixedIpHint =>
      'Reserve a fixed IP for each printer in the router, so its address does not change.';

  @override
  String printerOpenTicketsDeleteTitle(String name) {
    return 'Delete $name';
  }

  @override
  String printerOpenTicketsDeactivateTitle(String name) {
    return 'Deactivate $name';
  }

  @override
  String printerOpenTicketsCount(String name, int count, int unclear) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '$count open tickets',
      one: '1 open ticket',
    );
    String _temp1 = intl.Intl.pluralLogic(
      unclear,
      locale: localeName,
      other: ' ($unclear unclear)',
      zero: '',
    );
    return '$name has $_temp0$_temp1.';
  }

  @override
  String get printerOpenTicketsBeforeDelete =>
      'Before it is deleted, choose what happens to them.';

  @override
  String get printerOpenTicketsBeforeDeactivate =>
      'An inactive printer prints nothing, so choose what happens to them.';

  @override
  String get printerRedirectTo => 'Redirect to';

  @override
  String get printerRedirectHint =>
      'Redirect: waiting tickets print there with its name and next numbers. Unclear tickets move there without printing; its stations ask whether they were printed.';

  @override
  String get printerOnlyDiscard =>
      'No other printer is active, so the tickets can only be discarded.';

  @override
  String get printerDiscardHintDelete =>
      'Discard: waiting tickets are marked failed with \"printer was deleted\".';

  @override
  String printerDiscardHintDeactivate(String name) {
    return 'Discard: waiting tickets are marked failed with \"no active printer\". Unclear tickets stay with $name.';
  }

  @override
  String get printerUnclearCannotDiscard =>
      'Unclear tickets cannot be discarded: choose a target printer, or resolve them at the station first.';

  @override
  String get printerDiscard => 'Discard';

  @override
  String get printerRedirect => 'Redirect';

  @override
  String get featureTables => 'Tables';

  @override
  String get featureStations => 'Stations';

  @override
  String get featureCustomers => 'Customers';

  @override
  String get featureInvoices => 'Invoices';

  @override
  String get featureSalesReport => 'Sales report';

  @override
  String get featureInventory => 'Inventory';

  @override
  String get featureHelpTables =>
      'Orders belong to a table; table administration';

  @override
  String get featureHelpStations => 'Station accounts with their ticket view';

  @override
  String get featureHelpCustomers =>
      'Customer records; orders can have a customer';

  @override
  String get featureHelpInvoices =>
      'Invoices, receipts, and PDFs, with or without customer';

  @override
  String get featureHelpSalesReport => 'Monthly sales report and Excel export';

  @override
  String get featureHelpInventory =>
      'Stock per item, sold-out items, goods receipts, and stock counts';

  @override
  String featureNeeds(String feature) {
    return 'Needs $feature';
  }

  @override
  String featureSwitchOffFirst(String feature) {
    return 'Switch off $feature first';
  }

  @override
  String featureSwitchOffTitle(String feature) {
    return 'Switch off $feature?';
  }

  @override
  String get featureSwitchOffMessage =>
      'Its functions are hidden on all devices, but all data is kept. You can switch it on again at any time.';

  @override
  String get featureSwitchOffAction => 'Switch off';

  @override
  String get templateEvent => 'Event';

  @override
  String get templateRestaurant => 'Restaurant';

  @override
  String get templateSalon => 'Salon';

  @override
  String get templateCounter => 'Counter sales';

  @override
  String get templateCustom => 'Custom';

  @override
  String templateApplyTitle(String template) {
    return 'Apply the template $template?';
  }

  @override
  String get templateApplyMessage =>
      'Sets the features and terms of this template. Data such as orders, invoices, and customers stays unchanged. All devices show the new functions after their next refresh.';

  @override
  String get templateApplyAction => 'Apply';

  @override
  String get languageTitle => 'Language';

  @override
  String get languageHelp =>
      'The language of the apps, receipts, and invoices of this business. Applies after saving.';

  @override
  String get languageReadOnlyHelp => 'Only an admin can change the language.';

  @override
  String settingsLoggedInAs(String name) {
    return 'Logged in as $name';
  }

  @override
  String get settingsFieldBusinessName => 'Business name';

  @override
  String get settingsFieldStreet => 'Street';

  @override
  String get settingsFieldPostalCode => 'Postal code';

  @override
  String get settingsFieldCity => 'City';

  @override
  String get settingsFieldPhone => 'Phone';

  @override
  String get settingsFieldEmail => 'Email';

  @override
  String get settingsFieldWebsite => 'Website';

  @override
  String get settingsFieldIban => 'IBAN';

  @override
  String get settingsFieldAccountHolder => 'Account holder';

  @override
  String get settingsFieldVatUid => 'VAT number (UID)';

  @override
  String get settingsSaved => 'Settings saved';

  @override
  String get settingsLogoTitle => 'Logo';

  @override
  String get settingsLogoHelp =>
      'PNG, JPEG, or WebP, at most 5 MB. Shown on the A4 invoice PDF for invoices issued from now on. On paper it prints in black and white; a black-and-white version prints best.';

  @override
  String get settingsLogoUpload => 'Upload logo';

  @override
  String get settingsLogoReplace => 'Replace';

  @override
  String get settingsLogoRemove => 'Remove';

  @override
  String get settingsLogoOnTickets => 'Logo on tickets';

  @override
  String get settingsLogoOnTicketsHelp =>
      'Kitchen, bar, and STORNO tickets print the logo below the ticket number. Check it with a test print.';

  @override
  String get settingsLogoOnReceipts => 'Logo on receipts';

  @override
  String get settingsLogoOnReceiptsHelp =>
      'Invoice receipts print the logo above the business name.';

  @override
  String get settingsTermsSaved => 'Terms saved';

  @override
  String get settingsTemplateTitle => 'Business template';

  @override
  String settingsTemplateCurrent(String template) {
    return 'Current: $template. A template sets features and terms; you can adjust both afterwards.';
  }

  @override
  String get settingsFeaturesTitle => 'Features';

  @override
  String get settingsTermsTitle => 'Terms';

  @override
  String get settingsTermsHelp =>
      'How the apps name these things. Stored roles do not change.';

  @override
  String get settingsTermWaiter => 'Waiter role';

  @override
  String get settingsTermItems => 'Menu items';

  @override
  String get settingsTermSend => 'Sending an order';

  @override
  String get settingsTermsSave => 'Save terms';

  @override
  String get settingsCurrencyTitle => 'Currency';

  @override
  String get settingsCurrencyHelp =>
      'Used throughout the app, invoices, receipts, and reports. Amounts use two decimal places; no currency conversion is performed.';

  @override
  String get settingsCurrencyLocked =>
      'Locked after the first order is sent to protect existing orders and invoices.';

  @override
  String get settingsCurrencyChoose => 'Choose currency';

  @override
  String get settingsCurrencySearch => 'Search currencies';

  @override
  String get settingsCurrencyNone => 'No currencies found';

  @override
  String get settingsDetailsTitle => 'Business details';

  @override
  String get settingsDetailsHelp =>
      'Shown on every invoice. Name, street, postal code, and city are required.';

  @override
  String get settingsDetailsHelpNoInvoices =>
      'Only needed while invoices are on.';

  @override
  String get settingsVat => 'Show VAT on invoices';

  @override
  String get settingsVatHelp => 'Applies to invoices issued from now on.';

  @override
  String get reportPrevMonth => 'Previous month';

  @override
  String get reportNextMonth => 'Next month';

  @override
  String get reportDateRange => 'Date range';

  @override
  String get reportExcel => 'Excel';

  @override
  String reportSaved(String name) {
    return 'Saved $name';
  }

  @override
  String get reportTabDays => 'Days';

  @override
  String get reportTabServices => 'Services';

  @override
  String get reportTabCustomers => 'Customers';

  @override
  String reportInvoiceCount(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '$count invoices',
    );
    return '$_temp0';
  }

  @override
  String reportCustomerNumber(String number, String invoices) {
    return 'No. $number · $invoices';
  }

  @override
  String reportRevenue(String currency) {
    return 'Revenue $currency';
  }

  @override
  String get reportInvoices => 'Invoices';

  @override
  String reportPaid(String currency) {
    return 'Paid $currency';
  }

  @override
  String reportOpen(String currency) {
    return 'Open $currency';
  }

  @override
  String reportPaidBy(String methods) {
    return 'Paid by: $methods';
  }

  @override
  String reportVat(
    String rate,
    String currency,
    String vat,
    String net,
    String gross,
  ) {
    return 'VAT $rate %: $currency $vat (net $currency $net, gross $currency $gross)';
  }

  @override
  String get reportMethodCash => 'Cash';

  @override
  String get reportMethodCard => 'Card';

  @override
  String get reportMethodTwint => 'TWINT';

  @override
  String get reportMethodBankTransfer => 'Bank transfer';

  @override
  String get exportTitle => 'Export orders as CSV';

  @override
  String exportFrom(String date) {
    return 'From $date';
  }

  @override
  String exportTo(String date) {
    return 'To $date';
  }

  @override
  String get exportStatusSent => 'Sent';

  @override
  String get exportStatusVoided => 'Voided';

  @override
  String get exportStatusAll => 'All';

  @override
  String get exportDownload => 'Download';

  @override
  String get printerUsbUnsupported =>
      'USB printers need Chrome or Edge on a computer, or the Android app.';

  @override
  String get authTrialEnded =>
      'The trial of this business has ended. The contact person has received an e-mail with the next steps.';

  @override
  String get authRegisterBusiness => 'Register a new business';

  @override
  String trialDaysLeft(int days, String date) {
    String _temp0 = intl.Intl.pluralLogic(
      days,
      locale: localeName,
      other: '$days trial days left, until $date',
      one: '1 trial day left, until $date',
      zero: 'Last trial day: $date',
    );
    return '$_temp0';
  }

  @override
  String get trialDetailsByEmail => 'Details were sent by e-mail.';

  @override
  String get trialRequestLicense => 'Request a licence';

  @override
  String get homeSectionInventory => 'Inventory';

  @override
  String inventoryLowCount(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '$count items low',
      one: '1 item low',
      zero: 'No items low',
    );
    return '$_temp0';
  }

  @override
  String get inventoryFilterLow => 'Low stock';

  @override
  String get inventoryJournal => 'Journal';

  @override
  String get inventoryNotTracked => 'Not tracked';

  @override
  String inventoryStock(String stock) {
    return 'Stock $stock';
  }

  @override
  String inventoryStockMin(String stock, String min) {
    return 'Stock $stock · minimum $min';
  }

  @override
  String get inventoryLow => 'Low';

  @override
  String get inventoryEmpty => 'No items yet';

  @override
  String get inventoryNoLowItems => 'No items are low';

  @override
  String get inventorySelectItem => 'Select an item';

  @override
  String get inventoryTrack => 'Track stock';

  @override
  String get inventoryUntrack => 'Stop tracking';

  @override
  String inventoryUntrackTitle(String item) {
    return 'Stop tracking $item?';
  }

  @override
  String get inventoryUntrackMessage =>
      'The item becomes unlimited again. The journal is kept; tracking it again needs a new starting stock.';

  @override
  String get inventoryEditMin => 'Minimum stock';

  @override
  String get inventoryReceipt => 'Goods receipt';

  @override
  String get inventoryCount => 'Stock count';

  @override
  String get inventoryStartStock => 'Starting stock';

  @override
  String get inventoryMinOptional => 'Minimum stock (optional)';

  @override
  String get inventoryQty => 'Pieces';

  @override
  String get inventoryNoteOptional => 'Note (optional)';

  @override
  String get inventoryCounted => 'Counted stock';

  @override
  String get inventoryReason => 'Reason';

  @override
  String get inventoryReasonRequired => 'Enter a reason';

  @override
  String inventoryWholeNumber(String min) {
    return 'Enter a whole number from $min to 99 999';
  }

  @override
  String get inventoryKindStart => 'Start of tracking';

  @override
  String get inventoryKindReceipt => 'Goods receipt';

  @override
  String get inventoryKindCount => 'Stock count';

  @override
  String get inventoryKindSale => 'Sale';

  @override
  String get inventoryKindCancel => 'Cancellation';

  @override
  String inventoryOrderRef(String id) {
    return 'Order $id';
  }

  @override
  String inventoryJournalOf(String item) {
    return 'Journal: $item';
  }

  @override
  String get inventoryJournalAll => 'Journal of all items';

  @override
  String get inventoryNoMovements => 'No entries in this period';

  @override
  String get menuSoldOut => 'Sold out';

  @override
  String orderStockLeft(String count) {
    return '$count left';
  }

  @override
  String inventoryReserved(String reserved) {
    return '$reserved reserved';
  }

  @override
  String get inventoryGuestSale => 'Guest order';

  @override
  String get featureSelfOrdering => 'Self-ordering';

  @override
  String get featureHelpSelfOrdering =>
      'Guests order and pay on their own by QR code or at an ordering monitor';

  @override
  String get featureSelfOrderingUnavailable =>
      'Not available: self-ordering is only available on hosted installations';

  @override
  String get paymentProviderTitle => 'Online payment';

  @override
  String get paymentProviderHelp =>
      'Guests pay self-orders through your own Payrexx merchant account. Refunds are made in the Payrexx dashboard.';

  @override
  String get paymentProviderName => 'Provider';

  @override
  String get paymentProviderInstance => 'Instance name';

  @override
  String get paymentProviderSecret => 'API secret';

  @override
  String get paymentProviderSecretSaved =>
      'Secret saved. Leave empty to keep it.';

  @override
  String get paymentProviderTest => 'Test credentials';

  @override
  String get paymentProviderTestOk =>
      'The payment provider accepted the credentials';

  @override
  String get paymentProviderSaved => 'Payment provider saved';

  @override
  String get adminTablesQrDownload => 'QR codes';

  @override
  String get adminTablesQrRegenerate => 'New QR code';

  @override
  String adminTablesQrRegenerateTitle(String number) {
    return 'New QR code for table $number?';
  }

  @override
  String get adminTablesQrRegenerateText =>
      'The printed QR code of this table stops working at once. Print and place the new card.';

  @override
  String adminTablesQrRegenerated(String number) {
    return 'Table $number has a new QR code';
  }

  @override
  String get counterOrderingTitle => 'Ordering at the counter';

  @override
  String get counterOrderingHelp =>
      'Guests scan the QR code card or order on a monitor in the shop and pick up at the counter.';

  @override
  String get counterOrderingQrDownload => 'Download QR code';

  @override
  String get counterOrderingMonitor => 'Open ordering monitor';

  @override
  String get guestTitle => 'Order';

  @override
  String guestTable(String number) {
    return 'Table $number';
  }

  @override
  String get guestCounterPickup => 'Pickup at the counter';

  @override
  String get guestStateNotAvailable =>
      'Self-ordering is currently not available, please order with the staff';

  @override
  String get guestStateInvalidCode =>
      'This QR code is no longer valid, please order with the staff';

  @override
  String get guestStateScanTableCode => 'Please scan the QR code on your table';

  @override
  String get guestStateOrderWithStaff => 'Please order with the staff';

  @override
  String get guestAdd => 'Add';

  @override
  String get guestSoldOut => 'Sold out';

  @override
  String get guestCart => 'Your order';

  @override
  String get guestCartEmpty => 'Your order is empty';

  @override
  String get guestTotal => 'Total';

  @override
  String get guestName => 'Your name';

  @override
  String get guestNameRequired => 'Enter your name';

  @override
  String get guestNote => 'Note';

  @override
  String get guestNoteHint => 'e.g. no olives';

  @override
  String get guestAddNote => 'Add note';

  @override
  String get guestEditNote => 'Change note';

  @override
  String guestPay(String amount) {
    return 'Pay $amount';
  }

  @override
  String guestToCart(int count, String amount) {
    return 'To your order ($count) · $amount';
  }

  @override
  String get guestPaymentCancelled =>
      'The payment was cancelled. Your order is still here, you can pay again.';

  @override
  String get guestPaymentFailed =>
      'The payment failed. Your order is still here, you can pay again.';

  @override
  String get guestExpired => 'The time to pay ran out. Please pay again.';

  @override
  String get guestWaitingForPayment => 'Waiting for the payment…';

  @override
  String get guestScanToPay => 'Scan the code with your phone to pay';

  @override
  String get guestConfirmationTitle => 'Thank you, your order is paid';

  @override
  String guestOrderNumber(int number) {
    return 'Order $number';
  }

  @override
  String guestServedAtTable(String number) {
    return 'Your order is brought to table $number';
  }

  @override
  String get guestPickupHint => 'Please pick up your order at the counter';

  @override
  String guestPaidAmount(String amount) {
    return 'Paid: $amount';
  }

  @override
  String get guestNewOrder => 'New order';

  @override
  String get guestLanguage => 'Language';

  @override
  String get guestConnectionError => 'No connection. Please try again.';

  @override
  String get historyGuestName => 'Guest name';

  @override
  String historyGuestOrder(String name) {
    return 'Guest: $name';
  }

  @override
  String get historyGuestMark => 'Self-order, paid online';

  @override
  String get historyUnprintedGuestTitle => 'Paid guest orders not printed';

  @override
  String get homeSectionFloorPlan => 'Floor plan';

  @override
  String get floorPlanEmpty => 'No floor plan has been set up yet.';

  @override
  String get floorPlanRefresh => 'Refresh';

  @override
  String get adminTablesViewList => 'List';

  @override
  String get adminTablesViewPlan => 'Plan';

  @override
  String get floorPlanPhoneHint =>
      'The plan can only be edited on a tablet or computer.';

  @override
  String get floorPlanSize => 'Plan size';

  @override
  String get floorPlanWidth => 'Width (cells)';

  @override
  String get floorPlanHeight => 'Height (cells)';

  @override
  String get floorPlanNotPlaced => 'Tables not placed';

  @override
  String get floorPlanAllPlaced => 'All tables are placed';

  @override
  String get floorPlanZones => 'Group zones';

  @override
  String get floorPlanAllZones => 'Every group has a zone';

  @override
  String get floorPlanDecoration => 'Decoration';

  @override
  String get floorPlanKindWall => 'Wall';

  @override
  String get floorPlanKindBar => 'Bar counter';

  @override
  String get floorPlanKindEntrance => 'Entrance';

  @override
  String get floorPlanKindLabel => 'Text';

  @override
  String get floorPlanDragHint =>
      'Drag items onto the plan. Tap an item on the plan to change it.';

  @override
  String get floorPlanColumn => 'Column';

  @override
  String get floorPlanRow => 'Row';

  @override
  String get floorPlanItemWidth => 'Width';

  @override
  String get floorPlanItemHeight => 'Height';

  @override
  String floorPlanIncrease(String label) {
    return 'Increase $label';
  }

  @override
  String floorPlanDecrease(String label) {
    return 'Decrease $label';
  }

  @override
  String get floorPlanShapeRound => 'Round';

  @override
  String get floorPlanShapeRect => 'Rectangular';

  @override
  String get floorPlanText => 'Text';

  @override
  String get floorPlanRemove => 'Remove from plan';

  @override
  String floorPlanZoneOf(String name) {
    return 'Zone $name';
  }

  @override
  String get floorPlanDiscard => 'Discard changes';

  @override
  String get floorPlanSaved => 'Floor plan saved';

  @override
  String get floorPlanDiscardTitle => 'Discard changes?';

  @override
  String get floorPlanDiscardText =>
      'Your changes to the floor plan have not been saved.';

  @override
  String get floorPlanStay => 'Stay';

  @override
  String get floorPlanDiscardConfirm => 'Discard';

  @override
  String get floorPlanZoom => 'Zoom';

  @override
  String get floorPlanSelectHint => 'Select an item on the plan to change it.';

  @override
  String get floorPlanExport => 'Export PDF';

  @override
  String get floorPlanExportTitle => 'Export floor plan';

  @override
  String get floorPlanExportPaper => 'Paper size';

  @override
  String get floorPlanExportConfirm => 'Export';

  @override
  String get floorPlanExportSaveFirst => 'Save the plan first';
}
