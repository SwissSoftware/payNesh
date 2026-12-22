// ignore: unused_import
import 'package:intl/intl.dart' as intl;

import 'app_localizations.dart';

// ignore_for_file: type=lint

/// The translations for German (`de`).
class AppLocalizationsDe extends AppLocalizations {
  AppLocalizationsDe([String locale = 'de']) : super(locale);

  @override
  String get languageName => 'Deutsch';

  @override
  String get commonCancel => 'Abbrechen';

  @override
  String get commonSave => 'Speichern';

  @override
  String get commonDelete => 'Löschen';

  @override
  String get commonClose => 'Schliessen';

  @override
  String get commonOk => 'OK';

  @override
  String get commonRetry => 'Erneut versuchen';

  @override
  String get commonEdit => 'Bearbeiten';

  @override
  String get commonAdd => 'Hinzufügen';

  @override
  String get commonBack => 'Zurück';

  @override
  String get commonYes => 'Ja';

  @override
  String get commonNo => 'Nein';

  @override
  String get commonConfirm => 'Bestätigen';

  @override
  String get authBusinessCodeRequired => 'Geben Sie den Betriebscode ein';

  @override
  String get authConnectBusinessTitle => 'Mit diesem Betrieb verbinden?';

  @override
  String get authConnect => 'Verbinden';

  @override
  String get authBusinessCodeIntro =>
      'Geben Sie den Code Ihres Betriebs ein. Ihr Admin kennt ihn.';

  @override
  String get authBusinessCodeLabel => 'Betriebscode';

  @override
  String get authContinue => 'Weiter';

  @override
  String get authBusinessNotFound => 'Betriebscode nicht gefunden';

  @override
  String get authBusinessNotAvailable =>
      'Dieser Betrieb ist zurzeit nicht verfügbar';

  @override
  String get authBusinessNoConnection =>
      'Keine Verbindung. Prüfen Sie die Internetverbindung und versuchen Sie es erneut.';

  @override
  String get authLoginRequired => 'Geben Sie Benutzername und PIN ein';

  @override
  String get authUsername => 'Benutzername';

  @override
  String get authPin => 'PIN';

  @override
  String get authLogIn => 'Anmelden';

  @override
  String get authChangeBusiness => 'Betrieb wechseln';

  @override
  String get authSessionEnded =>
      'Ihre Sitzung ist abgelaufen. Bitte melden Sie sich erneut an.';

  @override
  String get homeSectionOrder => 'Bestellung';

  @override
  String get homeSectionHistory => 'Verlauf';

  @override
  String get homeSectionCustomer => 'Kunden';

  @override
  String get homeSectionInvoices => 'Rechnungen';

  @override
  String get homeSectionReport => 'Bericht';

  @override
  String homeSectionItemsSetup(String items) {
    return '$items einrichten';
  }

  @override
  String get homeSectionTables => 'Tische';

  @override
  String get homeSectionPrinters => 'Drucker';

  @override
  String get homeSectionStaff => 'Personal';

  @override
  String get homeSectionSettings => 'Einstellungen';

  @override
  String get homeSectionStation => 'Station';

  @override
  String get homeMore => 'Mehr';

  @override
  String get homeLogOut => 'Abmelden';

  @override
  String homeBusinessLogoLabel(String name) {
    return 'Logo $name';
  }

  @override
  String get homeBusinessLogo => 'Firmenlogo';

  @override
  String stationAlertStatus(String printer, String status) {
    return '$printer: $status';
  }

  @override
  String stationAlertStatusWaiting(String printer, String status, int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '$count Bons warten',
      one: '1 Bon wartet',
    );
    return '$printer: $status, $_temp0';
  }

  @override
  String stationAlertWaitingLong(String printer, int count, String seconds) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '$count Bons warten',
      one: '1 Bon wartet',
    );
    return '$printer: $_temp0 seit $seconds s';
  }

  @override
  String stationAlertUnclear(String printer, int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '$count unklare Bons',
      one: '1 unklarer Bon',
    );
    return '$printer: $_temp0, prüfen Sie den Stapel';
  }

  @override
  String get stationNoPrinter => 'Dieser Station ist kein Drucker zugewiesen.';

  @override
  String get stationNoTickets => 'Heute noch keine Bons.';

  @override
  String get stationArmSound => 'Tippen, um Tonalarme einzuschalten';

  @override
  String stationLastPrinted(String label) {
    return 'zuletzt $label';
  }

  @override
  String get stationKindStorno => 'STORNO';

  @override
  String get stationKindReprint => 'Nachdruck';

  @override
  String stationStatusWaitingReason(String reason) {
    return 'Wartet: $reason';
  }

  @override
  String get stationStatusWaiting => 'Wartet';

  @override
  String get stationStatusPrinting => 'Wird gedruckt…';

  @override
  String get stationStatusPrinted => 'Gedruckt';

  @override
  String stationStatusUnclearOpen(String error) {
    return 'UNKLAR: $error';
  }

  @override
  String get stationStatusUnclearResolved => 'Unklar, erledigt';

  @override
  String stationStatusFailed(String error) {
    return 'Fehlgeschlagen: $error';
  }

  @override
  String stationTicketTable(String table) {
    return 'Tisch $table';
  }

  @override
  String stationTicketSubtitle(String waiter, int count, String status) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '$count Positionen',
      one: '1 Position',
    );
    return '$waiter · $_temp0 · $status';
  }

  @override
  String get stationWasPrinted => 'Wurde gedruckt';

  @override
  String get stationReprint => 'Nachdrucken';

  @override
  String get stationOrderTitle => 'Bestellung';

  @override
  String stationOrderTitleTable(String table, String id) {
    return 'Tisch $table · #$id';
  }

  @override
  String stationVoidTitle(String table) {
    return 'Bestellung für Tisch $table stornieren?';
  }

  @override
  String get stationVoidOrder => 'Bestellung stornieren';

  @override
  String stationDone(String action) {
    return '$action: erledigt';
  }

  @override
  String get stationVoided => 'Storniert';

  @override
  String stationVoidedBy(String who) {
    return 'Storniert von $who';
  }

  @override
  String stationVoidedAt(String station) {
    return 'Storniert an $station';
  }

  @override
  String stationVoidedByAt(String who, String station) {
    return 'Storniert von $who an $station';
  }

  @override
  String get stationCancelled => 'Storniert';

  @override
  String stationCancelledBy(String who) {
    return 'Storniert von $who';
  }

  @override
  String stationCancelledAt(String station) {
    return 'Storniert an $station';
  }

  @override
  String stationCancelledByAt(String who, String station) {
    return 'Storniert von $who an $station';
  }

  @override
  String stationCancelTitle(String qty, String name) {
    return '$qty × $name stornieren?';
  }

  @override
  String get stationCancelLine => 'Position stornieren';

  @override
  String get stationCancelButton => 'Stornieren';

  @override
  String get stationConfirmRequired =>
      'Grund, Benutzername und PIN sind erforderlich';

  @override
  String get stationReason => 'Grund';

  @override
  String get stationYourUsername => 'Ihr Benutzername';

  @override
  String get stationYourPin => 'Ihre PIN';

  @override
  String get bridgeTitle => 'Druck-Bridge';

  @override
  String get bridgeEmpty =>
      'Mit diesem Gerät ist kein USB-Drucker gekoppelt. Ein Admin koppelt ihn auf der Seite Drucker.';

  @override
  String get bridgeRunsTitle => 'USB-Druck läuft, solange die App läuft';

  @override
  String get bridgeRunsHint =>
      'Sie müssen diese Ansicht nicht offen lassen. Halten Sie die App im Vordergrund; Browser können das Drucken aus verborgenen Tabs verzögern.';

  @override
  String get bridgeHiddenTitle => 'Diese Ansicht war im Hintergrund';

  @override
  String get bridgeHiddenHint =>
      'Browser können verborgene Tabs verlangsamen, daher können Bons verspätet drucken. Lassen Sie die App wenn möglich offen und den Tab sichtbar.';

  @override
  String get bridgeDismiss => 'Ausblenden';

  @override
  String get bridgeRemoved =>
      'Dieser Drucker wurde gelöscht oder mit einem anderen Gerät gekoppelt. Dieses Gerät druckt nicht mehr darauf.';

  @override
  String get bridgeForget => 'Von diesem Gerät entfernen';

  @override
  String bridgeStatus(String status) {
    return 'Status: $status';
  }

  @override
  String bridgeWaiting(String count) {
    return 'Wartend: $count';
  }

  @override
  String bridgeServerUnreachable(String error) {
    return 'Server nicht erreichbar ($error); neuer Versuch läuft.';
  }

  @override
  String bridgeServerErrorStatus(String status) {
    return 'Serverfehler $status';
  }

  @override
  String bridgeTicketPrinted(String time) {
    return 'Bon gedruckt um $time';
  }

  @override
  String bridgeTicketWaits(String reason, String time) {
    return 'Bon wartet: $reason ($time)';
  }

  @override
  String bridgeTicketUnclear(String reason, String time) {
    return 'Bon unklar: $reason ($time)';
  }

  @override
  String bridgeTestPrinted(String time) {
    return 'Testdruck gedruckt um $time';
  }

  @override
  String bridgeTestWaits(String reason, String time) {
    return 'Testdruck wartet: $reason ($time)';
  }

  @override
  String bridgeTestUnclear(String reason, String time) {
    return 'Testdruck unklar: $reason ($time)';
  }

  @override
  String get bridgeStateReady => 'bereit';

  @override
  String get bridgeStateOffline => 'offline';

  @override
  String get bridgeStatePaperEnd => 'Papier leer';

  @override
  String get bridgeStateCoverOpen => 'Deckel offen';

  @override
  String get bridgeStatePaperNearEnd => 'Papier fast leer';

  @override
  String get bridgeStateUnknown => 'unbekannt';

  @override
  String get bridgeDetailNotConnected => 'USB-Drucker nicht verbunden';

  @override
  String get bridgeReasonOffline => 'Drucker offline';

  @override
  String get bridgeReasonConnectionLost =>
      'USB-Verbindung beim Drucken unterbrochen';

  @override
  String get bridgeReasonPaperEndPrinting => 'Papier beim Drucken leer';

  @override
  String get apiNoConnection => 'Keine Verbindung zum Server';

  @override
  String apiErrorStatus(String status) {
    return 'Fehler $status';
  }

  @override
  String orderTableLabel(String table) {
    return 'Tisch $table';
  }

  @override
  String orderNumberTitle(String id) {
    return 'Bestellung $id';
  }

  @override
  String get orderInvoiceStatusOpen => 'offen';

  @override
  String get orderInvoiceStatusPaid => 'bezahlt';

  @override
  String get orderInvoiceStatusCancelled => 'storniert';

  @override
  String orderByWho(String who) {
    return 'von $who';
  }

  @override
  String orderAtStation(String station) {
    return 'an $station';
  }

  @override
  String get orderVoided => 'Storniert';

  @override
  String get orderCancelled => 'Storniert';

  @override
  String orderFieldRequired(String label) {
    return '$label ist erforderlich';
  }

  @override
  String get orderNoConnection =>
      'Keine Verbindung zum Server. Bestellungen können erst wieder gesendet werden, wenn sie zurück ist.';

  @override
  String get orderSendMaybeFailed =>
      'Verbindung verloren: Die Bestellung ist vielleicht angekommen, vielleicht nicht. Erneutes Senden ist sicher und erzeugt keine zweite Bestellung.';

  @override
  String get orderTableInvalid => '1 bis 10 Buchstaben oder Ziffern';

  @override
  String orderNoteTitle(String item) {
    return 'Notiz zu $item';
  }

  @override
  String get orderNote => 'Notiz';

  @override
  String get orderChooseATable => 'Wählen Sie einen Tisch';

  @override
  String get orderChooseACustomer => 'Wählen Sie einen Kunden';

  @override
  String orderForTable(String table) {
    return 'Bestellung für Tisch $table';
  }

  @override
  String orderForCustomer(String name) {
    return 'Bestellung für $name';
  }

  @override
  String get orderPlain => 'Bestellung';

  @override
  String orderSentMessage(String what, String send) {
    String _temp0 = intl.Intl.selectLogic(send, {
      'send': 'gesendet',
      'senden': 'gesendet',
      'confirm': 'bestätigt',
      'bestaetigen': 'bestätigt',
      'sell': 'verkauft',
      'verkaufen': 'verkauft',
      'other': 'erledigt',
    });
    return '$what $_temp0';
  }

  @override
  String orderSentInvoiceFailed(String what, String send, String error) {
    String _temp0 = intl.Intl.selectLogic(send, {
      'send': 'gesendet',
      'senden': 'gesendet',
      'confirm': 'bestätigt',
      'bestaetigen': 'bestätigt',
      'sell': 'verkauft',
      'verkaufen': 'verkauft',
      'other': 'erledigt',
    });
    return '$what $_temp0, aber die Rechnung wurde nicht erstellt: $error. Erstellen Sie sie im Verlauf.';
  }

  @override
  String orderInvoiceIssued(String number) {
    return 'Rechnung $number erstellt';
  }

  @override
  String orderInvoiceIssuedNoReceiptPrinter(String number) {
    return 'Rechnung $number erstellt, aber kein Beleg gedruckt: Bei keinem Drucker sind Belege eingeschaltet';
  }

  @override
  String orderInvoiceIssuedNoReceipt(String number, String error) {
    return 'Rechnung $number erstellt, aber kein Beleg gedruckt: $error';
  }

  @override
  String orderItemCount(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '$count Artikel',
      one: '1 Artikel',
    );
    return '$_temp0';
  }

  @override
  String get orderHideLines => 'Positionen ausblenden';

  @override
  String get orderShowLines => 'Positionen anzeigen';

  @override
  String get orderTapToAdd => 'Tippen Sie auf Artikel, um sie hinzuzufügen.';

  @override
  String get orderTotal => 'Total';

  @override
  String orderSending(String send) {
    return '$send…';
  }

  @override
  String orderNothingToSend(String send) {
    return 'Nichts zu $send';
  }

  @override
  String orderSendAndInvoiceCount(String send, int count) {
    return '$send und Rechnung ($count)';
  }

  @override
  String orderSendCount(String send, int count) {
    return '$send ($count)';
  }

  @override
  String orderSendOnly(String send) {
    return 'Nur $send, Rechnung später';
  }

  @override
  String orderSendAndInvoice(String send) {
    return '$send und Rechnung';
  }

  @override
  String get orderChooseTable => 'Tisch wählen';

  @override
  String get orderChange => 'Ändern';

  @override
  String get orderTableUnknown => 'Tisch?';

  @override
  String orderCustomerTooltip(String name) {
    return 'Kunde: $name';
  }

  @override
  String get orderTable => 'Tisch';

  @override
  String orderSwitchTitle(String from, int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '$count Artikel',
      one: '1 Artikel',
    );
    return 'Tisch $from hat $_temp0';
  }

  @override
  String orderSwitchQuestion(String from, String to) {
    return 'Zu Tisch $to mitnehmen oder bei Tisch $from lassen?';
  }

  @override
  String orderSwitchLeave(String from) {
    return 'Bei Tisch $from lassen';
  }

  @override
  String orderSwitchTake(String to) {
    return 'Zu Tisch $to mitnehmen';
  }

  @override
  String get orderOneLess => 'Eins weniger';

  @override
  String get orderOneMore => 'Eins mehr';

  @override
  String get orderRemove => 'Entfernen';

  @override
  String get orderCustomer => 'Kunde';

  @override
  String get orderCustomerOptional => 'Kunde (optional)';

  @override
  String get orderNoCustomer => 'Kein Kunde';

  @override
  String orderCustomerWithNumber(String name, String number) {
    return '$name (Nr. $number)';
  }

  @override
  String get orderReason => 'Grund';

  @override
  String orderCancelLineTitle(String qty, String name) {
    return '$qty × $name stornieren?';
  }

  @override
  String get orderCancelLine => 'Position stornieren';

  @override
  String orderVoidTableTitle(String table) {
    return 'Bestellung für Tisch $table stornieren?';
  }

  @override
  String orderVoidCustomerTitle(String name) {
    return 'Bestellung von $name stornieren?';
  }

  @override
  String get orderVoidThisTitle => 'Diese Bestellung stornieren?';

  @override
  String get orderVoidOrder => 'Bestellung stornieren';

  @override
  String orderSentInfo(String date, String time, String waiter) {
    return 'Gesendet $date $time von $waiter';
  }

  @override
  String orderTicketUnclear(String ticket, String error) {
    return '$ticket unklar: $error';
  }

  @override
  String orderTicketFailed(String ticket, String error) {
    return '$ticket fehlgeschlagen: $error';
  }

  @override
  String get orderCheckTickets =>
      'Prüfen Sie die Bons am Drucker. Nur nachdrucken, wenn er fehlt.';

  @override
  String get orderFixPrinter =>
      'Beheben Sie das Druckerproblem und drucken Sie den Bon dann nach.';

  @override
  String get orderReprint => 'Nachdrucken';

  @override
  String get orderNotInvoiced => 'Nicht verrechnet';

  @override
  String orderInvoiceLabel(String invoice) {
    return 'Rechnung $invoice';
  }

  @override
  String get orderIssueInvoice => 'Rechnung erstellen';

  @override
  String get orderOpenInvoice => 'Rechnung öffnen';

  @override
  String get orderTickets => 'Bons';

  @override
  String get orderTicketName => 'Bon';

  @override
  String orderPrinterTicket(String printer) {
    return 'Bon $printer';
  }

  @override
  String get orderStorno => 'STORNO';

  @override
  String orderPrinterStorno(String printer) {
    return '$printer STORNO';
  }

  @override
  String get orderReprintName => 'Nachdruck';

  @override
  String orderPrinterReprint(String printer) {
    return 'Nachdruck $printer';
  }

  @override
  String get orderTicketReprinted => 'nachgedruckt';

  @override
  String get orderTicketFoundPrinted => 'als gedruckt bestätigt';

  @override
  String orderTicketWaiting(String reason) {
    return 'Wartet: $reason';
  }

  @override
  String get orderTicketPrinting => 'Wird gedruckt…';

  @override
  String get orderTicketPrinted => 'Gedruckt';

  @override
  String orderTicketUnclearStatus(String error) {
    return 'Unklar: $error';
  }

  @override
  String orderTicketFailedStatus(String error) {
    return 'Fehlgeschlagen: $error';
  }

  @override
  String get historySelectTime => 'Zeit wählen';

  @override
  String get historyUseSelectedTime => 'Gewählte Zeit verwenden';

  @override
  String historyDownloaded(String file) {
    return '$file heruntergeladen';
  }

  @override
  String get historyPreviousDay => 'Vorheriger Tag';

  @override
  String get historyNextDay => 'Nächster Tag';

  @override
  String get historyToday => 'Heute';

  @override
  String get historyExportCsv => 'Als CSV exportieren';

  @override
  String get historySelectTable => 'Tisch wählen';

  @override
  String get historyTime => 'Zeit';

  @override
  String historyAmount(String currency) {
    return 'Betrag ($currency)';
  }

  @override
  String get historyClearFilters => 'Filter löschen';

  @override
  String get historyEmpty =>
      'An diesem Tag wurden keine Bestellungen gesendet.';

  @override
  String get historyNoMatch => 'Keine Bestellungen passen zu den Filtern.';

  @override
  String get historyNoTables => 'Keine aktiven Tische.';

  @override
  String historyTicketFailed(String error) {
    return 'Bon fehlgeschlagen: $error';
  }

  @override
  String historyTicketUnclear(String error) {
    return 'Bon unklar: $error';
  }

  @override
  String historyTicketWaiting(String error) {
    return 'Bon wartet: $error';
  }

  @override
  String get historyNotInvoiced => 'nicht verrechnet';

  @override
  String get historyTicketFailedShort => 'Bon fehlgeschlagen';

  @override
  String get historyTicketUnclearShort => 'Bon unklar';

  @override
  String get historyPrinting => 'Wird gedruckt';

  @override
  String get tablePickerAll => 'Alle';

  @override
  String get tablePickerFavorite => 'Lieblingsgruppe';

  @override
  String get tablePickerMakeFavorite => 'Diese Gruppe als Favorit setzen';

  @override
  String get menuEmpty => 'Das Menü ist leer.';

  @override
  String get menuAll => 'Alle';

  @override
  String get menuProductsPerRow => 'Produkte pro Zeile';

  @override
  String get menuAuto => 'Auto';

  @override
  String menuDuration(String minutes) {
    return '$minutes Min.';
  }

  @override
  String get customerTitle => 'Kunde';

  @override
  String get customerSearchHint => 'Name, Nummer, Telefon oder E-Mail';

  @override
  String get customerNoneFound => 'Keine Kunden gefunden.';

  @override
  String customerNumberShort(String number) {
    return 'Nr. $number';
  }

  @override
  String get customerNew => 'Neuer Kunde';

  @override
  String get customerFirstName => 'Vorname';

  @override
  String get customerLastName => 'Nachname';

  @override
  String get customerPhone => 'Telefon';

  @override
  String get customerEmail => 'E-Mail';

  @override
  String get customerStreet => 'Strasse';

  @override
  String get customerPostalCode => 'PLZ';

  @override
  String get customerCity => 'Ort';

  @override
  String get customerNote => 'Notiz';

  @override
  String get customerNameRequired => 'Vor- oder Nachname ist erforderlich';

  @override
  String customerEditTitle(String name) {
    return '$name bearbeiten';
  }

  @override
  String get customerDuplicateTitle =>
      'Dieser Kunde existiert möglicherweise bereits';

  @override
  String get customerDuplicateHint =>
      'Tippen Sie auf einen Kunden, um ihn zu verwenden, oder erstellen Sie trotzdem einen neuen.';

  @override
  String get customerCreateAnyway => 'Trotzdem neu erstellen';

  @override
  String get customerShowInactive => 'Inaktive Kunden anzeigen';

  @override
  String get customerInactive => 'inaktiv';

  @override
  String customerDeleteTitle(String name) {
    return '$name löschen?';
  }

  @override
  String get customerDeleteText =>
      'Ein Kunde ohne Bestellungen wird entfernt. Ein Kunde mit Bestellungen wird anonymisiert: Name und Kontaktdaten werden entfernt, ausgestellte Rechnungen behalten ihre Kopie für die Aufbewahrungsfrist.';

  @override
  String get customerAnonymized => 'Kunde anonymisiert';

  @override
  String customerSaved(String name) {
    return '$name gespeichert';
  }

  @override
  String get customerDeactivate => 'Deaktivieren';

  @override
  String get customerReactivate => 'Reaktivieren';

  @override
  String get customerExport => 'Daten exportieren';

  @override
  String customerNumberLine(String number) {
    return 'Kunden-Nr. $number';
  }

  @override
  String get customerInvoices => 'Rechnungen';

  @override
  String customerRevenue(String currency, String amount) {
    return 'Umsatz $currency $amount';
  }

  @override
  String get customerNoInvoices => 'Noch keine Rechnungen.';

  @override
  String get invoiceStatusOpen => 'offen';

  @override
  String get invoiceStatusPaid => 'bezahlt';

  @override
  String get invoiceStatusCancelled => 'storniert';

  @override
  String get invoicesFilterAll => 'alle';

  @override
  String get invoicesPrevMonth => 'Vorheriger Monat';

  @override
  String get invoicesNextMonth => 'Nächster Monat';

  @override
  String get invoicesSearchHint => 'Nummer oder Kunde';

  @override
  String get invoicesEmpty => 'Keine Rechnungen.';

  @override
  String get invoiceMonthJanuary => 'Januar';

  @override
  String get invoiceMonthFebruary => 'Februar';

  @override
  String get invoiceMonthMarch => 'März';

  @override
  String get invoiceMonthApril => 'April';

  @override
  String get invoiceMonthMay => 'Mai';

  @override
  String get invoiceMonthJune => 'Juni';

  @override
  String get invoiceMonthJuly => 'Juli';

  @override
  String get invoiceMonthAugust => 'August';

  @override
  String get invoiceMonthSeptember => 'September';

  @override
  String get invoiceMonthOctober => 'Oktober';

  @override
  String get invoiceMonthNovember => 'November';

  @override
  String get invoiceMonthDecember => 'Dezember';

  @override
  String get invoiceReason => 'Grund';

  @override
  String get invoiceMarkedPaid => 'Als bezahlt markiert';

  @override
  String invoiceCancelTitle(String number) {
    return 'Rechnung $number stornieren?';
  }

  @override
  String get invoiceCancelAction => 'Rechnung stornieren';

  @override
  String get invoiceCancelled => 'Rechnung storniert';

  @override
  String invoiceUndoTitle(String number) {
    return '$number wieder auf offen setzen?';
  }

  @override
  String get invoiceUndoPayment => 'Zahlung rückgängig machen';

  @override
  String get invoicePaymentRemoved => 'Zahlung entfernt';

  @override
  String get invoiceTitle => 'Rechnung';

  @override
  String invoiceTitleNumber(String number) {
    return 'Rechnung $number';
  }

  @override
  String invoiceCancelledBy(String name, String reason) {
    return 'Storniert von $name: $reason';
  }

  @override
  String invoiceCancelledReason(String reason) {
    return 'Storniert: $reason';
  }

  @override
  String invoiceTotal(String currency) {
    return 'Total $currency';
  }

  @override
  String invoiceVatNumber(String uid) {
    return 'MWST-Nr. $uid';
  }

  @override
  String invoiceVatRow(String rate, String vat, String net) {
    return 'MWST $rate %: $vat (netto $net)';
  }

  @override
  String invoicePaidOn(String date, String method, String user) {
    return 'Bezahlt am $date mit $method (erfasst von $user)';
  }

  @override
  String invoiceRemovedPayment(
    String method,
    String date,
    String reason,
    String user,
  ) {
    return 'Entfernte Zahlung: $method, $date – $reason ($user)';
  }

  @override
  String get invoiceNoReceipt =>
      'Kein Bon gedruckt: Bei keinem Drucker sind Bons eingeschaltet';

  @override
  String get invoiceCopySent => 'Kopie an den Bondrucker gesendet';

  @override
  String invoiceSaved(String name) {
    return '$name gespeichert';
  }

  @override
  String get invoicePrintCopy => 'Kopie drucken';

  @override
  String get invoiceDownloadPdf => 'PDF herunterladen';

  @override
  String get invoiceMarkPaid => 'Als bezahlt markieren';

  @override
  String get paymentCash => 'Bar';

  @override
  String get paymentCard => 'Karte';

  @override
  String get paymentTwint => 'TWINT';

  @override
  String get paymentBankTransfer => 'Banküberweisung';

  @override
  String get invoiceWithoutCustomer => 'Ohne Kunde';

  @override
  String get invoiceReceiptPrinted => 'Bon gedruckt';

  @override
  String get invoiceReceiptWaiting => 'Bon wartet';

  @override
  String invoiceReceiptWaitingReason(String reason) {
    return 'Bon wartet: $reason';
  }

  @override
  String get invoiceReceiptPrinting => 'Bon wird gedruckt';

  @override
  String get invoiceReceiptUnclear =>
      'Bon unklar: Prüfen Sie den Bon und drucken Sie bei Bedarf eine Kopie';

  @override
  String invoiceReceiptFailed(String error) {
    return 'Bon fehlgeschlagen: $error';
  }

  @override
  String get invoiceReceiptUnknownError => 'unbekannter Fehler';

  @override
  String invoiceReceiptOnPrinter(String printer, String status) {
    return '$printer: $status';
  }

  @override
  String get adminMenuAddCategory => 'Kategorie hinzufügen';

  @override
  String get adminMenuRenameCategory => 'Kategorie umbenennen';

  @override
  String adminMenuDeleteItemTitle(String name) {
    return '$name löschen?';
  }

  @override
  String adminMenuDeleteItemText(String item, String items) {
    return 'Der Eintrag wird endgültig aus $items entfernt. Das ist nur möglich, wenn er nie bestellt wurde.';
  }

  @override
  String adminMenuAddItem(String item, String items) {
    return 'Zu $items hinzufügen';
  }

  @override
  String adminMenuInactiveHint(String itemsLower, String items) {
    return 'Inaktive Einträge in $items werden beim Bestellen nicht angeboten';
  }

  @override
  String get adminMenuCategories => 'Kategorien';

  @override
  String get adminMenuRename => 'Umbenennen';

  @override
  String get adminMenuStart => 'Fügen Sie zuerst eine Kategorie hinzu.';

  @override
  String get adminMenuCategoryEmpty =>
      'Noch keine Einträge in dieser Kategorie.';

  @override
  String get adminMenuInactive => 'inaktiv';

  @override
  String adminMenuCannotDelete(String name) {
    return '$name kann nicht gelöscht werden';
  }

  @override
  String get adminMenuDeactivateInstead => 'Stattdessen deaktivieren';

  @override
  String get adminMenuName => 'Name';

  @override
  String get adminMenuReplaceImage => 'Bild ersetzen';

  @override
  String get adminMenuChooseImage => 'Bild wählen';

  @override
  String get adminMenuRemoveImage => 'Bild entfernen';

  @override
  String get adminMenuImageFormats => 'JPEG, PNG oder WebP, max. 5 MB';

  @override
  String get adminMenuTileColour => 'Kachelfarbe ohne Bild';

  @override
  String adminMenuEditItem(String name) {
    return '$name bearbeiten';
  }

  @override
  String get adminMenuPrice => 'Preis';

  @override
  String get adminMenuDuration => 'Dauer (optional)';

  @override
  String get adminMenuMinutes => 'Min.';

  @override
  String get adminMenuVatRate => 'MWST-Satz';

  @override
  String get adminMenuCategory => 'Kategorie';

  @override
  String get adminMenuDescription => 'Kurzbeschreibung (optional)';

  @override
  String get adminMenuActive => 'Aktiv';

  @override
  String get adminMenuColourAutomatic => 'Automatisch';

  @override
  String adminMenuColourNumber(int number) {
    return 'Farbe $number';
  }

  @override
  String staffPinWasReset(String name) {
    return 'PIN für $name wurde zurückgesetzt';
  }

  @override
  String get staffAdd => 'Mitarbeitende hinzufügen';

  @override
  String staffRoleInText(String roleLower, String role) {
    return '$role';
  }

  @override
  String get staffInactive => 'inaktiv';

  @override
  String get staffResetPin => 'PIN zurücksetzen';

  @override
  String staffEdit(String name) {
    return '$name bearbeiten';
  }

  @override
  String get staffUsername => 'Benutzername';

  @override
  String get staffDisplayName => 'Anzeigename';

  @override
  String get staffPin => 'PIN (4–8 Ziffern)';

  @override
  String get staffStationPrinters => 'Drucker dieser Station';

  @override
  String get staffActive => 'Aktiv';

  @override
  String get staffInactiveHint =>
      'Inaktive Mitarbeitende können sich nicht anmelden';

  @override
  String staffResetPinFor(String name) {
    return 'PIN für $name zurücksetzen';
  }

  @override
  String get staffNewPin => 'Neue PIN (4–8 Ziffern)';

  @override
  String get roleAdmin => 'Admin';

  @override
  String get roleStation => 'Station';

  @override
  String adminTablesDeleteGroupTitle(String name) {
    return 'Gruppe $name löschen?';
  }

  @override
  String get adminTablesDeleteGroupText =>
      'Ihre Tische bleiben ohne Gruppe erhalten.';

  @override
  String adminTablesDeleteTitle(String number) {
    return 'Tisch $number löschen?';
  }

  @override
  String get adminTablesDeleteText =>
      'Bereits gesendete Bestellungen behalten ihre Tischnummer.';

  @override
  String adminTablesDeleteCount(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '$count Tische',
      one: '1 Tisch',
    );
    return '$_temp0 löschen?';
  }

  @override
  String get adminTablesNoGroup => 'Ohne Gruppe';

  @override
  String adminTablesCount(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '$count Tische',
      one: '1 Tisch',
      zero: 'Keine Tische',
    );
    return '$_temp0';
  }

  @override
  String get adminTablesMoveUp => 'Nach oben';

  @override
  String get adminTablesMoveDown => 'Nach unten';

  @override
  String get adminTablesDeleteGroup => 'Gruppe löschen';

  @override
  String get adminTablesCollapse => 'Zuklappen';

  @override
  String get adminTablesExpand => 'Aufklappen';

  @override
  String get adminTablesCollapseAll => 'Alle zuklappen';

  @override
  String get adminTablesExpandAll => 'Alle aufklappen';

  @override
  String adminTablesTable(String number) {
    return 'Tisch $number';
  }

  @override
  String get adminTablesInactive => 'inaktiv';

  @override
  String get adminTablesSelectHint =>
      'Tippen Sie auf Tische oder eine Gruppe, um sie auszuwählen';

  @override
  String get adminTablesSelect => 'Auswählen';

  @override
  String get adminTablesAddGroup => 'Gruppe hinzufügen';

  @override
  String adminTablesSelected(int count) {
    return '$count ausgewählt';
  }

  @override
  String adminTablesDeleteSelected(int count) {
    return '$count löschen';
  }

  @override
  String get adminTablesAdd => 'Tisch hinzufügen';

  @override
  String get adminTablesEmpty =>
      'Noch keine Tische. Bis Sie welche hinzufügen, geben die Mitarbeitenden den Tisch von Hand ein.';

  @override
  String adminTablesEdit(String number) {
    return 'Tisch $number bearbeiten';
  }

  @override
  String get adminTablesNumber => 'Nummer';

  @override
  String get adminTablesNumberHelper => 'Erscheint auf Bestellungen und Bons';

  @override
  String get adminTablesNameOptional => 'Name (optional)';

  @override
  String get adminTablesNameHint => 'z. B. Fenster Terrasse';

  @override
  String get adminTablesGroup => 'Gruppe';

  @override
  String get adminTablesActive => 'Aktiv';

  @override
  String get adminTablesInactiveHint =>
      'Inaktive Tische sind für das Servicepersonal ausgeblendet';

  @override
  String adminTablesRenameGroup(String name) {
    return 'Gruppe $name umbenennen';
  }

  @override
  String get adminTablesName => 'Name';

  @override
  String get adminTablesGroupNameHint => 'z. B. Reihe 1 oder Terrasse';

  @override
  String get printerNoUsbConnected =>
      'An diesem Gerät ist kein USB-Drucker angeschlossen';

  @override
  String get printerWhichUsb => 'Welcher USB-Drucker?';

  @override
  String printerPairedWithDevice(String name) {
    return '$name ist mit diesem Gerät gekoppelt';
  }

  @override
  String get printerUsbPrinters => 'USB-Drucker';

  @override
  String get printerUsbOnThisDevice => 'USB-Drucker an diesem Gerät';

  @override
  String get printerUsbPrintersOnThisDevice => 'USB-Drucker an diesem Gerät';

  @override
  String get printerUsbNone =>
      'Noch kein USB-Drucker angeschlossen oder zugelassen';

  @override
  String printerPairedName(String name) {
    return 'Gekoppelt: $name';
  }

  @override
  String get printerUsbKeepRunning =>
      'Gekoppelte USB-Drucker drucken automatisch, solange diese App läuft. Lassen Sie die App im Vordergrund; ausgeblendete Browser-Tabs können das Drucken verzögern.';

  @override
  String get printerOpenBridge => 'Druckbrücke öffnen';

  @override
  String printerTestSent(String name) {
    return 'Testdruck an $name gesendet';
  }

  @override
  String printerTestFailed(String name, String error) {
    return 'Testdruck auf $name fehlgeschlagen: $error';
  }

  @override
  String get printerAdd => 'Drucker hinzufügen';

  @override
  String get printerFindInNetwork => 'Drucker im Netzwerk suchen';

  @override
  String get printerNeedsDevice => 'Drucken braucht ein Gerät im Betrieb';

  @override
  String get printerCloudHint =>
      'Diese Installation läuft in der Cloud und kann nicht nach Netzwerkdruckern suchen. USB-Drucker, die mit einem laufenden Gerät gekoppelt sind, bleiben für diesen Betrieb verfügbar und können hier getestet werden.';

  @override
  String printerNotPrinted(String categories) {
    return 'Nicht gedruckt: $categories';
  }

  @override
  String get printerNotPrintedHint =>
      'Kein aktiver Drucker druckt diese Kategorien. Weisen Sie sie einem Drucker zu, wenn ihre Bons benötigt werden.';

  @override
  String get printerInactive => 'inaktiv';

  @override
  String get printerPairedHere => 'Mit diesem Gerät gekoppelt';

  @override
  String get printerPairedElsewhere => 'Mit einem anderen Gerät gekoppelt';

  @override
  String get printerStationNeverConnected => 'nie verbunden';

  @override
  String printerStationLastSeen(String time) {
    return 'zuletzt aktiv $time';
  }

  @override
  String printerStatusLine(String status) {
    return 'Status: $status';
  }

  @override
  String get printerStateReady => 'bereit';

  @override
  String get printerStateOffline => 'offline';

  @override
  String get printerStatePaperEnd => 'Papierende';

  @override
  String get printerStateCoverOpen => 'Deckel offen';

  @override
  String get printerStatePaperNearEnd => 'Papier fast leer';

  @override
  String get printerStateUnknown => 'unbekannt';

  @override
  String get printerTest => 'Test';

  @override
  String printerPrintsTickets(String categories) {
    return 'Bons: $categories';
  }

  @override
  String get printerNoCategories => 'keine Kategorien';

  @override
  String get printerReceipts => 'Quittungen';

  @override
  String get printerPrintsNothing => 'Druckt nichts';

  @override
  String printerEdit(String name) {
    return '$name bearbeiten';
  }

  @override
  String get printerName => 'Name';

  @override
  String get printerNameHint => 'z. B. Küche';

  @override
  String get printerTickets => 'Bons';

  @override
  String get printerTicketsHint =>
      'Druckt die Positionen der gewählten Kategorien';

  @override
  String get printerReceiptsHint => 'Druckt Quittungen zu Rechnungen';

  @override
  String get printerActive => 'Aktiv';

  @override
  String printerConnectionValue(String connection) {
    return 'Verbindung: $connection';
  }

  @override
  String get printerConnectionFromNewerApp =>
      'Mit einer neueren App eingerichtet; bleibt unverändert.';

  @override
  String get printerConnection => 'Verbindung';

  @override
  String get printerConnectionEscpos => 'ESC/POS im Netzwerk';

  @override
  String get printerConnectionUsb => 'USB an einem Gerät';

  @override
  String get printerAddress => 'Adresse';

  @override
  String get printerAddressHint => 'z. B. 192.168.1.50';

  @override
  String get printerDeviceId => 'ePOS-Geräte-ID';

  @override
  String get printerPort => 'Port';

  @override
  String get printerUsbOnADevice => 'USB-Drucker an einem Gerät';

  @override
  String get printerUsbBridgeHint =>
      'Druckt, solange die Druckbrücke auf diesem Gerät geöffnet ist.';

  @override
  String get printerPairAgain => 'Erneut koppeln';

  @override
  String get printerPaperWidth => 'Papierbreite';

  @override
  String get printerPaper80 => '80 mm (48 Zeichen)';

  @override
  String get printerPaper58 => '58 mm (32 Zeichen)';

  @override
  String get printerAddressPublic =>
      'Diese Adresse ist nicht in einem lokalen Netzwerk. Prüfen Sie auf Tippfehler, z. B. 192.1.168.x statt 192.168.1.x.';

  @override
  String printerAddressInUse(String names, int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: 'verwenden',
      one: 'verwendet',
    );
    return '$names $_temp0 diese Adresse bereits.';
  }

  @override
  String get printerNoCategoriesYet =>
      'Noch keine Kategorien. Erstellen Sie sie zuerst im Menü.';

  @override
  String printerDeleteTitle(String name) {
    return '$name löschen?';
  }

  @override
  String get printerDeleteText =>
      'Bereits gedruckte Bons behalten seinen Namen. Seine Kategorien werden nicht mehr gedruckt, ausser ein anderer Drucker hat sie.';

  @override
  String printerAddedAs(String name) {
    return 'Hinzugefügt als $name';
  }

  @override
  String get printerEposReady => 'ePOS-Print bereit';

  @override
  String get printerEscposReady => 'ESC/POS bereit (Port 9100)';

  @override
  String get printerEposOff =>
      'Epson-Drucker, ePOS-Print aus: Schalten Sie es in der Web-Konfiguration ein und suchen Sie erneut';

  @override
  String get printerOpenSetup => 'Einrichtung öffnen';

  @override
  String get printerNotAnswering => 'Antwortet nicht';

  @override
  String get printerNotEpson => 'Kein Epson-Drucker';

  @override
  String get printerReasonNoConnection => 'keine Verbindung';

  @override
  String get printerReasonNoAnswerInTime => 'keine rechtzeitige Antwort';

  @override
  String get printerReasonNotEpson => 'kein Epson-Drucker';

  @override
  String get printerNetwork => 'Netzwerk';

  @override
  String get printerNetworkHint =>
      'Netzwerk dieses Geräts, z. B. 192.168.1, oder eine Druckeradresse';

  @override
  String get printerSearch => 'Suchen';

  @override
  String printerSearchSlow(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '$count haben langsam geantwortet',
      one: '1 hat langsam geantwortet',
    );
    return '$_temp0';
  }

  @override
  String printerSearchChecked(String address, String seconds) {
    return '$address in $seconds s geprüft';
  }

  @override
  String printerSearchSearched(String network, String seconds) {
    return '$network.x in $seconds s durchsucht';
  }

  @override
  String get printerFindPrinters => 'Drucker suchen';

  @override
  String get printerSearching => 'Suche läuft… es wird nichts gedruckt';

  @override
  String printerSearchEmpty(String network) {
    return 'Keine Drucker in $network.x gefunden.';
  }

  @override
  String get printerFixedIpHint =>
      'Reservieren Sie im Router für jeden Drucker eine feste IP, damit sich seine Adresse nicht ändert.';

  @override
  String printerOpenTicketsDeleteTitle(String name) {
    return '$name löschen';
  }

  @override
  String printerOpenTicketsDeactivateTitle(String name) {
    return '$name deaktivieren';
  }

  @override
  String printerOpenTicketsCount(String name, int count, int unclear) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '$count offene Bons',
      one: '1 offenen Bon',
    );
    String _temp1 = intl.Intl.pluralLogic(
      unclear,
      locale: localeName,
      other: ' ($unclear unklar)',
      zero: '',
    );
    return '$name hat $_temp0$_temp1.';
  }

  @override
  String get printerOpenTicketsBeforeDelete =>
      'Wählen Sie vor dem Löschen, was mit ihnen geschieht.';

  @override
  String get printerOpenTicketsBeforeDeactivate =>
      'Ein inaktiver Drucker druckt nichts; wählen Sie, was mit ihnen geschieht.';

  @override
  String get printerRedirectTo => 'Umleiten auf';

  @override
  String get printerRedirectHint =>
      'Umleiten: Wartende Bons werden dort mit seinem Namen und den nächsten Nummern gedruckt. Unklare Bons wechseln ohne Druck dorthin; seine Stationen fragen, ob sie gedruckt wurden.';

  @override
  String get printerOnlyDiscard =>
      'Kein anderer Drucker ist aktiv, daher können die Bons nur verworfen werden.';

  @override
  String get printerDiscardHintDelete =>
      'Verwerfen: Wartende Bons werden mit «Drucker wurde gelöscht» als fehlgeschlagen markiert.';

  @override
  String printerDiscardHintDeactivate(String name) {
    return 'Verwerfen: Wartende Bons werden mit «kein aktiver Drucker» als fehlgeschlagen markiert. Unklare Bons bleiben bei $name.';
  }

  @override
  String get printerUnclearCannotDiscard =>
      'Unklare Bons können nicht verworfen werden: Wählen Sie einen Zieldrucker oder klären Sie sie zuerst an der Station.';

  @override
  String get printerDiscard => 'Verwerfen';

  @override
  String get printerRedirect => 'Umleiten';

  @override
  String get featureTables => 'Tische';

  @override
  String get featureStations => 'Stationen';

  @override
  String get featureCustomers => 'Kunden';

  @override
  String get featureInvoices => 'Rechnungen';

  @override
  String get featureSalesReport => 'Umsatzbericht';

  @override
  String get featureInventory => 'Inventar';

  @override
  String get featureHelpTables =>
      'Bestellungen gehören zu einem Tisch; Tischverwaltung';

  @override
  String get featureHelpStations => 'Stationskonten mit ihrer Bonansicht';

  @override
  String get featureHelpCustomers =>
      'Kundendaten; Bestellungen können einen Kunden haben';

  @override
  String get featureHelpInvoices =>
      'Rechnungen, Quittungen und PDFs, mit oder ohne Kunde';

  @override
  String get featureHelpSalesReport =>
      'Monatlicher Umsatzbericht und Excel-Export';

  @override
  String get featureHelpInventory =>
      'Lagerbestand pro Artikel, ausverkaufte Artikel, Wareneingänge und Zählungen';

  @override
  String featureNeeds(String feature) {
    return 'Benötigt $feature';
  }

  @override
  String featureSwitchOffFirst(String feature) {
    return 'Zuerst $feature ausschalten';
  }

  @override
  String featureSwitchOffTitle(String feature) {
    return '$feature ausschalten?';
  }

  @override
  String get featureSwitchOffMessage =>
      'Die Funktionen werden auf allen Geräten ausgeblendet, aber alle Daten bleiben erhalten. Sie können sie jederzeit wieder einschalten.';

  @override
  String get featureSwitchOffAction => 'Ausschalten';

  @override
  String get templateEvent => 'Event';

  @override
  String get templateRestaurant => 'Restaurant';

  @override
  String get templateSalon => 'Salon';

  @override
  String get templateCounter => 'Thekenverkauf';

  @override
  String get templateCustom => 'Individuell';

  @override
  String templateApplyTitle(String template) {
    return 'Vorlage $template anwenden?';
  }

  @override
  String get templateApplyMessage =>
      'Setzt die Funktionen und Begriffe dieser Vorlage. Daten wie Bestellungen, Rechnungen und Kunden bleiben unverändert. Alle Geräte zeigen die neuen Funktionen nach der nächsten Aktualisierung.';

  @override
  String get templateApplyAction => 'Anwenden';

  @override
  String get languageTitle => 'Sprache';

  @override
  String get languageHelp =>
      'Die Sprache der Apps, Bons und Rechnungen dieses Betriebs. Gilt nach dem Speichern.';

  @override
  String get languageReadOnlyHelp => 'Nur ein Admin kann die Sprache ändern.';

  @override
  String settingsLoggedInAs(String name) {
    return 'Angemeldet als $name';
  }

  @override
  String get settingsFieldBusinessName => 'Name des Betriebs';

  @override
  String get settingsFieldStreet => 'Strasse';

  @override
  String get settingsFieldPostalCode => 'PLZ';

  @override
  String get settingsFieldCity => 'Ort';

  @override
  String get settingsFieldPhone => 'Telefon';

  @override
  String get settingsFieldEmail => 'E-Mail';

  @override
  String get settingsFieldWebsite => 'Website';

  @override
  String get settingsFieldIban => 'IBAN';

  @override
  String get settingsFieldAccountHolder => 'Kontoinhaber';

  @override
  String get settingsFieldVatUid => 'MWST-Nummer (UID)';

  @override
  String get settingsSaved => 'Einstellungen gespeichert';

  @override
  String get settingsLogoTitle => 'Logo';

  @override
  String get settingsLogoHelp =>
      'PNG, JPEG oder WebP, höchstens 5 MB. Erscheint auf dem A4-Rechnungs-PDF ab jetzt ausgestellter Rechnungen. Auf Papier wird es schwarz-weiss gedruckt; eine Schwarz-Weiss-Version druckt am besten.';

  @override
  String get settingsLogoUpload => 'Logo hochladen';

  @override
  String get settingsLogoReplace => 'Ersetzen';

  @override
  String get settingsLogoRemove => 'Entfernen';

  @override
  String get settingsLogoOnTickets => 'Logo auf Bons';

  @override
  String get settingsLogoOnTicketsHelp =>
      'Küchen-, Bar- und STORNO-Bons drucken das Logo unter der Bonnummer. Prüfen Sie es mit einem Testdruck.';

  @override
  String get settingsLogoOnReceipts => 'Logo auf Quittungen';

  @override
  String get settingsLogoOnReceiptsHelp =>
      'Rechnungsquittungen drucken das Logo über dem Namen des Betriebs.';

  @override
  String get settingsTermsSaved => 'Begriffe gespeichert';

  @override
  String get settingsTemplateTitle => 'Betriebsvorlage';

  @override
  String settingsTemplateCurrent(String template) {
    return 'Aktuell: $template. Eine Vorlage setzt Funktionen und Begriffe; Sie können beides danach anpassen.';
  }

  @override
  String get settingsFeaturesTitle => 'Funktionen';

  @override
  String get settingsTermsTitle => 'Begriffe';

  @override
  String get settingsTermsHelp =>
      'Wie die Apps diese Dinge nennen. Gespeicherte Rollen ändern sich nicht.';

  @override
  String get settingsTermWaiter => 'Rolle Service';

  @override
  String get settingsTermItems => 'Menüartikel';

  @override
  String get settingsTermSend => 'Bestellung senden';

  @override
  String get settingsTermsSave => 'Begriffe speichern';

  @override
  String get settingsCurrencyTitle => 'Währung';

  @override
  String get settingsCurrencyHelp =>
      'Gilt in der ganzen App, auf Rechnungen, Quittungen und Berichten. Beträge haben zwei Nachkommastellen; es wird nicht umgerechnet.';

  @override
  String get settingsCurrencyLocked =>
      'Nach der ersten gesendeten Bestellung gesperrt, um bestehende Bestellungen und Rechnungen zu schützen.';

  @override
  String get settingsCurrencyChoose => 'Währung wählen';

  @override
  String get settingsCurrencySearch => 'Währungen suchen';

  @override
  String get settingsCurrencyNone => 'Keine Währungen gefunden';

  @override
  String get settingsDetailsTitle => 'Angaben zum Betrieb';

  @override
  String get settingsDetailsHelp =>
      'Erscheinen auf jeder Rechnung. Name, Strasse, PLZ und Ort sind Pflicht.';

  @override
  String get settingsDetailsHelpNoInvoices =>
      'Nur nötig, solange Rechnungen eingeschaltet sind.';

  @override
  String get settingsVat => 'MWST auf Rechnungen ausweisen';

  @override
  String get settingsVatHelp => 'Gilt für ab jetzt ausgestellte Rechnungen.';

  @override
  String get reportPrevMonth => 'Vorheriger Monat';

  @override
  String get reportNextMonth => 'Nächster Monat';

  @override
  String get reportDateRange => 'Zeitraum';

  @override
  String get reportExcel => 'Excel';

  @override
  String reportSaved(String name) {
    return '$name gespeichert';
  }

  @override
  String get reportTabDays => 'Tage';

  @override
  String get reportTabServices => 'Leistungen';

  @override
  String get reportTabCustomers => 'Kunden';

  @override
  String reportInvoiceCount(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '$count Rechnungen',
      one: '1 Rechnung',
    );
    return '$_temp0';
  }

  @override
  String reportCustomerNumber(String number, String invoices) {
    return 'Nr. $number · $invoices';
  }

  @override
  String reportRevenue(String currency) {
    return 'Umsatz $currency';
  }

  @override
  String get reportInvoices => 'Rechnungen';

  @override
  String reportPaid(String currency) {
    return 'Bezahlt $currency';
  }

  @override
  String reportOpen(String currency) {
    return 'Offen $currency';
  }

  @override
  String reportPaidBy(String methods) {
    return 'Bezahlt mit: $methods';
  }

  @override
  String reportVat(
    String rate,
    String currency,
    String vat,
    String net,
    String gross,
  ) {
    return 'MWST $rate %: $currency $vat (netto $currency $net, brutto $currency $gross)';
  }

  @override
  String get reportMethodCash => 'Bar';

  @override
  String get reportMethodCard => 'Karte';

  @override
  String get reportMethodTwint => 'TWINT';

  @override
  String get reportMethodBankTransfer => 'Banküberweisung';

  @override
  String get exportTitle => 'Bestellungen als CSV exportieren';

  @override
  String exportFrom(String date) {
    return 'Von $date';
  }

  @override
  String exportTo(String date) {
    return 'Bis $date';
  }

  @override
  String get exportStatusSent => 'Gesendet';

  @override
  String get exportStatusVoided => 'Storniert';

  @override
  String get exportStatusAll => 'Alle';

  @override
  String get exportDownload => 'Herunterladen';

  @override
  String get printerUsbUnsupported =>
      'USB-Drucker brauchen Chrome oder Edge auf einem Computer oder die Android-App.';

  @override
  String get authTrialEnded =>
      'Die Testphase dieses Betriebs ist beendet. Die Kontaktperson hat eine E-Mail mit den nächsten Schritten erhalten.';

  @override
  String get authRegisterBusiness => 'Neuen Betrieb registrieren';

  @override
  String trialDaysLeft(int days, String date) {
    String _temp0 = intl.Intl.pluralLogic(
      days,
      locale: localeName,
      other: 'Noch $days Testtage, bis $date',
      one: 'Noch 1 Testtag, bis $date',
      zero: 'Letzter Testtag: $date',
    );
    return '$_temp0';
  }

  @override
  String get trialDetailsByEmail => 'Einzelheiten wurden per E-Mail gesendet.';

  @override
  String get trialRequestLicense => 'Lizenz anfordern';

  @override
  String get homeSectionInventory => 'Inventar';

  @override
  String inventoryLowCount(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '$count Artikel knapp',
      one: '1 Artikel knapp',
      zero: 'Kein Artikel knapp',
    );
    return '$_temp0';
  }

  @override
  String get inventoryFilterLow => 'Knapper Bestand';

  @override
  String get inventoryJournal => 'Journal';

  @override
  String get inventoryNotTracked => 'Ohne Bestandsführung';

  @override
  String inventoryStock(String stock) {
    return 'Bestand $stock';
  }

  @override
  String inventoryStockMin(String stock, String min) {
    return 'Bestand $stock · Minimum $min';
  }

  @override
  String get inventoryLow => 'Knapp';

  @override
  String get inventoryEmpty => 'Noch keine Artikel';

  @override
  String get inventoryNoLowItems => 'Kein Artikel ist knapp';

  @override
  String get inventorySelectItem => 'Artikel auswählen';

  @override
  String get inventoryTrack => 'Bestand führen';

  @override
  String get inventoryUntrack => 'Bestandsführung beenden';

  @override
  String inventoryUntrackTitle(String item) {
    return 'Bestandsführung für $item beenden?';
  }

  @override
  String get inventoryUntrackMessage =>
      'Der Artikel ist wieder unbegrenzt. Das Journal bleibt erhalten; für eine neue Bestandsführung braucht es einen neuen Startbestand.';

  @override
  String get inventoryEditMin => 'Mindestbestand';

  @override
  String get inventoryReceipt => 'Wareneingang';

  @override
  String get inventoryCount => 'Zählung';

  @override
  String get inventoryStartStock => 'Startbestand';

  @override
  String get inventoryMinOptional => 'Mindestbestand (optional)';

  @override
  String get inventoryQty => 'Stück';

  @override
  String get inventoryNoteOptional => 'Notiz (optional)';

  @override
  String get inventoryCounted => 'Gezählter Bestand';

  @override
  String get inventoryReason => 'Grund';

  @override
  String get inventoryReasonRequired => 'Grund eingeben';

  @override
  String inventoryWholeNumber(String min) {
    return 'Ganze Zahl von $min bis 99 999 eingeben';
  }

  @override
  String get inventoryKindStart => 'Beginn der Bestandsführung';

  @override
  String get inventoryKindReceipt => 'Wareneingang';

  @override
  String get inventoryKindCount => 'Zählung';

  @override
  String get inventoryKindSale => 'Verkauf';

  @override
  String get inventoryKindCancel => 'Storno';

  @override
  String inventoryOrderRef(String id) {
    return 'Bestellung $id';
  }

  @override
  String inventoryJournalOf(String item) {
    return 'Journal: $item';
  }

  @override
  String get inventoryJournalAll => 'Journal aller Artikel';

  @override
  String get inventoryNoMovements => 'Keine Einträge in diesem Zeitraum';

  @override
  String get menuSoldOut => 'Ausverkauft';

  @override
  String orderStockLeft(String count) {
    return 'noch $count';
  }

  @override
  String inventoryReserved(String reserved) {
    return '$reserved reserviert';
  }

  @override
  String get inventoryGuestSale => 'Gästebestellung';

  @override
  String get featureSelfOrdering => 'Selbstbestellung';

  @override
  String get featureHelpSelfOrdering =>
      'Gäste bestellen und bezahlen selbst per QR-Code oder am Bestellmonitor';

  @override
  String get featureSelfOrderingUnavailable =>
      'Nicht verfügbar: Die Selbstbestellung gibt es nur auf gehosteten Installationen';

  @override
  String get paymentProviderTitle => 'Online-Zahlung';

  @override
  String get paymentProviderHelp =>
      'Gäste bezahlen Selbstbestellungen über Ihr eigenes Payrexx-Händlerkonto. Rückerstattungen erfolgen im Payrexx-Dashboard.';

  @override
  String get paymentProviderName => 'Anbieter';

  @override
  String get paymentProviderInstance => 'Instanzname';

  @override
  String get paymentProviderSecret => 'API-Secret';

  @override
  String get paymentProviderSecretSaved =>
      'Secret gespeichert. Leer lassen, um es zu behalten.';

  @override
  String get paymentProviderTest => 'Zugangsdaten testen';

  @override
  String get paymentProviderTestOk =>
      'Der Zahlungsanbieter hat die Zugangsdaten akzeptiert';

  @override
  String get paymentProviderSaved => 'Zahlungsanbieter gespeichert';

  @override
  String get adminTablesQrDownload => 'QR-Codes';

  @override
  String get adminTablesQrRegenerate => 'Neuer QR-Code';

  @override
  String adminTablesQrRegenerateTitle(String number) {
    return 'Neuer QR-Code für Tisch $number?';
  }

  @override
  String get adminTablesQrRegenerateText =>
      'Der gedruckte QR-Code dieses Tisches funktioniert sofort nicht mehr. Drucken Sie die neue Karte aus und stellen Sie sie auf.';

  @override
  String adminTablesQrRegenerated(String number) {
    return 'Tisch $number hat einen neuen QR-Code';
  }

  @override
  String get counterOrderingTitle => 'Bestellen an der Theke';

  @override
  String get counterOrderingHelp =>
      'Gäste scannen die QR-Code-Karte oder bestellen an einem Monitor im Laden und holen an der Theke ab.';

  @override
  String get counterOrderingQrDownload => 'QR-Code herunterladen';

  @override
  String get counterOrderingMonitor => 'Bestellmonitor öffnen';

  @override
  String get guestTitle => 'Bestellen';

  @override
  String guestTable(String number) {
    return 'Tisch $number';
  }

  @override
  String get guestCounterPickup => 'Abholung an der Theke';

  @override
  String get guestStateNotAvailable =>
      'Selbstbestellung ist momentan nicht verfügbar, bitte bei unserem Personal bestellen';

  @override
  String get guestStateInvalidCode =>
      'Dieser QR-Code ist nicht mehr gültig, bitte bei unserem Personal bestellen';

  @override
  String get guestStateScanTableCode =>
      'Bitte scannen Sie den QR-Code auf Ihrem Tisch';

  @override
  String get guestStateOrderWithStaff => 'Bitte bei unserem Personal bestellen';

  @override
  String get guestAdd => 'Hinzufügen';

  @override
  String get guestSoldOut => 'Ausverkauft';

  @override
  String get guestCart => 'Ihre Bestellung';

  @override
  String get guestCartEmpty => 'Ihre Bestellung ist leer';

  @override
  String get guestTotal => 'Total';

  @override
  String get guestName => 'Ihr Name';

  @override
  String get guestNameRequired => 'Geben Sie Ihren Namen ein';

  @override
  String get guestNote => 'Bemerkung';

  @override
  String get guestNoteHint => 'z. B. ohne Oliven';

  @override
  String get guestAddNote => 'Bemerkung hinzufügen';

  @override
  String get guestEditNote => 'Bemerkung ändern';

  @override
  String guestPay(String amount) {
    return '$amount bezahlen';
  }

  @override
  String guestToCart(int count, String amount) {
    return 'Zur Bestellung ($count) · $amount';
  }

  @override
  String get guestPaymentCancelled =>
      'Die Zahlung wurde abgebrochen. Ihre Bestellung ist noch da, Sie können erneut bezahlen.';

  @override
  String get guestPaymentFailed =>
      'Die Zahlung ist fehlgeschlagen. Ihre Bestellung ist noch da, Sie können erneut bezahlen.';

  @override
  String get guestExpired =>
      'Die Zeit zum Bezahlen ist abgelaufen. Bitte bezahlen Sie erneut.';

  @override
  String get guestWaitingForPayment => 'Warten auf die Zahlung …';

  @override
  String get guestScanToPay =>
      'Scannen Sie den Code mit Ihrem Handy, um zu bezahlen';

  @override
  String get guestConfirmationTitle =>
      'Vielen Dank, Ihre Bestellung ist bezahlt';

  @override
  String guestOrderNumber(int number) {
    return 'Bestellung $number';
  }

  @override
  String guestServedAtTable(String number) {
    return 'Ihre Bestellung wird an Tisch $number gebracht';
  }

  @override
  String get guestPickupHint =>
      'Bitte holen Sie Ihre Bestellung an der Theke ab';

  @override
  String guestPaidAmount(String amount) {
    return 'Bezahlt: $amount';
  }

  @override
  String get guestNewOrder => 'Neue Bestellung';

  @override
  String get guestLanguage => 'Sprache';

  @override
  String get guestConnectionError =>
      'Keine Verbindung. Bitte versuchen Sie es erneut.';

  @override
  String get historyGuestName => 'Gastname';

  @override
  String historyGuestOrder(String name) {
    return 'Gast: $name';
  }

  @override
  String get historyGuestMark => 'Selbstbestellung, online bezahlt';

  @override
  String get historyUnprintedGuestTitle =>
      'Bezahlte Gastbestellungen nicht gedruckt';

  @override
  String get homeSectionFloorPlan => 'Tischplan';

  @override
  String get floorPlanEmpty => 'Es wurde noch kein Tischplan eingerichtet.';

  @override
  String get floorPlanRefresh => 'Aktualisieren';

  @override
  String get adminTablesViewList => 'Liste';

  @override
  String get adminTablesViewPlan => 'Plan';

  @override
  String get floorPlanPhoneHint =>
      'Der Plan kann nur auf einem Tablet oder Computer bearbeitet werden.';

  @override
  String get floorPlanSize => 'Plangrösse';

  @override
  String get floorPlanWidth => 'Breite (Felder)';

  @override
  String get floorPlanHeight => 'Höhe (Felder)';

  @override
  String get floorPlanNotPlaced => 'Nicht platzierte Tische';

  @override
  String get floorPlanAllPlaced => 'Alle Tische sind platziert';

  @override
  String get floorPlanZones => 'Gruppenbereiche';

  @override
  String get floorPlanAllZones => 'Jede Gruppe hat einen Bereich';

  @override
  String get floorPlanDecoration => 'Ausstattung';

  @override
  String get floorPlanKindWall => 'Wand';

  @override
  String get floorPlanKindBar => 'Theke';

  @override
  String get floorPlanKindEntrance => 'Eingang';

  @override
  String get floorPlanKindLabel => 'Text';

  @override
  String get floorPlanDragHint =>
      'Elemente auf den Plan ziehen. Ein Element auf dem Plan antippen, um es zu ändern.';

  @override
  String get floorPlanColumn => 'Spalte';

  @override
  String get floorPlanRow => 'Zeile';

  @override
  String get floorPlanItemWidth => 'Breite';

  @override
  String get floorPlanItemHeight => 'Höhe';

  @override
  String floorPlanIncrease(String label) {
    return '$label erhöhen';
  }

  @override
  String floorPlanDecrease(String label) {
    return '$label verringern';
  }

  @override
  String get floorPlanShapeRound => 'Rund';

  @override
  String get floorPlanShapeRect => 'Rechteckig';

  @override
  String get floorPlanText => 'Text';

  @override
  String get floorPlanRemove => 'Vom Plan entfernen';

  @override
  String floorPlanZoneOf(String name) {
    return 'Bereich $name';
  }

  @override
  String get floorPlanDiscard => 'Änderungen verwerfen';

  @override
  String get floorPlanSaved => 'Tischplan gespeichert';

  @override
  String get floorPlanDiscardTitle => 'Änderungen verwerfen?';

  @override
  String get floorPlanDiscardText =>
      'Ihre Änderungen am Tischplan sind nicht gespeichert.';

  @override
  String get floorPlanStay => 'Bleiben';

  @override
  String get floorPlanDiscardConfirm => 'Verwerfen';

  @override
  String get floorPlanZoom => 'Zoom';

  @override
  String get floorPlanSelectHint =>
      'Wählen Sie ein Element auf dem Plan, um es zu ändern.';

  @override
  String get floorPlanExport => 'PDF exportieren';

  @override
  String get floorPlanExportTitle => 'Tischplan exportieren';

  @override
  String get floorPlanExportPaper => 'Papierformat';

  @override
  String get floorPlanExportConfirm => 'Exportieren';

  @override
  String get floorPlanExportSaveFirst => 'Zuerst den Plan speichern';
}
