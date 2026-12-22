// ignore: unused_import
import 'package:intl/intl.dart' as intl;

import 'app_localizations.dart';

// ignore_for_file: type=lint

/// The translations for Italian (`it`).
class AppLocalizationsIt extends AppLocalizations {
  AppLocalizationsIt([String locale = 'it']) : super(locale);

  @override
  String get languageName => 'Italiano';

  @override
  String get commonCancel => 'Annulla';

  @override
  String get commonSave => 'Salva';

  @override
  String get commonDelete => 'Elimina';

  @override
  String get commonClose => 'Chiudi';

  @override
  String get commonOk => 'OK';

  @override
  String get commonRetry => 'Riprova';

  @override
  String get commonEdit => 'Modifica';

  @override
  String get commonAdd => 'Aggiungi';

  @override
  String get commonBack => 'Indietro';

  @override
  String get commonYes => 'Sì';

  @override
  String get commonNo => 'No';

  @override
  String get commonConfirm => 'Conferma';

  @override
  String get authBusinessCodeRequired => 'Inserisci il codice dell\'attività';

  @override
  String get authConnectBusinessTitle => 'Collegarsi a questa attività?';

  @override
  String get authConnect => 'Collega';

  @override
  String get authBusinessCodeIntro =>
      'Inserisci il codice della tua attività. Il tuo amministratore lo conosce.';

  @override
  String get authBusinessCodeLabel => 'Codice attività';

  @override
  String get authContinue => 'Continua';

  @override
  String get authBusinessNotFound => 'Codice attività non trovato';

  @override
  String get authBusinessNotAvailable =>
      'Questa attività al momento non è disponibile';

  @override
  String get authBusinessNoConnection =>
      'Nessuna connessione. Controlla la connessione a Internet e riprova.';

  @override
  String get authLoginRequired => 'Inserisci nome utente e PIN';

  @override
  String get authUsername => 'Nome utente';

  @override
  String get authPin => 'PIN';

  @override
  String get authLogIn => 'Accedi';

  @override
  String get authChangeBusiness => 'Cambia attività';

  @override
  String get authSessionEnded => 'La sessione è scaduta. Accedi di nuovo.';

  @override
  String get homeSectionOrder => 'Ordine';

  @override
  String get homeSectionHistory => 'Storico';

  @override
  String get homeSectionCustomer => 'Clienti';

  @override
  String get homeSectionInvoices => 'Fatture';

  @override
  String get homeSectionReport => 'Report';

  @override
  String homeSectionItemsSetup(String items) {
    return 'Configura $items';
  }

  @override
  String get homeSectionTables => 'Tavoli';

  @override
  String get homeSectionPrinters => 'Stampanti';

  @override
  String get homeSectionStaff => 'Personale';

  @override
  String get homeSectionSettings => 'Impostazioni';

  @override
  String get homeSectionStation => 'Postazione';

  @override
  String get homeMore => 'Altro';

  @override
  String get homeLogOut => 'Esci';

  @override
  String homeBusinessLogoLabel(String name) {
    return 'Logo di $name';
  }

  @override
  String get homeBusinessLogo => 'Logo aziendale';

  @override
  String stationAlertStatus(String printer, String status) {
    return '$printer: $status';
  }

  @override
  String stationAlertStatusWaiting(String printer, String status, int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '$count comande in attesa',
      one: '1 comanda in attesa',
    );
    return '$printer: $status, $_temp0';
  }

  @override
  String stationAlertWaitingLong(String printer, int count, String seconds) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '$count comande in attesa',
      one: '1 comanda in attesa',
    );
    return '$printer: $_temp0 da $seconds s';
  }

  @override
  String stationAlertUnclear(String printer, int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '$count comande incerte',
      one: '1 comanda incerta',
    );
    return '$printer: $_temp0, controlla la pila';
  }

  @override
  String get stationNoPrinter =>
      'Nessuna stampante è assegnata a questa postazione.';

  @override
  String get stationNoTickets => 'Ancora nessuna comanda oggi.';

  @override
  String get stationArmSound => 'Tocca per attivare gli avvisi sonori';

  @override
  String stationLastPrinted(String label) {
    return 'ultima $label';
  }

  @override
  String get stationKindStorno => 'STORNO';

  @override
  String get stationKindReprint => 'ristampa';

  @override
  String stationStatusWaitingReason(String reason) {
    return 'In attesa: $reason';
  }

  @override
  String get stationStatusWaiting => 'In attesa';

  @override
  String get stationStatusPrinting => 'In stampa…';

  @override
  String get stationStatusPrinted => 'Stampata';

  @override
  String stationStatusUnclearOpen(String error) {
    return 'INCERTA: $error';
  }

  @override
  String get stationStatusUnclearResolved => 'Incerta, risolta';

  @override
  String stationStatusFailed(String error) {
    return 'Non riuscita: $error';
  }

  @override
  String stationTicketTable(String table) {
    return 'Tavolo $table';
  }

  @override
  String stationTicketSubtitle(String waiter, int count, String status) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '$count righe',
      one: '1 riga',
    );
    return '$waiter · $_temp0 · $status';
  }

  @override
  String get stationWasPrinted => 'È stata stampata';

  @override
  String get stationReprint => 'Ristampa';

  @override
  String get stationOrderTitle => 'Ordine';

  @override
  String stationOrderTitleTable(String table, String id) {
    return 'Tavolo $table · #$id';
  }

  @override
  String stationVoidTitle(String table) {
    return 'Annullare l\'ordine del tavolo $table?';
  }

  @override
  String get stationVoidOrder => 'Annulla ordine';

  @override
  String stationDone(String action) {
    return '$action: fatto';
  }

  @override
  String get stationVoided => 'Annullato';

  @override
  String stationVoidedBy(String who) {
    return 'Annullato da $who';
  }

  @override
  String stationVoidedAt(String station) {
    return 'Annullato su $station';
  }

  @override
  String stationVoidedByAt(String who, String station) {
    return 'Annullato da $who su $station';
  }

  @override
  String get stationCancelled => 'Stornata';

  @override
  String stationCancelledBy(String who) {
    return 'Stornata da $who';
  }

  @override
  String stationCancelledAt(String station) {
    return 'Stornata su $station';
  }

  @override
  String stationCancelledByAt(String who, String station) {
    return 'Stornata da $who su $station';
  }

  @override
  String stationCancelTitle(String qty, String name) {
    return 'Stornare $qty × $name?';
  }

  @override
  String get stationCancelLine => 'Storna riga';

  @override
  String get stationCancelButton => 'Storna';

  @override
  String get stationConfirmRequired =>
      'Motivo, nome utente e PIN sono obbligatori';

  @override
  String get stationReason => 'Motivo';

  @override
  String get stationYourUsername => 'Il tuo nome utente';

  @override
  String get stationYourPin => 'Il tuo PIN';

  @override
  String get bridgeTitle => 'Bridge di stampa';

  @override
  String get bridgeEmpty =>
      'Nessuna stampante USB è associata a questo dispositivo. Un amministratore la associa nella pagina Stampanti.';

  @override
  String get bridgeRunsTitle => 'La stampa USB funziona finché l\'app è aperta';

  @override
  String get bridgeRunsHint =>
      'Non serve tenere aperta questa schermata. Tieni l\'app in primo piano; i browser possono ritardare la stampa dalle schede nascoste.';

  @override
  String get bridgeHiddenTitle => 'Questa schermata era in background';

  @override
  String get bridgeHiddenHint =>
      'I browser possono rallentare le schede nascoste, quindi le comande possono stampare in ritardo. Se possibile, tieni l\'app aperta e la scheda visibile.';

  @override
  String get bridgeDismiss => 'Ignora';

  @override
  String get bridgeRemoved =>
      'Questa stampante è stata eliminata o associata a un altro dispositivo. Questo dispositivo non stampa più su di essa.';

  @override
  String get bridgeForget => 'Rimuovi da questo dispositivo';

  @override
  String bridgeStatus(String status) {
    return 'Stato: $status';
  }

  @override
  String bridgeWaiting(String count) {
    return 'In attesa: $count';
  }

  @override
  String bridgeServerUnreachable(String error) {
    return 'Server non raggiungibile ($error); nuovo tentativo in corso.';
  }

  @override
  String bridgeServerErrorStatus(String status) {
    return 'Errore del server $status';
  }

  @override
  String bridgeTicketPrinted(String time) {
    return 'Comanda stampata alle $time';
  }

  @override
  String bridgeTicketWaits(String reason, String time) {
    return 'Comanda in attesa: $reason ($time)';
  }

  @override
  String bridgeTicketUnclear(String reason, String time) {
    return 'Comanda incerta: $reason ($time)';
  }

  @override
  String bridgeTestPrinted(String time) {
    return 'Stampa di prova stampata alle $time';
  }

  @override
  String bridgeTestWaits(String reason, String time) {
    return 'Stampa di prova in attesa: $reason ($time)';
  }

  @override
  String bridgeTestUnclear(String reason, String time) {
    return 'Stampa di prova incerta: $reason ($time)';
  }

  @override
  String get bridgeStateReady => 'pronta';

  @override
  String get bridgeStateOffline => 'offline';

  @override
  String get bridgeStatePaperEnd => 'carta esaurita';

  @override
  String get bridgeStateCoverOpen => 'coperchio aperto';

  @override
  String get bridgeStatePaperNearEnd => 'carta quasi esaurita';

  @override
  String get bridgeStateUnknown => 'sconosciuto';

  @override
  String get bridgeDetailNotConnected => 'stampante USB non collegata';

  @override
  String get bridgeReasonOffline => 'stampante offline';

  @override
  String get bridgeReasonConnectionLost =>
      'connessione USB persa durante la stampa';

  @override
  String get bridgeReasonPaperEndPrinting => 'carta esaurita durante la stampa';

  @override
  String get apiNoConnection => 'Nessuna connessione al server';

  @override
  String apiErrorStatus(String status) {
    return 'Errore $status';
  }

  @override
  String orderTableLabel(String table) {
    return 'Tavolo $table';
  }

  @override
  String orderNumberTitle(String id) {
    return 'Ordine $id';
  }

  @override
  String get orderInvoiceStatusOpen => 'aperta';

  @override
  String get orderInvoiceStatusPaid => 'pagata';

  @override
  String get orderInvoiceStatusCancelled => 'annullata';

  @override
  String orderByWho(String who) {
    return 'da $who';
  }

  @override
  String orderAtStation(String station) {
    return 'a $station';
  }

  @override
  String get orderVoided => 'Annullato';

  @override
  String get orderCancelled => 'Annullata';

  @override
  String orderFieldRequired(String label) {
    return '$label è obbligatorio';
  }

  @override
  String get orderNoConnection =>
      'Nessuna connessione al server. Gli ordini non possono essere inviati finché non torna.';

  @override
  String get orderSendMaybeFailed =>
      'Connessione persa: l’ordine potrebbe essere arrivato o no. Inviarlo di nuovo è sicuro e non crea un secondo ordine.';

  @override
  String get orderTableInvalid => 'Da 1 a 10 lettere o cifre';

  @override
  String orderNoteTitle(String item) {
    return 'Nota per $item';
  }

  @override
  String get orderNote => 'Nota';

  @override
  String get orderChooseATable => 'Scegli un tavolo';

  @override
  String get orderChooseACustomer => 'Scegli un cliente';

  @override
  String orderForTable(String table) {
    return 'Ordine per il tavolo $table';
  }

  @override
  String orderForCustomer(String name) {
    return 'Ordine per $name';
  }

  @override
  String get orderPlain => 'Ordine';

  @override
  String orderSentMessage(String what, String send) {
    String _temp0 = intl.Intl.selectLogic(send, {
      'send': 'inviato',
      'invia': 'inviato',
      'confirm': 'confermato',
      'conferma': 'confermato',
      'sell': 'venduto',
      'vendi': 'venduto',
      'other': 'completato',
    });
    return '$what $_temp0';
  }

  @override
  String orderSentInvoiceFailed(String what, String send, String error) {
    String _temp0 = intl.Intl.selectLogic(send, {
      'send': 'inviato',
      'invia': 'inviato',
      'confirm': 'confermato',
      'conferma': 'confermato',
      'sell': 'venduto',
      'vendi': 'venduto',
      'other': 'completato',
    });
    return '$what $_temp0, ma la fattura non è stata emessa: $error. Emettila dallo storico.';
  }

  @override
  String orderInvoiceIssued(String number) {
    return 'Fattura $number emessa';
  }

  @override
  String orderInvoiceIssuedNoReceiptPrinter(String number) {
    return 'Fattura $number emessa, ma nessuno scontrino stampato: nessuna stampante ha gli scontrini attivi';
  }

  @override
  String orderInvoiceIssuedNoReceipt(String number, String error) {
    return 'Fattura $number emessa, ma nessuno scontrino stampato: $error';
  }

  @override
  String orderItemCount(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '$count articoli',
      one: '1 articolo',
    );
    return '$_temp0';
  }

  @override
  String get orderHideLines => 'Nascondi righe';

  @override
  String get orderShowLines => 'Mostra righe';

  @override
  String get orderTapToAdd => 'Tocca gli articoli per aggiungerli.';

  @override
  String get orderTotal => 'Totale';

  @override
  String orderSending(String send) {
    return '$send…';
  }

  @override
  String orderNothingToSend(String send) {
    String _temp0 = intl.Intl.selectLogic(send, {
      'invia': 'Niente da inviare',
      'conferma': 'Niente da confermare',
      'vendi': 'Niente da vendere',
      'other': 'Niente da $send',
    });
    return '$_temp0';
  }

  @override
  String orderSendAndInvoiceCount(String send, int count) {
    return '$send e fattura ($count)';
  }

  @override
  String orderSendCount(String send, int count) {
    return '$send ($count)';
  }

  @override
  String orderSendOnly(String send) {
    return 'Solo $send, fattura dopo';
  }

  @override
  String orderSendAndInvoice(String send) {
    return '$send e fattura';
  }

  @override
  String get orderChooseTable => 'Scegli tavolo';

  @override
  String get orderChange => 'Cambia';

  @override
  String get orderTableUnknown => 'Tavolo?';

  @override
  String orderCustomerTooltip(String name) {
    return 'Cliente: $name';
  }

  @override
  String get orderTable => 'Tavolo';

  @override
  String orderSwitchTitle(String from, int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '$count articoli',
      one: '1 articolo',
    );
    return 'Il tavolo $from ha $_temp0';
  }

  @override
  String orderSwitchQuestion(String from, String to) {
    return 'Portarli al tavolo $to o lasciarli al tavolo $from?';
  }

  @override
  String orderSwitchLeave(String from) {
    return 'Lascia al tavolo $from';
  }

  @override
  String orderSwitchTake(String to) {
    return 'Porta al tavolo $to';
  }

  @override
  String get orderOneLess => 'Uno in meno';

  @override
  String get orderOneMore => 'Uno in più';

  @override
  String get orderRemove => 'Rimuovi';

  @override
  String get orderCustomer => 'Cliente';

  @override
  String get orderCustomerOptional => 'Cliente (facoltativo)';

  @override
  String get orderNoCustomer => 'Nessun cliente';

  @override
  String orderCustomerWithNumber(String name, String number) {
    return '$name (n. $number)';
  }

  @override
  String get orderReason => 'Motivo';

  @override
  String orderCancelLineTitle(String qty, String name) {
    return 'Annullare $qty × $name?';
  }

  @override
  String get orderCancelLine => 'Annulla riga';

  @override
  String orderVoidTableTitle(String table) {
    return 'Annullare l’ordine del tavolo $table?';
  }

  @override
  String orderVoidCustomerTitle(String name) {
    return 'Annullare l’ordine di $name?';
  }

  @override
  String get orderVoidThisTitle => 'Annullare questo ordine?';

  @override
  String get orderVoidOrder => 'Annulla ordine';

  @override
  String orderSentInfo(String date, String time, String waiter) {
    return 'Inviato il $date alle $time da $waiter';
  }

  @override
  String orderTicketUnclear(String ticket, String error) {
    return '$ticket incerta: $error';
  }

  @override
  String orderTicketFailed(String ticket, String error) {
    return '$ticket non riuscita: $error';
  }

  @override
  String get orderCheckTickets =>
      'Controlla le comande alla stampante. Ristampa solo se manca.';

  @override
  String get orderFixPrinter =>
      'Sistema la stampante, poi ristampa la comanda.';

  @override
  String get orderReprint => 'Ristampa';

  @override
  String get orderNotInvoiced => 'Non fatturato';

  @override
  String orderInvoiceLabel(String invoice) {
    return 'Fattura $invoice';
  }

  @override
  String get orderIssueInvoice => 'Emetti fattura';

  @override
  String get orderOpenInvoice => 'Apri fattura';

  @override
  String get orderTickets => 'Comande';

  @override
  String get orderTicketName => 'Comanda';

  @override
  String orderPrinterTicket(String printer) {
    return 'Comanda $printer';
  }

  @override
  String get orderStorno => 'STORNO';

  @override
  String orderPrinterStorno(String printer) {
    return '$printer STORNO';
  }

  @override
  String get orderReprintName => 'Ristampa';

  @override
  String orderPrinterReprint(String printer) {
    return 'Ristampa $printer';
  }

  @override
  String get orderTicketReprinted => 'ristampata';

  @override
  String get orderTicketFoundPrinted => 'trovata stampata';

  @override
  String orderTicketWaiting(String reason) {
    return 'In attesa: $reason';
  }

  @override
  String get orderTicketPrinting => 'In stampa…';

  @override
  String get orderTicketPrinted => 'Stampata';

  @override
  String orderTicketUnclearStatus(String error) {
    return 'Incerta: $error';
  }

  @override
  String orderTicketFailedStatus(String error) {
    return 'Non riuscita: $error';
  }

  @override
  String get historySelectTime => 'Scegli ora';

  @override
  String get historyUseSelectedTime => 'Usa l’ora scelta';

  @override
  String historyDownloaded(String file) {
    return '$file scaricato';
  }

  @override
  String get historyPreviousDay => 'Giorno precedente';

  @override
  String get historyNextDay => 'Giorno successivo';

  @override
  String get historyToday => 'Oggi';

  @override
  String get historyExportCsv => 'Esporta in CSV';

  @override
  String get historySelectTable => 'Scegli tavolo';

  @override
  String get historyTime => 'Ora';

  @override
  String historyAmount(String currency) {
    return 'Importo ($currency)';
  }

  @override
  String get historyClearFilters => 'Cancella filtri';

  @override
  String get historyEmpty => 'Nessun ordine inviato in questo giorno.';

  @override
  String get historyNoMatch => 'Nessun ordine corrisponde ai filtri.';

  @override
  String get historyNoTables => 'Nessun tavolo attivo.';

  @override
  String historyTicketFailed(String error) {
    return 'Comanda non riuscita: $error';
  }

  @override
  String historyTicketUnclear(String error) {
    return 'Comanda incerta: $error';
  }

  @override
  String historyTicketWaiting(String error) {
    return 'Comanda in attesa: $error';
  }

  @override
  String get historyNotInvoiced => 'non fatturato';

  @override
  String get historyTicketFailedShort => 'Comanda non riuscita';

  @override
  String get historyTicketUnclearShort => 'Comanda incerta';

  @override
  String get historyPrinting => 'In stampa';

  @override
  String get tablePickerAll => 'Tutti';

  @override
  String get tablePickerFavorite => 'Gruppo preferito';

  @override
  String get tablePickerMakeFavorite => 'Imposta come gruppo preferito';

  @override
  String get menuEmpty => 'Il menu è vuoto.';

  @override
  String get menuAll => 'Tutto';

  @override
  String get menuProductsPerRow => 'Prodotti per riga';

  @override
  String get menuAuto => 'Auto';

  @override
  String menuDuration(String minutes) {
    return '$minutes min';
  }

  @override
  String get customerTitle => 'Cliente';

  @override
  String get customerSearchHint => 'Nome, numero, telefono o e-mail';

  @override
  String get customerNoneFound => 'Nessun cliente trovato.';

  @override
  String customerNumberShort(String number) {
    return 'N. $number';
  }

  @override
  String get customerNew => 'Nuovo cliente';

  @override
  String get customerFirstName => 'Nome';

  @override
  String get customerLastName => 'Cognome';

  @override
  String get customerPhone => 'Telefono';

  @override
  String get customerEmail => 'E-mail';

  @override
  String get customerStreet => 'Via';

  @override
  String get customerPostalCode => 'NPA';

  @override
  String get customerCity => 'Località';

  @override
  String get customerNote => 'Nota';

  @override
  String get customerNameRequired => 'Nome o cognome obbligatorio';

  @override
  String customerEditTitle(String name) {
    return 'Modifica $name';
  }

  @override
  String get customerDuplicateTitle => 'Questo cliente potrebbe esistere già';

  @override
  String get customerDuplicateHint =>
      'Tocca un cliente per usarlo o creane comunque uno nuovo.';

  @override
  String get customerCreateAnyway => 'Crea comunque';

  @override
  String get customerShowInactive => 'Mostra clienti inattivi';

  @override
  String get customerInactive => 'inattivo';

  @override
  String customerDeleteTitle(String name) {
    return 'Eliminare $name?';
  }

  @override
  String get customerDeleteText =>
      'Un cliente senza ordini viene rimosso. Un cliente con ordini viene anonimizzato: nome e contatti vengono rimossi, le fatture emesse conservano la loro copia per il periodo di conservazione.';

  @override
  String get customerAnonymized => 'Cliente anonimizzato';

  @override
  String customerSaved(String name) {
    return '$name salvato';
  }

  @override
  String get customerDeactivate => 'Disattiva';

  @override
  String get customerReactivate => 'Riattiva';

  @override
  String get customerExport => 'Esporta dati';

  @override
  String customerNumberLine(String number) {
    return 'Cliente n. $number';
  }

  @override
  String get customerInvoices => 'Fatture';

  @override
  String customerRevenue(String currency, String amount) {
    return 'Fatturato $currency $amount';
  }

  @override
  String get customerNoInvoices => 'Ancora nessuna fattura.';

  @override
  String get invoiceStatusOpen => 'aperta';

  @override
  String get invoiceStatusPaid => 'pagata';

  @override
  String get invoiceStatusCancelled => 'annullata';

  @override
  String get invoicesFilterAll => 'tutte';

  @override
  String get invoicesPrevMonth => 'Mese precedente';

  @override
  String get invoicesNextMonth => 'Mese successivo';

  @override
  String get invoicesSearchHint => 'Numero o cliente';

  @override
  String get invoicesEmpty => 'Nessuna fattura.';

  @override
  String get invoiceMonthJanuary => 'gennaio';

  @override
  String get invoiceMonthFebruary => 'febbraio';

  @override
  String get invoiceMonthMarch => 'marzo';

  @override
  String get invoiceMonthApril => 'aprile';

  @override
  String get invoiceMonthMay => 'maggio';

  @override
  String get invoiceMonthJune => 'giugno';

  @override
  String get invoiceMonthJuly => 'luglio';

  @override
  String get invoiceMonthAugust => 'agosto';

  @override
  String get invoiceMonthSeptember => 'settembre';

  @override
  String get invoiceMonthOctober => 'ottobre';

  @override
  String get invoiceMonthNovember => 'novembre';

  @override
  String get invoiceMonthDecember => 'dicembre';

  @override
  String get invoiceReason => 'Motivo';

  @override
  String get invoiceMarkedPaid => 'Segnata come pagata';

  @override
  String invoiceCancelTitle(String number) {
    return 'Annullare la fattura $number?';
  }

  @override
  String get invoiceCancelAction => 'Annulla fattura';

  @override
  String get invoiceCancelled => 'Fattura annullata';

  @override
  String invoiceUndoTitle(String number) {
    return 'Rimettere $number su aperta?';
  }

  @override
  String get invoiceUndoPayment => 'Annulla pagamento';

  @override
  String get invoicePaymentRemoved => 'Pagamento rimosso';

  @override
  String get invoiceTitle => 'Fattura';

  @override
  String invoiceTitleNumber(String number) {
    return 'Fattura $number';
  }

  @override
  String invoiceCancelledBy(String name, String reason) {
    return 'Annullata da $name: $reason';
  }

  @override
  String invoiceCancelledReason(String reason) {
    return 'Annullata: $reason';
  }

  @override
  String invoiceTotal(String currency) {
    return 'Totale $currency';
  }

  @override
  String invoiceVatNumber(String uid) {
    return 'N. IVA $uid';
  }

  @override
  String invoiceVatRow(String rate, String vat, String net) {
    return 'IVA $rate %: $vat (netto $net)';
  }

  @override
  String invoicePaidOn(String date, String method, String user) {
    return 'Pagata il $date con $method (registrata da $user)';
  }

  @override
  String invoiceRemovedPayment(
    String method,
    String date,
    String reason,
    String user,
  ) {
    return 'Pagamento rimosso: $method, $date – $reason ($user)';
  }

  @override
  String get invoiceNoReceipt =>
      'Nessuno scontrino stampato: nessuna stampante ha gli scontrini attivi';

  @override
  String get invoiceCopySent => 'Copia inviata alla stampante scontrini';

  @override
  String invoiceSaved(String name) {
    return '$name salvato';
  }

  @override
  String get invoicePrintCopy => 'Stampa copia';

  @override
  String get invoiceDownloadPdf => 'Scarica PDF';

  @override
  String get invoiceMarkPaid => 'Segna come pagata';

  @override
  String get paymentCash => 'Contanti';

  @override
  String get paymentCard => 'Carta';

  @override
  String get paymentTwint => 'TWINT';

  @override
  String get paymentBankTransfer => 'Bonifico';

  @override
  String get invoiceWithoutCustomer => 'Senza cliente';

  @override
  String get invoiceReceiptPrinted => 'Scontrino stampato';

  @override
  String get invoiceReceiptWaiting => 'Scontrino in attesa';

  @override
  String invoiceReceiptWaitingReason(String reason) {
    return 'Scontrino in attesa: $reason';
  }

  @override
  String get invoiceReceiptPrinting => 'Stampa scontrino in corso';

  @override
  String get invoiceReceiptUnclear =>
      'Scontrino incerto: controlla lo scontrino e stampa una copia se serve';

  @override
  String invoiceReceiptFailed(String error) {
    return 'Scontrino non riuscito: $error';
  }

  @override
  String get invoiceReceiptUnknownError => 'errore sconosciuto';

  @override
  String invoiceReceiptOnPrinter(String printer, String status) {
    return '$printer: $status';
  }

  @override
  String get adminMenuAddCategory => 'Aggiungi categoria';

  @override
  String get adminMenuRenameCategory => 'Rinomina categoria';

  @override
  String adminMenuDeleteItemTitle(String name) {
    return 'Eliminare $name?';
  }

  @override
  String adminMenuDeleteItemText(String item, String items) {
    return 'La voce viene rimossa definitivamente da $items. È possibile solo se non è mai stata ordinata.';
  }

  @override
  String adminMenuAddItem(String item, String items) {
    return 'Aggiungi a $items';
  }

  @override
  String adminMenuInactiveHint(String itemsLower, String items) {
    return 'Le voci inattive di $items non vengono proposte negli ordini';
  }

  @override
  String get adminMenuCategories => 'Categorie';

  @override
  String get adminMenuRename => 'Rinomina';

  @override
  String get adminMenuStart => 'Aggiungi una categoria per iniziare.';

  @override
  String get adminMenuCategoryEmpty =>
      'Ancora nessuna voce in questa categoria.';

  @override
  String get adminMenuInactive => 'non attivo';

  @override
  String adminMenuCannotDelete(String name) {
    return 'Impossibile eliminare $name';
  }

  @override
  String get adminMenuDeactivateInstead => 'Disattiva invece';

  @override
  String get adminMenuName => 'Nome';

  @override
  String get adminMenuReplaceImage => 'Sostituisci immagine';

  @override
  String get adminMenuChooseImage => 'Scegli immagine';

  @override
  String get adminMenuRemoveImage => 'Rimuovi immagine';

  @override
  String get adminMenuImageFormats => 'JPEG, PNG o WebP, max. 5 MB';

  @override
  String get adminMenuTileColour => 'Colore del riquadro senza immagine';

  @override
  String adminMenuEditItem(String name) {
    return 'Modifica $name';
  }

  @override
  String get adminMenuPrice => 'Prezzo';

  @override
  String get adminMenuDuration => 'Durata (facoltativa)';

  @override
  String get adminMenuMinutes => 'min';

  @override
  String get adminMenuVatRate => 'Aliquota IVA';

  @override
  String get adminMenuCategory => 'Categoria';

  @override
  String get adminMenuDescription => 'Descrizione breve (facoltativa)';

  @override
  String get adminMenuActive => 'Attivo';

  @override
  String get adminMenuColourAutomatic => 'Automatico';

  @override
  String adminMenuColourNumber(int number) {
    return 'Colore $number';
  }

  @override
  String staffPinWasReset(String name) {
    return 'Il PIN di $name è stato reimpostato';
  }

  @override
  String get staffAdd => 'Aggiungi collaboratore';

  @override
  String staffRoleInText(String roleLower, String role) {
    return '$role';
  }

  @override
  String get staffInactive => 'non attivo';

  @override
  String get staffResetPin => 'Reimposta PIN';

  @override
  String staffEdit(String name) {
    return 'Modifica $name';
  }

  @override
  String get staffUsername => 'Nome utente';

  @override
  String get staffDisplayName => 'Nome visualizzato';

  @override
  String get staffPin => 'PIN (4–8 cifre)';

  @override
  String get staffStationPrinters => 'Stampanti mostrate da questa postazione';

  @override
  String get staffActive => 'Attivo';

  @override
  String get staffInactiveHint =>
      'I collaboratori non attivi non possono accedere';

  @override
  String staffResetPinFor(String name) {
    return 'Reimposta il PIN di $name';
  }

  @override
  String get staffNewPin => 'Nuovo PIN (4–8 cifre)';

  @override
  String get roleAdmin => 'Admin';

  @override
  String get roleStation => 'Postazione';

  @override
  String adminTablesDeleteGroupTitle(String name) {
    return 'Eliminare il gruppo $name?';
  }

  @override
  String get adminTablesDeleteGroupText =>
      'I suoi tavoli restano senza gruppo.';

  @override
  String adminTablesDeleteTitle(String number) {
    return 'Eliminare il tavolo $number?';
  }

  @override
  String get adminTablesDeleteText =>
      'Gli ordini già inviati mantengono il numero del tavolo.';

  @override
  String adminTablesDeleteCount(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '$count tavoli',
      one: '1 tavolo',
    );
    return 'Eliminare $_temp0?';
  }

  @override
  String get adminTablesNoGroup => 'Senza gruppo';

  @override
  String adminTablesCount(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '$count tavoli',
      one: '1 tavolo',
      zero: 'Nessun tavolo',
    );
    return '$_temp0';
  }

  @override
  String get adminTablesMoveUp => 'Sposta su';

  @override
  String get adminTablesMoveDown => 'Sposta giù';

  @override
  String get adminTablesDeleteGroup => 'Elimina gruppo';

  @override
  String get adminTablesCollapse => 'Comprimi';

  @override
  String get adminTablesExpand => 'Espandi';

  @override
  String get adminTablesCollapseAll => 'Comprimi tutto';

  @override
  String get adminTablesExpandAll => 'Espandi tutto';

  @override
  String adminTablesTable(String number) {
    return 'Tavolo $number';
  }

  @override
  String get adminTablesInactive => 'inattivo';

  @override
  String get adminTablesSelectHint =>
      'Tocca i tavoli o un gruppo per selezionarli';

  @override
  String get adminTablesSelect => 'Seleziona';

  @override
  String get adminTablesAddGroup => 'Aggiungi gruppo';

  @override
  String adminTablesSelected(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '$count selezionati',
      one: '1 selezionato',
    );
    return '$_temp0';
  }

  @override
  String adminTablesDeleteSelected(int count) {
    return 'Elimina $count';
  }

  @override
  String get adminTablesAdd => 'Aggiungi tavolo';

  @override
  String get adminTablesEmpty =>
      'Ancora nessun tavolo. Finché non ne aggiungi, il personale digita il tavolo a mano.';

  @override
  String adminTablesEdit(String number) {
    return 'Modifica tavolo $number';
  }

  @override
  String get adminTablesNumber => 'Numero';

  @override
  String get adminTablesNumberHelper => 'Mostrato su ordini e comande';

  @override
  String get adminTablesNameOptional => 'Nome (facoltativo)';

  @override
  String get adminTablesNameHint => 'p. es. Finestra terrazza';

  @override
  String get adminTablesGroup => 'Gruppo';

  @override
  String get adminTablesActive => 'Attivo';

  @override
  String get adminTablesInactiveHint =>
      'I tavoli inattivi sono nascosti al personale';

  @override
  String adminTablesRenameGroup(String name) {
    return 'Rinomina gruppo $name';
  }

  @override
  String get adminTablesName => 'Nome';

  @override
  String get adminTablesGroupNameHint => 'p. es. Fila 1 o Terrazza';

  @override
  String get printerNoUsbConnected =>
      'Nessuna stampante USB è collegata a questo dispositivo';

  @override
  String get printerWhichUsb => 'Quale stampante USB?';

  @override
  String printerPairedWithDevice(String name) {
    return '$name è associata a questo dispositivo';
  }

  @override
  String get printerUsbPrinters => 'Stampanti USB';

  @override
  String get printerUsbOnThisDevice => 'Stampante USB su questo dispositivo';

  @override
  String get printerUsbPrintersOnThisDevice =>
      'Stampanti USB su questo dispositivo';

  @override
  String get printerUsbNone =>
      'Ancora nessuna stampante USB collegata o consentita';

  @override
  String printerPairedName(String name) {
    return 'Associata: $name';
  }

  @override
  String get printerUsbKeepRunning =>
      'Le stampanti USB associate stampano automaticamente finché questa app è in esecuzione. Tieni l\'app in primo piano; le schede del browser nascoste possono ritardare la stampa.';

  @override
  String get printerOpenBridge => 'Apri il ponte di stampa';

  @override
  String printerTestSent(String name) {
    return 'Stampa di prova inviata a $name';
  }

  @override
  String printerTestFailed(String name, String error) {
    return 'Stampa di prova su $name non riuscita: $error';
  }

  @override
  String get printerAdd => 'Aggiungi stampante';

  @override
  String get printerFindInNetwork => 'Cerca stampanti nella rete';

  @override
  String get printerNeedsDevice => 'La stampa richiede un dispositivo in sede';

  @override
  String get printerCloudHint =>
      'Questa installazione è nel cloud e non può cercare stampanti di rete. Le stampanti USB associate a un dispositivo in funzione restano disponibili e possono essere provate qui.';

  @override
  String printerNotPrinted(String categories) {
    return 'Non stampate: $categories';
  }

  @override
  String get printerNotPrintedHint =>
      'Nessuna stampante attiva stampa queste categorie. Assegnale a una stampante se servono le loro comande.';

  @override
  String get printerInactive => 'inattiva';

  @override
  String get printerPairedHere => 'Associata a questo dispositivo';

  @override
  String get printerPairedElsewhere => 'Associata a un altro dispositivo';

  @override
  String get printerStationNeverConnected => 'mai connessa';

  @override
  String printerStationLastSeen(String time) {
    return 'ultimo contatto $time';
  }

  @override
  String printerStatusLine(String status) {
    return 'Stato: $status';
  }

  @override
  String get printerStateReady => 'pronta';

  @override
  String get printerStateOffline => 'offline';

  @override
  String get printerStatePaperEnd => 'carta esaurita';

  @override
  String get printerStateCoverOpen => 'coperchio aperto';

  @override
  String get printerStatePaperNearEnd => 'carta quasi esaurita';

  @override
  String get printerStateUnknown => 'sconosciuto';

  @override
  String get printerTest => 'Prova';

  @override
  String printerPrintsTickets(String categories) {
    return 'Comande: $categories';
  }

  @override
  String get printerNoCategories => 'nessuna categoria';

  @override
  String get printerReceipts => 'Ricevute';

  @override
  String get printerPrintsNothing => 'Non stampa nulla';

  @override
  String printerEdit(String name) {
    return 'Modifica $name';
  }

  @override
  String get printerName => 'Nome';

  @override
  String get printerNameHint => 'p. es. Cucina';

  @override
  String get printerTickets => 'Comande';

  @override
  String get printerTicketsHint => 'Stampa le righe delle categorie scelte';

  @override
  String get printerReceiptsHint => 'Stampa le ricevute delle fatture';

  @override
  String get printerActive => 'Attiva';

  @override
  String printerConnectionValue(String connection) {
    return 'Connessione: $connection';
  }

  @override
  String get printerConnectionFromNewerApp =>
      'Configurata con un\'app più recente; resta invariata.';

  @override
  String get printerConnection => 'Connessione';

  @override
  String get printerConnectionEscpos => 'ESC/POS nella rete';

  @override
  String get printerConnectionUsb => 'USB su un dispositivo';

  @override
  String get printerAddress => 'Indirizzo';

  @override
  String get printerAddressHint => 'p. es. 192.168.1.50';

  @override
  String get printerDeviceId => 'ID dispositivo ePOS';

  @override
  String get printerPort => 'Porta';

  @override
  String get printerUsbOnADevice => 'Stampante USB su un dispositivo';

  @override
  String get printerUsbBridgeHint =>
      'Stampa finché la schermata Ponte di stampa è aperta su quel dispositivo.';

  @override
  String get printerPairAgain => 'Associa di nuovo';

  @override
  String get printerPaperWidth => 'Larghezza carta';

  @override
  String get printerPaper80 => '80 mm (48 caratteri)';

  @override
  String get printerPaper58 => '58 mm (32 caratteri)';

  @override
  String get printerAddressPublic =>
      'Questo indirizzo non è in una rete locale. Controlla eventuali errori, p. es. 192.1.168.x invece di 192.168.1.x.';

  @override
  String printerAddressInUse(String names, int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: 'usano',
      one: 'usa',
    );
    return '$names $_temp0 già questo indirizzo.';
  }

  @override
  String get printerNoCategoriesYet =>
      'Ancora nessuna categoria. Creale prima nel menu.';

  @override
  String printerDeleteTitle(String name) {
    return 'Eliminare $name?';
  }

  @override
  String get printerDeleteText =>
      'Le comande già stampate mantengono il suo nome. Le sue categorie non vengono più stampate, a meno che un\'altra stampante non le abbia.';

  @override
  String printerAddedAs(String name) {
    return 'Aggiunta come $name';
  }

  @override
  String get printerEposReady => 'ePOS-Print pronta';

  @override
  String get printerEscposReady => 'ESC/POS pronta (porta 9100)';

  @override
  String get printerEposOff =>
      'Stampante Epson, ePOS-Print disattivato: attivalo nella sua configurazione web, poi cerca di nuovo';

  @override
  String get printerOpenSetup => 'Apri configurazione';

  @override
  String get printerNotAnswering => 'Non risponde';

  @override
  String get printerNotEpson => 'Non è una stampante Epson';

  @override
  String get printerReasonNoConnection => 'nessuna connessione';

  @override
  String get printerReasonNoAnswerInTime => 'nessuna risposta in tempo';

  @override
  String get printerReasonNotEpson => 'non è una stampante Epson';

  @override
  String get printerNetwork => 'Rete';

  @override
  String get printerNetworkHint =>
      'Rete di questo dispositivo, p. es. 192.168.1, o l\'indirizzo di una stampante';

  @override
  String get printerSearch => 'Cerca';

  @override
  String printerSearchSlow(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '$count hanno risposto lentamente',
      one: '1 ha risposto lentamente',
    );
    return '$_temp0';
  }

  @override
  String printerSearchChecked(String address, String seconds) {
    return '$address controllato in $seconds s';
  }

  @override
  String printerSearchSearched(String network, String seconds) {
    return '$network.x cercata in $seconds s';
  }

  @override
  String get printerFindPrinters => 'Cerca stampanti';

  @override
  String get printerSearching => 'Ricerca in corso… non viene stampato nulla';

  @override
  String printerSearchEmpty(String network) {
    return 'Nessuna stampante trovata in $network.x.';
  }

  @override
  String get printerFixedIpHint =>
      'Riserva un IP fisso per ogni stampante nel router, così il suo indirizzo non cambia.';

  @override
  String printerOpenTicketsDeleteTitle(String name) {
    return 'Elimina $name';
  }

  @override
  String printerOpenTicketsDeactivateTitle(String name) {
    return 'Disattiva $name';
  }

  @override
  String printerOpenTicketsCount(String name, int count, int unclear) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '$count comande aperte',
      one: '1 comanda aperta',
    );
    String _temp1 = intl.Intl.pluralLogic(
      unclear,
      locale: localeName,
      other: ' ($unclear incerte)',
      one: ' (1 incerta)',
      zero: '',
    );
    return '$name ha $_temp0$_temp1.';
  }

  @override
  String get printerOpenTicketsBeforeDelete =>
      'Prima dell\'eliminazione, scegli cosa farne.';

  @override
  String get printerOpenTicketsBeforeDeactivate =>
      'Una stampante inattiva non stampa nulla: scegli cosa farne.';

  @override
  String get printerRedirectTo => 'Reindirizza a';

  @override
  String get printerRedirectHint =>
      'Reindirizza: le comande in attesa vengono stampate lì con il suo nome e i numeri successivi. Le comande incerte vi passano senza stampa; le sue postazioni chiedono se sono state stampate.';

  @override
  String get printerOnlyDiscard =>
      'Nessun\'altra stampante è attiva, quindi le comande possono solo essere scartate.';

  @override
  String get printerDiscardHintDelete =>
      'Scarta: le comande in attesa vengono segnate come non riuscite con «stampante eliminata».';

  @override
  String printerDiscardHintDeactivate(String name) {
    return 'Scarta: le comande in attesa vengono segnate come non riuscite con «nessuna stampante attiva». Le comande incerte restano su $name.';
  }

  @override
  String get printerUnclearCannotDiscard =>
      'Le comande incerte non possono essere scartate: scegli una stampante di destinazione o risolvile prima alla postazione.';

  @override
  String get printerDiscard => 'Scarta';

  @override
  String get printerRedirect => 'Reindirizza';

  @override
  String get featureTables => 'Tavoli';

  @override
  String get featureStations => 'Postazioni';

  @override
  String get featureCustomers => 'Clienti';

  @override
  String get featureInvoices => 'Fatture';

  @override
  String get featureSalesReport => 'Report vendite';

  @override
  String get featureInventory => 'Inventario';

  @override
  String get featureHelpTables =>
      'Gli ordini appartengono a un tavolo; gestione tavoli';

  @override
  String get featureHelpStations => 'Account postazione con la vista comande';

  @override
  String get featureHelpCustomers =>
      'Schede clienti; gli ordini possono avere un cliente';

  @override
  String get featureHelpInvoices =>
      'Fatture, ricevute e PDF, con o senza cliente';

  @override
  String get featureHelpSalesReport => 'Report mensile vendite ed export Excel';

  @override
  String get featureHelpInventory =>
      'Scorte per articolo, articoli esauriti, entrate merci e conteggi';

  @override
  String featureNeeds(String feature) {
    return 'Richiede $feature';
  }

  @override
  String featureSwitchOffFirst(String feature) {
    return 'Disattiva prima $feature';
  }

  @override
  String featureSwitchOffTitle(String feature) {
    return 'Disattivare $feature?';
  }

  @override
  String get featureSwitchOffMessage =>
      'Le sue funzioni vengono nascoste su tutti i dispositivi, ma tutti i dati restano. Puoi riattivarla in qualsiasi momento.';

  @override
  String get featureSwitchOffAction => 'Disattiva';

  @override
  String get templateEvent => 'Evento';

  @override
  String get templateRestaurant => 'Ristorante';

  @override
  String get templateSalon => 'Salone';

  @override
  String get templateCounter => 'Vendita al banco';

  @override
  String get templateCustom => 'Personalizzato';

  @override
  String templateApplyTitle(String template) {
    return 'Applicare il modello $template?';
  }

  @override
  String get templateApplyMessage =>
      'Imposta le funzioni e i termini di questo modello. Dati come ordini, fatture e clienti restano invariati. Tutti i dispositivi mostrano le nuove funzioni al prossimo aggiornamento.';

  @override
  String get templateApplyAction => 'Applica';

  @override
  String get languageTitle => 'Lingua';

  @override
  String get languageHelp =>
      'La lingua delle app, delle comande e delle fatture di questa attività. Vale dopo il salvataggio.';

  @override
  String get languageReadOnlyHelp => 'Solo un admin può cambiare la lingua.';

  @override
  String settingsLoggedInAs(String name) {
    return 'Accesso come $name';
  }

  @override
  String get settingsFieldBusinessName => 'Nome dell\'attività';

  @override
  String get settingsFieldStreet => 'Via';

  @override
  String get settingsFieldPostalCode => 'NAP';

  @override
  String get settingsFieldCity => 'Località';

  @override
  String get settingsFieldPhone => 'Telefono';

  @override
  String get settingsFieldEmail => 'E-mail';

  @override
  String get settingsFieldWebsite => 'Sito web';

  @override
  String get settingsFieldIban => 'IBAN';

  @override
  String get settingsFieldAccountHolder => 'Intestatario del conto';

  @override
  String get settingsFieldVatUid => 'Numero IVA (IDI)';

  @override
  String get settingsSaved => 'Impostazioni salvate';

  @override
  String get settingsLogoTitle => 'Logo';

  @override
  String get settingsLogoHelp =>
      'PNG, JPEG o WebP, al massimo 5 MB. Appare sul PDF A4 delle fatture emesse da ora in poi. Su carta si stampa in bianco e nero; una versione in bianco e nero rende meglio.';

  @override
  String get settingsLogoUpload => 'Carica logo';

  @override
  String get settingsLogoReplace => 'Sostituisci';

  @override
  String get settingsLogoRemove => 'Rimuovi';

  @override
  String get settingsLogoOnTickets => 'Logo sulle comande';

  @override
  String get settingsLogoOnTicketsHelp =>
      'Le comande di cucina, bar e STORNO stampano il logo sotto il numero. Verificalo con una stampa di prova.';

  @override
  String get settingsLogoOnReceipts => 'Logo sulle ricevute';

  @override
  String get settingsLogoOnReceiptsHelp =>
      'Le ricevute delle fatture stampano il logo sopra il nome dell\'attività.';

  @override
  String get settingsTermsSaved => 'Termini salvati';

  @override
  String get settingsTemplateTitle => 'Modello di attività';

  @override
  String settingsTemplateCurrent(String template) {
    return 'Attuale: $template. Un modello imposta funzioni e termini; puoi modificarli in seguito.';
  }

  @override
  String get settingsFeaturesTitle => 'Funzioni';

  @override
  String get settingsTermsTitle => 'Termini';

  @override
  String get settingsTermsHelp =>
      'Come le app chiamano queste cose. I ruoli salvati non cambiano.';

  @override
  String get settingsTermWaiter => 'Ruolo cameriere';

  @override
  String get settingsTermItems => 'Voci del menu';

  @override
  String get settingsTermSend => 'Invio di un ordine';

  @override
  String get settingsTermsSave => 'Salva termini';

  @override
  String get settingsCurrencyTitle => 'Valuta';

  @override
  String get settingsCurrencyHelp =>
      'Usata in tutta l\'app, nelle fatture, ricevute e report. Gli importi hanno due decimali; nessuna conversione di valuta.';

  @override
  String get settingsCurrencyLocked =>
      'Bloccata dopo l\'invio del primo ordine per proteggere ordini e fatture esistenti.';

  @override
  String get settingsCurrencyChoose => 'Scegli valuta';

  @override
  String get settingsCurrencySearch => 'Cerca valute';

  @override
  String get settingsCurrencyNone => 'Nessuna valuta trovata';

  @override
  String get settingsDetailsTitle => 'Dati dell\'attività';

  @override
  String get settingsDetailsHelp =>
      'Appaiono su ogni fattura. Nome, via, NAP e località sono obbligatori.';

  @override
  String get settingsDetailsHelpNoInvoices =>
      'Servono solo con le fatture attive.';

  @override
  String get settingsVat => 'Mostra IVA sulle fatture';

  @override
  String get settingsVatHelp => 'Vale per le fatture emesse da ora in poi.';

  @override
  String get reportPrevMonth => 'Mese precedente';

  @override
  String get reportNextMonth => 'Mese successivo';

  @override
  String get reportDateRange => 'Periodo';

  @override
  String get reportExcel => 'Excel';

  @override
  String reportSaved(String name) {
    return '$name salvato';
  }

  @override
  String get reportTabDays => 'Giorni';

  @override
  String get reportTabServices => 'Servizi';

  @override
  String get reportTabCustomers => 'Clienti';

  @override
  String reportInvoiceCount(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '$count fatture',
      one: '1 fattura',
    );
    return '$_temp0';
  }

  @override
  String reportCustomerNumber(String number, String invoices) {
    return 'N. $number · $invoices';
  }

  @override
  String reportRevenue(String currency) {
    return 'Fatturato $currency';
  }

  @override
  String get reportInvoices => 'Fatture';

  @override
  String reportPaid(String currency) {
    return 'Pagato $currency';
  }

  @override
  String reportOpen(String currency) {
    return 'Aperto $currency';
  }

  @override
  String reportPaidBy(String methods) {
    return 'Pagato con: $methods';
  }

  @override
  String reportVat(
    String rate,
    String currency,
    String vat,
    String net,
    String gross,
  ) {
    return 'IVA $rate %: $currency $vat (netto $currency $net, lordo $currency $gross)';
  }

  @override
  String get reportMethodCash => 'Contanti';

  @override
  String get reportMethodCard => 'Carta';

  @override
  String get reportMethodTwint => 'TWINT';

  @override
  String get reportMethodBankTransfer => 'Bonifico bancario';

  @override
  String get exportTitle => 'Esporta ordini in CSV';

  @override
  String exportFrom(String date) {
    return 'Dal $date';
  }

  @override
  String exportTo(String date) {
    return 'Al $date';
  }

  @override
  String get exportStatusSent => 'Inviati';

  @override
  String get exportStatusVoided => 'Stornati';

  @override
  String get exportStatusAll => 'Tutti';

  @override
  String get exportDownload => 'Scarica';

  @override
  String get printerUsbUnsupported =>
      'Le stampanti USB richiedono Chrome o Edge su un computer, oppure l’app Android.';

  @override
  String get authTrialEnded =>
      'Il periodo di prova di questa attività è terminato. La persona di contatto ha ricevuto un\'e-mail con i prossimi passi.';

  @override
  String get authRegisterBusiness => 'Registra una nuova attività';

  @override
  String trialDaysLeft(int days, String date) {
    String _temp0 = intl.Intl.pluralLogic(
      days,
      locale: localeName,
      other: 'Ancora $days giorni di prova, fino al $date',
      one: 'Ancora 1 giorno di prova, fino al $date',
      zero: 'Ultimo giorno di prova: $date',
    );
    return '$_temp0';
  }

  @override
  String get trialDetailsByEmail => 'I dettagli sono stati inviati per e-mail.';

  @override
  String get trialRequestLicense => 'Richiedi una licenza';

  @override
  String get homeSectionInventory => 'Inventario';

  @override
  String inventoryLowCount(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '$count articoli in esaurimento',
      one: '1 articolo in esaurimento',
      zero: 'Nessun articolo in esaurimento',
    );
    return '$_temp0';
  }

  @override
  String get inventoryFilterLow => 'Scorte basse';

  @override
  String get inventoryJournal => 'Registro';

  @override
  String get inventoryNotTracked => 'Senza gestione scorte';

  @override
  String inventoryStock(String stock) {
    return 'Scorta $stock';
  }

  @override
  String inventoryStockMin(String stock, String min) {
    return 'Scorta $stock · minimo $min';
  }

  @override
  String get inventoryLow => 'In esaurimento';

  @override
  String get inventoryEmpty => 'Ancora nessun articolo';

  @override
  String get inventoryNoLowItems => 'Nessun articolo è in esaurimento';

  @override
  String get inventorySelectItem => 'Scegli un articolo';

  @override
  String get inventoryTrack => 'Gestisci scorte';

  @override
  String get inventoryUntrack => 'Termina gestione';

  @override
  String inventoryUntrackTitle(String item) {
    return 'Terminare la gestione di $item?';
  }

  @override
  String get inventoryUntrackMessage =>
      'L\'articolo torna illimitato. Il registro resta; per gestirlo di nuovo serve una nuova scorta iniziale.';

  @override
  String get inventoryEditMin => 'Scorta minima';

  @override
  String get inventoryReceipt => 'Entrata merci';

  @override
  String get inventoryCount => 'Conteggio';

  @override
  String get inventoryStartStock => 'Scorta iniziale';

  @override
  String get inventoryMinOptional => 'Scorta minima (facoltativa)';

  @override
  String get inventoryQty => 'Pezzi';

  @override
  String get inventoryNoteOptional => 'Nota (facoltativa)';

  @override
  String get inventoryCounted => 'Scorta contata';

  @override
  String get inventoryReason => 'Motivo';

  @override
  String get inventoryReasonRequired => 'Inserisci un motivo';

  @override
  String inventoryWholeNumber(String min) {
    return 'Inserisci un numero intero da $min a 99 999';
  }

  @override
  String get inventoryKindStart => 'Inizio gestione';

  @override
  String get inventoryKindReceipt => 'Entrata merci';

  @override
  String get inventoryKindCount => 'Conteggio';

  @override
  String get inventoryKindSale => 'Vendita';

  @override
  String get inventoryKindCancel => 'Storno';

  @override
  String inventoryOrderRef(String id) {
    return 'Ordine $id';
  }

  @override
  String inventoryJournalOf(String item) {
    return 'Registro: $item';
  }

  @override
  String get inventoryJournalAll => 'Registro di tutti gli articoli';

  @override
  String get inventoryNoMovements => 'Nessuna voce in questo periodo';

  @override
  String get menuSoldOut => 'Esaurito';

  @override
  String orderStockLeft(String count) {
    return 'rimasti $count';
  }

  @override
  String inventoryReserved(String reserved) {
    return '$reserved riservati';
  }

  @override
  String get inventoryGuestSale => 'Ordine ospite';

  @override
  String get featureSelfOrdering => 'Ordinazione autonoma';

  @override
  String get featureHelpSelfOrdering =>
      'Gli ospiti ordinano e pagano da soli tramite codice QR o al monitor di ordinazione';

  @override
  String get featureSelfOrderingUnavailable =>
      'Non disponibile: l\'ordinazione autonoma esiste solo sulle installazioni ospitate';

  @override
  String get paymentProviderTitle => 'Pagamento online';

  @override
  String get paymentProviderHelp =>
      'Gli ospiti pagano gli ordini autonomi tramite il vostro conto commerciante Payrexx. I rimborsi si fanno nella dashboard Payrexx.';

  @override
  String get paymentProviderName => 'Fornitore';

  @override
  String get paymentProviderInstance => 'Nome dell\'istanza';

  @override
  String get paymentProviderSecret => 'Secret API';

  @override
  String get paymentProviderSecretSaved =>
      'Secret salvato. Lasciare vuoto per mantenerlo.';

  @override
  String get paymentProviderTest => 'Verifica credenziali';

  @override
  String get paymentProviderTestOk =>
      'Il fornitore di pagamento ha accettato le credenziali';

  @override
  String get paymentProviderSaved => 'Fornitore di pagamento salvato';

  @override
  String get adminTablesQrDownload => 'Codici QR';

  @override
  String get adminTablesQrRegenerate => 'Nuovo codice QR';

  @override
  String adminTablesQrRegenerateTitle(String number) {
    return 'Nuovo codice QR per il tavolo $number?';
  }

  @override
  String get adminTablesQrRegenerateText =>
      'Il codice QR stampato di questo tavolo smette subito di funzionare. Stampa e posiziona la nuova carta.';

  @override
  String adminTablesQrRegenerated(String number) {
    return 'Il tavolo $number ha un nuovo codice QR';
  }

  @override
  String get counterOrderingTitle => 'Ordinazione al banco';

  @override
  String get counterOrderingHelp =>
      'Gli ospiti scansionano la carta QR o ordinano su un monitor nel locale e ritirano al banco.';

  @override
  String get counterOrderingQrDownload => 'Scarica codice QR';

  @override
  String get counterOrderingMonitor => 'Apri monitor ordini';

  @override
  String get guestTitle => 'Ordina';

  @override
  String guestTable(String number) {
    return 'Tavolo $number';
  }

  @override
  String get guestCounterPickup => 'Ritiro al banco';

  @override
  String get guestStateNotAvailable =>
      'L\'ordinazione autonoma non è disponibile al momento, si prega di ordinare presso il personale';

  @override
  String get guestStateInvalidCode =>
      'Questo codice QR non è più valido, si prega di ordinare presso il personale';

  @override
  String get guestStateScanTableCode =>
      'Si prega di scansionare il codice QR sul vostro tavolo';

  @override
  String get guestStateOrderWithStaff =>
      'Si prega di ordinare presso il personale';

  @override
  String get guestAdd => 'Aggiungi';

  @override
  String get guestSoldOut => 'Esaurito';

  @override
  String get guestCart => 'Il tuo ordine';

  @override
  String get guestCartEmpty => 'Il tuo ordine è vuoto';

  @override
  String get guestTotal => 'Totale';

  @override
  String get guestName => 'Il tuo nome';

  @override
  String get guestNameRequired => 'Inserisci il tuo nome';

  @override
  String get guestNote => 'Nota';

  @override
  String get guestNoteHint => 'es. senza olive';

  @override
  String get guestAddNote => 'Aggiungi nota';

  @override
  String get guestEditNote => 'Modifica nota';

  @override
  String guestPay(String amount) {
    return 'Paga $amount';
  }

  @override
  String guestToCart(int count, String amount) {
    return 'Al tuo ordine ($count) · $amount';
  }

  @override
  String get guestPaymentCancelled =>
      'Il pagamento è stato annullato. Il tuo ordine è ancora qui, puoi pagare di nuovo.';

  @override
  String get guestPaymentFailed =>
      'Il pagamento non è riuscito. Il tuo ordine è ancora qui, puoi pagare di nuovo.';

  @override
  String get guestExpired =>
      'Il tempo per pagare è scaduto. Si prega di pagare di nuovo.';

  @override
  String get guestWaitingForPayment => 'In attesa del pagamento…';

  @override
  String get guestScanToPay => 'Scansiona il codice con il telefono per pagare';

  @override
  String get guestConfirmationTitle => 'Grazie, il tuo ordine è pagato';

  @override
  String guestOrderNumber(int number) {
    return 'Ordine $number';
  }

  @override
  String guestServedAtTable(String number) {
    return 'Il tuo ordine viene servito al tavolo $number';
  }

  @override
  String get guestPickupHint => 'Si prega di ritirare l\'ordine al banco';

  @override
  String guestPaidAmount(String amount) {
    return 'Pagato: $amount';
  }

  @override
  String get guestNewOrder => 'Nuovo ordine';

  @override
  String get guestLanguage => 'Lingua';

  @override
  String get guestConnectionError => 'Nessuna connessione. Riprova.';

  @override
  String get historyGuestName => 'Nome ospite';

  @override
  String historyGuestOrder(String name) {
    return 'Ospite: $name';
  }

  @override
  String get historyGuestMark => 'Ordine autonomo, pagato online';

  @override
  String get historyUnprintedGuestTitle => 'Ordini ospiti pagati non stampati';

  @override
  String get homeSectionFloorPlan => 'Pianta della sala';

  @override
  String get floorPlanEmpty =>
      'Non è ancora stata creata una pianta della sala.';

  @override
  String get floorPlanRefresh => 'Aggiorna';

  @override
  String get adminTablesViewList => 'Elenco';

  @override
  String get adminTablesViewPlan => 'Pianta';

  @override
  String get floorPlanPhoneHint =>
      'La pianta può essere modificata solo su un tablet o un computer.';

  @override
  String get floorPlanSize => 'Dimensioni della pianta';

  @override
  String get floorPlanWidth => 'Larghezza (caselle)';

  @override
  String get floorPlanHeight => 'Altezza (caselle)';

  @override
  String get floorPlanNotPlaced => 'Tavoli non posizionati';

  @override
  String get floorPlanAllPlaced => 'Tutti i tavoli sono posizionati';

  @override
  String get floorPlanZones => 'Zone dei gruppi';

  @override
  String get floorPlanAllZones => 'Ogni gruppo ha una zona';

  @override
  String get floorPlanDecoration => 'Arredo';

  @override
  String get floorPlanKindWall => 'Parete';

  @override
  String get floorPlanKindBar => 'Bancone';

  @override
  String get floorPlanKindEntrance => 'Ingresso';

  @override
  String get floorPlanKindLabel => 'Testo';

  @override
  String get floorPlanDragHint =>
      'Trascina gli elementi sulla pianta. Tocca un elemento della pianta per modificarlo.';

  @override
  String get floorPlanColumn => 'Colonna';

  @override
  String get floorPlanRow => 'Riga';

  @override
  String get floorPlanItemWidth => 'Larghezza';

  @override
  String get floorPlanItemHeight => 'Altezza';

  @override
  String floorPlanIncrease(String label) {
    return 'Aumenta $label';
  }

  @override
  String floorPlanDecrease(String label) {
    return 'Diminuisci $label';
  }

  @override
  String get floorPlanShapeRound => 'Rotondo';

  @override
  String get floorPlanShapeRect => 'Rettangolare';

  @override
  String get floorPlanText => 'Testo';

  @override
  String get floorPlanRemove => 'Rimuovi dalla pianta';

  @override
  String floorPlanZoneOf(String name) {
    return 'Zona $name';
  }

  @override
  String get floorPlanDiscard => 'Annulla le modifiche';

  @override
  String get floorPlanSaved => 'Pianta della sala salvata';

  @override
  String get floorPlanDiscardTitle => 'Annullare le modifiche?';

  @override
  String get floorPlanDiscardText =>
      'Le modifiche alla pianta della sala non sono state salvate.';

  @override
  String get floorPlanStay => 'Resta';

  @override
  String get floorPlanDiscardConfirm => 'Annulla le modifiche';

  @override
  String get floorPlanZoom => 'Zoom';

  @override
  String get floorPlanSelectHint =>
      'Seleziona un elemento della pianta per modificarlo.';

  @override
  String get floorPlanExport => 'Esporta PDF';

  @override
  String get floorPlanExportTitle => 'Esporta pianta dei tavoli';

  @override
  String get floorPlanExportPaper => 'Formato carta';

  @override
  String get floorPlanExportConfirm => 'Esporta';

  @override
  String get floorPlanExportSaveFirst => 'Salva prima la pianta';
}
