// ignore: unused_import
import 'package:intl/intl.dart' as intl;

import 'app_localizations.dart';

// ignore_for_file: type=lint

/// The translations for French (`fr`).
class AppLocalizationsFr extends AppLocalizations {
  AppLocalizationsFr([String locale = 'fr']) : super(locale);

  @override
  String get languageName => 'Français';

  @override
  String get commonCancel => 'Annuler';

  @override
  String get commonSave => 'Enregistrer';

  @override
  String get commonDelete => 'Supprimer';

  @override
  String get commonClose => 'Fermer';

  @override
  String get commonOk => 'OK';

  @override
  String get commonRetry => 'Réessayer';

  @override
  String get commonEdit => 'Modifier';

  @override
  String get commonAdd => 'Ajouter';

  @override
  String get commonBack => 'Retour';

  @override
  String get commonYes => 'Oui';

  @override
  String get commonNo => 'Non';

  @override
  String get commonConfirm => 'Confirmer';

  @override
  String get authBusinessCodeRequired =>
      'Saisissez le code de l\'établissement';

  @override
  String get authConnectBusinessTitle => 'Se connecter à cet établissement ?';

  @override
  String get authConnect => 'Se connecter';

  @override
  String get authBusinessCodeIntro =>
      'Saisissez le code de votre établissement. Votre administrateur le connaît.';

  @override
  String get authBusinessCodeLabel => 'Code de l\'établissement';

  @override
  String get authContinue => 'Continuer';

  @override
  String get authBusinessNotFound => 'Code d\'établissement introuvable';

  @override
  String get authBusinessNotAvailable =>
      'Cet établissement n\'est pas disponible actuellement';

  @override
  String get authBusinessNoConnection =>
      'Pas de connexion. Vérifiez la connexion Internet et réessayez.';

  @override
  String get authLoginRequired => 'Saisissez le nom d\'utilisateur et le PIN';

  @override
  String get authUsername => 'Nom d\'utilisateur';

  @override
  String get authPin => 'PIN';

  @override
  String get authLogIn => 'Se connecter';

  @override
  String get authChangeBusiness => 'Changer d\'établissement';

  @override
  String get authSessionEnded =>
      'Votre session a expiré. Veuillez vous reconnecter.';

  @override
  String get homeSectionOrder => 'Commande';

  @override
  String get homeSectionHistory => 'Historique';

  @override
  String get homeSectionCustomer => 'Clients';

  @override
  String get homeSectionInvoices => 'Factures';

  @override
  String get homeSectionReport => 'Rapport';

  @override
  String homeSectionItemsSetup(String items) {
    return 'Configurer $items';
  }

  @override
  String get homeSectionTables => 'Tables';

  @override
  String get homeSectionPrinters => 'Imprimantes';

  @override
  String get homeSectionStaff => 'Personnel';

  @override
  String get homeSectionSettings => 'Paramètres';

  @override
  String get homeSectionStation => 'Poste';

  @override
  String get homeMore => 'Plus';

  @override
  String get homeLogOut => 'Se déconnecter';

  @override
  String homeBusinessLogoLabel(String name) {
    return 'Logo de $name';
  }

  @override
  String get homeBusinessLogo => 'Logo de l\'entreprise';

  @override
  String stationAlertStatus(String printer, String status) {
    return '$printer : $status';
  }

  @override
  String stationAlertStatusWaiting(String printer, String status, int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '$count tickets en attente',
      one: '1 ticket en attente',
    );
    return '$printer : $status, $_temp0';
  }

  @override
  String stationAlertWaitingLong(String printer, int count, String seconds) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '$count tickets en attente',
      one: '1 ticket en attente',
    );
    return '$printer : $_temp0 depuis $seconds s';
  }

  @override
  String stationAlertUnclear(String printer, int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '$count tickets incertains',
      one: '1 ticket incertain',
    );
    return '$printer : $_temp0, vérifiez la pile';
  }

  @override
  String get stationNoPrinter =>
      'Aucune imprimante n\'est attribuée à ce poste.';

  @override
  String get stationNoTickets => 'Aucun ticket aujourd\'hui.';

  @override
  String get stationArmSound => 'Touchez pour activer les alertes sonores';

  @override
  String stationLastPrinted(String label) {
    return 'dernier $label';
  }

  @override
  String get stationKindStorno => 'ANNULATION';

  @override
  String get stationKindReprint => 'réimpression';

  @override
  String stationStatusWaitingReason(String reason) {
    return 'En attente : $reason';
  }

  @override
  String get stationStatusWaiting => 'En attente';

  @override
  String get stationStatusPrinting => 'Impression…';

  @override
  String get stationStatusPrinted => 'Imprimé';

  @override
  String stationStatusUnclearOpen(String error) {
    return 'INCERTAIN : $error';
  }

  @override
  String get stationStatusUnclearResolved => 'Incertain, résolu';

  @override
  String stationStatusFailed(String error) {
    return 'Échec : $error';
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
      other: '$count lignes',
      one: '1 ligne',
    );
    return '$waiter · $_temp0 · $status';
  }

  @override
  String get stationWasPrinted => 'A été imprimé';

  @override
  String get stationReprint => 'Réimprimer';

  @override
  String get stationOrderTitle => 'Commande';

  @override
  String stationOrderTitleTable(String table, String id) {
    return 'Table $table · #$id';
  }

  @override
  String stationVoidTitle(String table) {
    return 'Annuler la commande de la table $table ?';
  }

  @override
  String get stationVoidOrder => 'Annuler la commande';

  @override
  String stationDone(String action) {
    return '$action : effectué';
  }

  @override
  String get stationVoided => 'Annulée';

  @override
  String stationVoidedBy(String who) {
    return 'Annulée par $who';
  }

  @override
  String stationVoidedAt(String station) {
    return 'Annulée sur $station';
  }

  @override
  String stationVoidedByAt(String who, String station) {
    return 'Annulée par $who sur $station';
  }

  @override
  String get stationCancelled => 'Annulée';

  @override
  String stationCancelledBy(String who) {
    return 'Annulée par $who';
  }

  @override
  String stationCancelledAt(String station) {
    return 'Annulée sur $station';
  }

  @override
  String stationCancelledByAt(String who, String station) {
    return 'Annulée par $who sur $station';
  }

  @override
  String stationCancelTitle(String qty, String name) {
    return 'Annuler $qty × $name ?';
  }

  @override
  String get stationCancelLine => 'Annuler la ligne';

  @override
  String get stationCancelButton => 'Annuler';

  @override
  String get stationConfirmRequired =>
      'Motif, nom d\'utilisateur et PIN sont requis';

  @override
  String get stationReason => 'Motif';

  @override
  String get stationYourUsername => 'Votre nom d\'utilisateur';

  @override
  String get stationYourPin => 'Votre PIN';

  @override
  String get bridgeTitle => 'Passerelle d\'impression';

  @override
  String get bridgeEmpty =>
      'Aucune imprimante USB n\'est appairée à cet appareil. Un administrateur l\'appaire sur la page Imprimantes.';

  @override
  String get bridgeRunsTitle =>
      'L\'impression USB fonctionne tant que l\'app est ouverte';

  @override
  String get bridgeRunsHint =>
      'Inutile de garder cet écran ouvert. Gardez l\'app au premier plan ; les navigateurs peuvent retarder l\'impression depuis des onglets masqués.';

  @override
  String get bridgeHiddenTitle => 'Cet écran était en arrière-plan';

  @override
  String get bridgeHiddenHint =>
      'Les navigateurs peuvent ralentir les onglets masqués : les tickets peuvent s\'imprimer en retard. Si possible, gardez l\'app ouverte et l\'onglet visible.';

  @override
  String get bridgeDismiss => 'Masquer';

  @override
  String get bridgeRemoved =>
      'Cette imprimante a été supprimée ou appairée à un autre appareil. Cet appareil n\'imprime plus dessus.';

  @override
  String get bridgeForget => 'Retirer de cet appareil';

  @override
  String bridgeStatus(String status) {
    return 'État : $status';
  }

  @override
  String bridgeWaiting(String count) {
    return 'En attente : $count';
  }

  @override
  String bridgeServerUnreachable(String error) {
    return 'Serveur injoignable ($error) ; nouvel essai en cours.';
  }

  @override
  String bridgeServerErrorStatus(String status) {
    return 'Erreur serveur $status';
  }

  @override
  String bridgeTicketPrinted(String time) {
    return 'Ticket imprimé à $time';
  }

  @override
  String bridgeTicketWaits(String reason, String time) {
    return 'Ticket en attente : $reason ($time)';
  }

  @override
  String bridgeTicketUnclear(String reason, String time) {
    return 'Ticket incertain : $reason ($time)';
  }

  @override
  String bridgeTestPrinted(String time) {
    return 'Impression test imprimée à $time';
  }

  @override
  String bridgeTestWaits(String reason, String time) {
    return 'Impression test en attente : $reason ($time)';
  }

  @override
  String bridgeTestUnclear(String reason, String time) {
    return 'Impression test incertaine : $reason ($time)';
  }

  @override
  String get bridgeStateReady => 'prête';

  @override
  String get bridgeStateOffline => 'hors ligne';

  @override
  String get bridgeStatePaperEnd => 'plus de papier';

  @override
  String get bridgeStateCoverOpen => 'capot ouvert';

  @override
  String get bridgeStatePaperNearEnd => 'papier bientôt épuisé';

  @override
  String get bridgeStateUnknown => 'inconnu';

  @override
  String get bridgeDetailNotConnected => 'imprimante USB non connectée';

  @override
  String get bridgeReasonOffline => 'imprimante hors ligne';

  @override
  String get bridgeReasonConnectionLost =>
      'connexion USB perdue pendant l\'impression';

  @override
  String get bridgeReasonPaperEndPrinting =>
      'plus de papier pendant l\'impression';

  @override
  String get apiNoConnection => 'Pas de connexion au serveur';

  @override
  String apiErrorStatus(String status) {
    return 'Erreur $status';
  }

  @override
  String orderTableLabel(String table) {
    return 'Table $table';
  }

  @override
  String orderNumberTitle(String id) {
    return 'Commande $id';
  }

  @override
  String get orderInvoiceStatusOpen => 'ouverte';

  @override
  String get orderInvoiceStatusPaid => 'payée';

  @override
  String get orderInvoiceStatusCancelled => 'annulée';

  @override
  String orderByWho(String who) {
    return 'par $who';
  }

  @override
  String orderAtStation(String station) {
    return 'à $station';
  }

  @override
  String get orderVoided => 'Annulée';

  @override
  String get orderCancelled => 'Annulée';

  @override
  String orderFieldRequired(String label) {
    return '$label est obligatoire';
  }

  @override
  String get orderNoConnection =>
      'Pas de connexion au serveur. Les commandes ne peuvent pas être envoyées avant son retour.';

  @override
  String get orderSendMaybeFailed =>
      'Connexion perdue : la commande est peut-être arrivée, peut-être pas. Renvoyer est sans risque et ne crée pas de deuxième commande.';

  @override
  String get orderTableInvalid => '1 à 10 lettres ou chiffres';

  @override
  String orderNoteTitle(String item) {
    return 'Note pour $item';
  }

  @override
  String get orderNote => 'Note';

  @override
  String get orderChooseATable => 'Choisissez une table';

  @override
  String get orderChooseACustomer => 'Choisissez un client';

  @override
  String orderForTable(String table) {
    return 'Commande pour la table $table';
  }

  @override
  String orderForCustomer(String name) {
    return 'Commande pour $name';
  }

  @override
  String get orderPlain => 'Commande';

  @override
  String orderSentMessage(String what, String send) {
    String _temp0 = intl.Intl.selectLogic(send, {
      'send': 'envoyée',
      'envoyer': 'envoyée',
      'confirm': 'confirmée',
      'confirmer': 'confirmée',
      'sell': 'vendue',
      'vendre': 'vendue',
      'other': 'traitée',
    });
    return '$what $_temp0';
  }

  @override
  String orderSentInvoiceFailed(String what, String send, String error) {
    String _temp0 = intl.Intl.selectLogic(send, {
      'send': 'envoyée',
      'envoyer': 'envoyée',
      'confirm': 'confirmée',
      'confirmer': 'confirmée',
      'sell': 'vendue',
      'vendre': 'vendue',
      'other': 'traitée',
    });
    return '$what $_temp0, mais la facture n’a pas été émise : $error. Émettez-la depuis l’historique.';
  }

  @override
  String orderInvoiceIssued(String number) {
    return 'Facture $number émise';
  }

  @override
  String orderInvoiceIssuedNoReceiptPrinter(String number) {
    return 'Facture $number émise, mais aucun ticket imprimé : aucune imprimante n’a les tickets activés';
  }

  @override
  String orderInvoiceIssuedNoReceipt(String number, String error) {
    return 'Facture $number émise, mais aucun ticket imprimé : $error';
  }

  @override
  String orderItemCount(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '$count articles',
      one: '1 article',
    );
    return '$_temp0';
  }

  @override
  String get orderHideLines => 'Masquer les lignes';

  @override
  String get orderShowLines => 'Afficher les lignes';

  @override
  String get orderTapToAdd => 'Touchez des articles pour les ajouter.';

  @override
  String get orderTotal => 'Total';

  @override
  String orderSending(String send) {
    return '$send…';
  }

  @override
  String orderNothingToSend(String send) {
    return 'Rien à $send';
  }

  @override
  String orderSendAndInvoiceCount(String send, int count) {
    return '$send et facturer ($count)';
  }

  @override
  String orderSendCount(String send, int count) {
    return '$send ($count)';
  }

  @override
  String orderSendOnly(String send) {
    return '$send seul, facturer plus tard';
  }

  @override
  String orderSendAndInvoice(String send) {
    return '$send et facturer';
  }

  @override
  String get orderChooseTable => 'Choisir la table';

  @override
  String get orderChange => 'Changer';

  @override
  String get orderTableUnknown => 'Table ?';

  @override
  String orderCustomerTooltip(String name) {
    return 'Client : $name';
  }

  @override
  String get orderTable => 'Table';

  @override
  String orderSwitchTitle(String from, int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '$count articles',
      one: '1 article',
    );
    return 'La table $from a $_temp0';
  }

  @override
  String orderSwitchQuestion(String from, String to) {
    return 'Les emmener à la table $to ou les laisser à la table $from ?';
  }

  @override
  String orderSwitchLeave(String from) {
    return 'Laisser à la table $from';
  }

  @override
  String orderSwitchTake(String to) {
    return 'Emmener à la table $to';
  }

  @override
  String get orderOneLess => 'Un de moins';

  @override
  String get orderOneMore => 'Un de plus';

  @override
  String get orderRemove => 'Retirer';

  @override
  String get orderCustomer => 'Client';

  @override
  String get orderCustomerOptional => 'Client (facultatif)';

  @override
  String get orderNoCustomer => 'Aucun client';

  @override
  String orderCustomerWithNumber(String name, String number) {
    return '$name (n° $number)';
  }

  @override
  String get orderReason => 'Motif';

  @override
  String orderCancelLineTitle(String qty, String name) {
    return 'Annuler $qty × $name ?';
  }

  @override
  String get orderCancelLine => 'Annuler la ligne';

  @override
  String orderVoidTableTitle(String table) {
    return 'Annuler la commande de la table $table ?';
  }

  @override
  String orderVoidCustomerTitle(String name) {
    return 'Annuler la commande de $name ?';
  }

  @override
  String get orderVoidThisTitle => 'Annuler cette commande ?';

  @override
  String get orderVoidOrder => 'Annuler la commande';

  @override
  String orderSentInfo(String date, String time, String waiter) {
    return 'Envoyée le $date à $time par $waiter';
  }

  @override
  String orderTicketUnclear(String ticket, String error) {
    return '$ticket incertain : $error';
  }

  @override
  String orderTicketFailed(String ticket, String error) {
    return '$ticket en échec : $error';
  }

  @override
  String get orderCheckTickets =>
      'Vérifiez les tickets à l’imprimante. Réimprimez seulement s’il manque.';

  @override
  String get orderFixPrinter =>
      'Réparez l’imprimante, puis réimprimez le ticket.';

  @override
  String get orderReprint => 'Réimprimer';

  @override
  String get orderNotInvoiced => 'Non facturée';

  @override
  String orderInvoiceLabel(String invoice) {
    return 'Facture $invoice';
  }

  @override
  String get orderIssueInvoice => 'Émettre la facture';

  @override
  String get orderOpenInvoice => 'Ouvrir la facture';

  @override
  String get orderTickets => 'Tickets';

  @override
  String get orderTicketName => 'Ticket';

  @override
  String orderPrinterTicket(String printer) {
    return 'Ticket $printer';
  }

  @override
  String get orderStorno => 'ANNULATION';

  @override
  String orderPrinterStorno(String printer) {
    return '$printer ANNULATION';
  }

  @override
  String get orderReprintName => 'Réimpression';

  @override
  String orderPrinterReprint(String printer) {
    return 'Réimpression $printer';
  }

  @override
  String get orderTicketReprinted => 'réimprimé';

  @override
  String get orderTicketFoundPrinted => 'trouvé imprimé';

  @override
  String orderTicketWaiting(String reason) {
    return 'En attente : $reason';
  }

  @override
  String get orderTicketPrinting => 'Impression…';

  @override
  String get orderTicketPrinted => 'Imprimé';

  @override
  String orderTicketUnclearStatus(String error) {
    return 'Incertain : $error';
  }

  @override
  String orderTicketFailedStatus(String error) {
    return 'Échec : $error';
  }

  @override
  String get historySelectTime => 'Choisir l’heure';

  @override
  String get historyUseSelectedTime => 'Utiliser cette heure';

  @override
  String historyDownloaded(String file) {
    return '$file téléchargé';
  }

  @override
  String get historyPreviousDay => 'Jour précédent';

  @override
  String get historyNextDay => 'Jour suivant';

  @override
  String get historyToday => 'Aujourd’hui';

  @override
  String get historyExportCsv => 'Exporter en CSV';

  @override
  String get historySelectTable => 'Choisir la table';

  @override
  String get historyTime => 'Heure';

  @override
  String historyAmount(String currency) {
    return 'Montant ($currency)';
  }

  @override
  String get historyClearFilters => 'Effacer les filtres';

  @override
  String get historyEmpty => 'Aucune commande envoyée ce jour-là.';

  @override
  String get historyNoMatch => 'Aucune commande ne correspond aux filtres.';

  @override
  String get historyNoTables => 'Aucune table active.';

  @override
  String historyTicketFailed(String error) {
    return 'Ticket en échec : $error';
  }

  @override
  String historyTicketUnclear(String error) {
    return 'Ticket incertain : $error';
  }

  @override
  String historyTicketWaiting(String error) {
    return 'Ticket en attente : $error';
  }

  @override
  String get historyNotInvoiced => 'non facturée';

  @override
  String get historyTicketFailedShort => 'Ticket en échec';

  @override
  String get historyTicketUnclearShort => 'Ticket incertain';

  @override
  String get historyPrinting => 'Impression';

  @override
  String get tablePickerAll => 'Toutes';

  @override
  String get tablePickerFavorite => 'Groupe favori';

  @override
  String get tablePickerMakeFavorite => 'Définir ce groupe comme favori';

  @override
  String get menuEmpty => 'Le menu est vide.';

  @override
  String get menuAll => 'Tout';

  @override
  String get menuProductsPerRow => 'Produits par ligne';

  @override
  String get menuAuto => 'Auto';

  @override
  String menuDuration(String minutes) {
    return '$minutes min';
  }

  @override
  String get customerTitle => 'Client';

  @override
  String get customerSearchHint => 'Nom, numéro, téléphone ou e-mail';

  @override
  String get customerNoneFound => 'Aucun client trouvé.';

  @override
  String customerNumberShort(String number) {
    return 'N° $number';
  }

  @override
  String get customerNew => 'Nouveau client';

  @override
  String get customerFirstName => 'Prénom';

  @override
  String get customerLastName => 'Nom';

  @override
  String get customerPhone => 'Téléphone';

  @override
  String get customerEmail => 'E-mail';

  @override
  String get customerStreet => 'Rue';

  @override
  String get customerPostalCode => 'NPA';

  @override
  String get customerCity => 'Localité';

  @override
  String get customerNote => 'Remarque';

  @override
  String get customerNameRequired => 'Le prénom ou le nom est obligatoire';

  @override
  String customerEditTitle(String name) {
    return 'Modifier $name';
  }

  @override
  String get customerDuplicateTitle => 'Ce client existe peut-être déjà';

  @override
  String get customerDuplicateHint =>
      'Touchez un client pour l\'utiliser ou créez-en quand même un nouveau.';

  @override
  String get customerCreateAnyway => 'Créer quand même';

  @override
  String get customerShowInactive => 'Afficher les clients inactifs';

  @override
  String get customerInactive => 'inactif';

  @override
  String customerDeleteTitle(String name) {
    return 'Supprimer $name ?';
  }

  @override
  String get customerDeleteText =>
      'Un client sans commandes est supprimé. Un client avec commandes est anonymisé : le nom et les coordonnées sont supprimés, les factures émises gardent leur copie pendant la durée de conservation.';

  @override
  String get customerAnonymized => 'Client anonymisé';

  @override
  String customerSaved(String name) {
    return '$name enregistré';
  }

  @override
  String get customerDeactivate => 'Désactiver';

  @override
  String get customerReactivate => 'Réactiver';

  @override
  String get customerExport => 'Exporter les données';

  @override
  String customerNumberLine(String number) {
    return 'Client n° $number';
  }

  @override
  String get customerInvoices => 'Factures';

  @override
  String customerRevenue(String currency, String amount) {
    return 'Chiffre d\'affaires $currency $amount';
  }

  @override
  String get customerNoInvoices => 'Aucune facture pour l\'instant.';

  @override
  String get invoiceStatusOpen => 'ouverte';

  @override
  String get invoiceStatusPaid => 'payée';

  @override
  String get invoiceStatusCancelled => 'annulée';

  @override
  String get invoicesFilterAll => 'toutes';

  @override
  String get invoicesPrevMonth => 'Mois précédent';

  @override
  String get invoicesNextMonth => 'Mois suivant';

  @override
  String get invoicesSearchHint => 'Numéro ou client';

  @override
  String get invoicesEmpty => 'Aucune facture.';

  @override
  String get invoiceMonthJanuary => 'janvier';

  @override
  String get invoiceMonthFebruary => 'février';

  @override
  String get invoiceMonthMarch => 'mars';

  @override
  String get invoiceMonthApril => 'avril';

  @override
  String get invoiceMonthMay => 'mai';

  @override
  String get invoiceMonthJune => 'juin';

  @override
  String get invoiceMonthJuly => 'juillet';

  @override
  String get invoiceMonthAugust => 'août';

  @override
  String get invoiceMonthSeptember => 'septembre';

  @override
  String get invoiceMonthOctober => 'octobre';

  @override
  String get invoiceMonthNovember => 'novembre';

  @override
  String get invoiceMonthDecember => 'décembre';

  @override
  String get invoiceReason => 'Motif';

  @override
  String get invoiceMarkedPaid => 'Marquée comme payée';

  @override
  String invoiceCancelTitle(String number) {
    return 'Annuler la facture $number ?';
  }

  @override
  String get invoiceCancelAction => 'Annuler la facture';

  @override
  String get invoiceCancelled => 'Facture annulée';

  @override
  String invoiceUndoTitle(String number) {
    return 'Remettre $number à ouverte ?';
  }

  @override
  String get invoiceUndoPayment => 'Annuler le paiement';

  @override
  String get invoicePaymentRemoved => 'Paiement supprimé';

  @override
  String get invoiceTitle => 'Facture';

  @override
  String invoiceTitleNumber(String number) {
    return 'Facture $number';
  }

  @override
  String invoiceCancelledBy(String name, String reason) {
    return 'Annulée par $name : $reason';
  }

  @override
  String invoiceCancelledReason(String reason) {
    return 'Annulée : $reason';
  }

  @override
  String invoiceTotal(String currency) {
    return 'Total $currency';
  }

  @override
  String invoiceVatNumber(String uid) {
    return 'N° TVA $uid';
  }

  @override
  String invoiceVatRow(String rate, String vat, String net) {
    return 'TVA $rate % : $vat (net $net)';
  }

  @override
  String invoicePaidOn(String date, String method, String user) {
    return 'Payée le $date par $method (saisie par $user)';
  }

  @override
  String invoiceRemovedPayment(
    String method,
    String date,
    String reason,
    String user,
  ) {
    return 'Paiement supprimé : $method, $date – $reason ($user)';
  }

  @override
  String get invoiceNoReceipt =>
      'Aucun ticket imprimé : aucune imprimante n\'a les tickets activés';

  @override
  String get invoiceCopySent => 'Copie envoyée à l\'imprimante de tickets';

  @override
  String invoiceSaved(String name) {
    return '$name enregistré';
  }

  @override
  String get invoicePrintCopy => 'Imprimer une copie';

  @override
  String get invoiceDownloadPdf => 'Télécharger le PDF';

  @override
  String get invoiceMarkPaid => 'Marquer comme payée';

  @override
  String get paymentCash => 'Espèces';

  @override
  String get paymentCard => 'Carte';

  @override
  String get paymentTwint => 'TWINT';

  @override
  String get paymentBankTransfer => 'Virement bancaire';

  @override
  String get invoiceWithoutCustomer => 'Sans client';

  @override
  String get invoiceReceiptPrinted => 'Ticket imprimé';

  @override
  String get invoiceReceiptWaiting => 'Ticket en attente';

  @override
  String invoiceReceiptWaitingReason(String reason) {
    return 'Ticket en attente : $reason';
  }

  @override
  String get invoiceReceiptPrinting => 'Impression du ticket';

  @override
  String get invoiceReceiptUnclear =>
      'Ticket incertain : vérifiez le ticket et imprimez une copie si nécessaire';

  @override
  String invoiceReceiptFailed(String error) {
    return 'Échec du ticket : $error';
  }

  @override
  String get invoiceReceiptUnknownError => 'erreur inconnue';

  @override
  String invoiceReceiptOnPrinter(String printer, String status) {
    return '$printer : $status';
  }

  @override
  String get adminMenuAddCategory => 'Ajouter une catégorie';

  @override
  String get adminMenuRenameCategory => 'Renommer la catégorie';

  @override
  String adminMenuDeleteItemTitle(String name) {
    return 'Supprimer $name?';
  }

  @override
  String adminMenuDeleteItemText(String item, String items) {
    return 'L\'élément est retiré définitivement de $items. C\'est possible uniquement s\'il n\'a jamais été commandé.';
  }

  @override
  String adminMenuAddItem(String item, String items) {
    return 'Ajouter à $items';
  }

  @override
  String adminMenuInactiveHint(String itemsLower, String items) {
    return 'Les éléments inactifs de $items ne sont pas proposés à la commande';
  }

  @override
  String get adminMenuCategories => 'Catégories';

  @override
  String get adminMenuRename => 'Renommer';

  @override
  String get adminMenuStart => 'Ajoutez une catégorie pour commencer.';

  @override
  String get adminMenuCategoryEmpty => 'Aucun élément dans cette catégorie.';

  @override
  String get adminMenuInactive => 'inactif';

  @override
  String adminMenuCannotDelete(String name) {
    return 'Impossible de supprimer $name';
  }

  @override
  String get adminMenuDeactivateInstead => 'Désactiver plutôt';

  @override
  String get adminMenuName => 'Nom';

  @override
  String get adminMenuReplaceImage => 'Remplacer l\'image';

  @override
  String get adminMenuChooseImage => 'Choisir une image';

  @override
  String get adminMenuRemoveImage => 'Retirer l\'image';

  @override
  String get adminMenuImageFormats => 'JPEG, PNG ou WebP, max. 5 Mo';

  @override
  String get adminMenuTileColour => 'Couleur de la tuile sans image';

  @override
  String adminMenuEditItem(String name) {
    return 'Modifier $name';
  }

  @override
  String get adminMenuPrice => 'Prix';

  @override
  String get adminMenuDuration => 'Durée (facultatif)';

  @override
  String get adminMenuMinutes => 'min';

  @override
  String get adminMenuVatRate => 'Taux de TVA';

  @override
  String get adminMenuCategory => 'Catégorie';

  @override
  String get adminMenuDescription => 'Description courte (facultatif)';

  @override
  String get adminMenuActive => 'Actif';

  @override
  String get adminMenuColourAutomatic => 'Automatique';

  @override
  String adminMenuColourNumber(int number) {
    return 'Couleur $number';
  }

  @override
  String staffPinWasReset(String name) {
    return 'Le PIN de $name a été réinitialisé';
  }

  @override
  String get staffAdd => 'Ajouter un collaborateur';

  @override
  String staffRoleInText(String roleLower, String role) {
    return '$role';
  }

  @override
  String get staffInactive => 'inactif';

  @override
  String get staffResetPin => 'Réinitialiser le PIN';

  @override
  String staffEdit(String name) {
    return 'Modifier $name';
  }

  @override
  String get staffUsername => 'Nom d\'utilisateur';

  @override
  String get staffDisplayName => 'Nom affiché';

  @override
  String get staffPin => 'PIN (4 à 8 chiffres)';

  @override
  String get staffStationPrinters => 'Imprimantes affichées par ce poste';

  @override
  String get staffActive => 'Actif';

  @override
  String get staffInactiveHint =>
      'Les collaborateurs inactifs ne peuvent pas se connecter';

  @override
  String staffResetPinFor(String name) {
    return 'Réinitialiser le PIN de $name';
  }

  @override
  String get staffNewPin => 'Nouveau PIN (4 à 8 chiffres)';

  @override
  String get roleAdmin => 'Admin';

  @override
  String get roleStation => 'Poste';

  @override
  String adminTablesDeleteGroupTitle(String name) {
    return 'Supprimer le groupe $name?';
  }

  @override
  String get adminTablesDeleteGroupText =>
      'Ses tables sont conservées sans groupe.';

  @override
  String adminTablesDeleteTitle(String number) {
    return 'Supprimer la table $number?';
  }

  @override
  String get adminTablesDeleteText =>
      'Les commandes déjà envoyées gardent leur numéro de table.';

  @override
  String adminTablesDeleteCount(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '$count tables',
      one: '1 table',
    );
    return 'Supprimer $_temp0?';
  }

  @override
  String get adminTablesNoGroup => 'Sans groupe';

  @override
  String adminTablesCount(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '$count tables',
      one: '1 table',
      zero: 'Aucune table',
    );
    return '$_temp0';
  }

  @override
  String get adminTablesMoveUp => 'Monter';

  @override
  String get adminTablesMoveDown => 'Descendre';

  @override
  String get adminTablesDeleteGroup => 'Supprimer le groupe';

  @override
  String get adminTablesCollapse => 'Réduire';

  @override
  String get adminTablesExpand => 'Développer';

  @override
  String get adminTablesCollapseAll => 'Tout réduire';

  @override
  String get adminTablesExpandAll => 'Tout développer';

  @override
  String adminTablesTable(String number) {
    return 'Table $number';
  }

  @override
  String get adminTablesInactive => 'inactive';

  @override
  String get adminTablesSelectHint =>
      'Touchez des tables ou un groupe pour les sélectionner';

  @override
  String get adminTablesSelect => 'Sélectionner';

  @override
  String get adminTablesAddGroup => 'Ajouter un groupe';

  @override
  String adminTablesSelected(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '$count sélectionnées',
      one: '1 sélectionnée',
    );
    return '$_temp0';
  }

  @override
  String adminTablesDeleteSelected(int count) {
    return 'Supprimer $count';
  }

  @override
  String get adminTablesAdd => 'Ajouter une table';

  @override
  String get adminTablesEmpty =>
      'Aucune table pour l\'instant. Le personnel saisit la table à la main jusqu\'à ce que vous en ajoutiez.';

  @override
  String adminTablesEdit(String number) {
    return 'Modifier la table $number';
  }

  @override
  String get adminTablesNumber => 'Numéro';

  @override
  String get adminTablesNumberHelper => 'Affiché sur les commandes et les bons';

  @override
  String get adminTablesNameOptional => 'Nom (facultatif)';

  @override
  String get adminTablesNameHint => 'p. ex. Fenêtre terrasse';

  @override
  String get adminTablesGroup => 'Groupe';

  @override
  String get adminTablesActive => 'Active';

  @override
  String get adminTablesInactiveHint =>
      'Les tables inactives sont masquées pour le personnel';

  @override
  String adminTablesRenameGroup(String name) {
    return 'Renommer le groupe $name';
  }

  @override
  String get adminTablesName => 'Nom';

  @override
  String get adminTablesGroupNameHint => 'p. ex. Rangée 1 ou Terrasse';

  @override
  String get printerNoUsbConnected =>
      'Aucune imprimante USB n\'est connectée à cet appareil';

  @override
  String get printerWhichUsb => 'Quelle imprimante USB?';

  @override
  String printerPairedWithDevice(String name) {
    return '$name est associée à cet appareil';
  }

  @override
  String get printerUsbPrinters => 'Imprimantes USB';

  @override
  String get printerUsbOnThisDevice => 'Imprimante USB sur cet appareil';

  @override
  String get printerUsbPrintersOnThisDevice =>
      'Imprimantes USB sur cet appareil';

  @override
  String get printerUsbNone => 'Aucune imprimante USB connectée ou autorisée';

  @override
  String printerPairedName(String name) {
    return 'Associée: $name';
  }

  @override
  String get printerUsbKeepRunning =>
      'Les imprimantes USB associées impriment automatiquement tant que cette app est ouverte. Gardez l\'app au premier plan; les onglets masqués peuvent retarder l\'impression.';

  @override
  String get printerOpenBridge => 'Ouvrir le pont d\'impression';

  @override
  String printerTestSent(String name) {
    return 'Impression de test envoyée à $name';
  }

  @override
  String printerTestFailed(String name, String error) {
    return 'Échec de l\'impression de test sur $name: $error';
  }

  @override
  String get printerAdd => 'Ajouter une imprimante';

  @override
  String get printerFindInNetwork => 'Rechercher des imprimantes sur le réseau';

  @override
  String get printerNeedsDevice =>
      'L\'impression nécessite un appareil sur place';

  @override
  String get printerCloudHint =>
      'Cette installation fonctionne dans le cloud et ne peut pas rechercher d\'imprimantes réseau. Les imprimantes USB associées à un appareil en marche restent disponibles et peuvent être testées ici.';

  @override
  String printerNotPrinted(String categories) {
    return 'Non imprimées: $categories';
  }

  @override
  String get printerNotPrintedHint =>
      'Aucune imprimante active n\'imprime ces catégories. Attribuez-les à une imprimante si leurs bons sont nécessaires.';

  @override
  String get printerInactive => 'inactive';

  @override
  String get printerPairedHere => 'Associée à cet appareil';

  @override
  String get printerPairedElsewhere => 'Associée à un autre appareil';

  @override
  String get printerStationNeverConnected => 'jamais connecté';

  @override
  String printerStationLastSeen(String time) {
    return 'dernier contact $time';
  }

  @override
  String printerStatusLine(String status) {
    return 'État: $status';
  }

  @override
  String get printerStateReady => 'prête';

  @override
  String get printerStateOffline => 'hors ligne';

  @override
  String get printerStatePaperEnd => 'plus de papier';

  @override
  String get printerStateCoverOpen => 'capot ouvert';

  @override
  String get printerStatePaperNearEnd => 'papier presque épuisé';

  @override
  String get printerStateUnknown => 'inconnu';

  @override
  String get printerTest => 'Test';

  @override
  String printerPrintsTickets(String categories) {
    return 'Bons: $categories';
  }

  @override
  String get printerNoCategories => 'aucune catégorie';

  @override
  String get printerReceipts => 'Reçus';

  @override
  String get printerPrintsNothing => 'N\'imprime rien';

  @override
  String printerEdit(String name) {
    return 'Modifier $name';
  }

  @override
  String get printerName => 'Nom';

  @override
  String get printerNameHint => 'p. ex. Cuisine';

  @override
  String get printerTickets => 'Bons';

  @override
  String get printerTicketsHint => 'Imprime les lignes des catégories choisies';

  @override
  String get printerReceiptsHint => 'Imprime les reçus des factures';

  @override
  String get printerActive => 'Active';

  @override
  String printerConnectionValue(String connection) {
    return 'Connexion: $connection';
  }

  @override
  String get printerConnectionFromNewerApp =>
      'Configurée avec une app plus récente; elle reste inchangée.';

  @override
  String get printerConnection => 'Connexion';

  @override
  String get printerConnectionEscpos => 'ESC/POS sur le réseau';

  @override
  String get printerConnectionUsb => 'USB sur un appareil';

  @override
  String get printerAddress => 'Adresse';

  @override
  String get printerAddressHint => 'p. ex. 192.168.1.50';

  @override
  String get printerDeviceId => 'ID d\'appareil ePOS';

  @override
  String get printerPort => 'Port';

  @override
  String get printerUsbOnADevice => 'Imprimante USB sur un appareil';

  @override
  String get printerUsbBridgeHint =>
      'Imprime tant que l\'écran Pont d\'impression est ouvert sur cet appareil.';

  @override
  String get printerPairAgain => 'Associer à nouveau';

  @override
  String get printerPaperWidth => 'Largeur du papier';

  @override
  String get printerPaper80 => '80 mm (48 caractères)';

  @override
  String get printerPaper58 => '58 mm (32 caractères)';

  @override
  String get printerAddressPublic =>
      'Cette adresse n\'est pas dans un réseau local. Vérifiez la saisie, p. ex. 192.1.168.x au lieu de 192.168.1.x.';

  @override
  String printerAddressInUse(String names, int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: 'utilisent',
      one: 'utilise',
    );
    return '$names $_temp0 déjà cette adresse.';
  }

  @override
  String get printerNoCategoriesYet =>
      'Aucune catégorie pour l\'instant. Créez-les d\'abord dans le menu.';

  @override
  String printerDeleteTitle(String name) {
    return 'Supprimer $name?';
  }

  @override
  String get printerDeleteText =>
      'Les bons déjà imprimés gardent son nom. Ses catégories ne sont plus imprimées, sauf si une autre imprimante les a.';

  @override
  String printerAddedAs(String name) {
    return 'Ajoutée comme $name';
  }

  @override
  String get printerEposReady => 'ePOS-Print prête';

  @override
  String get printerEscposReady => 'ESC/POS prête (port 9100)';

  @override
  String get printerEposOff =>
      'Imprimante Epson, ePOS-Print désactivé: activez-le dans sa configuration web, puis relancez la recherche';

  @override
  String get printerOpenSetup => 'Ouvrir la configuration';

  @override
  String get printerNotAnswering => 'Ne répond pas';

  @override
  String get printerNotEpson => 'Pas une imprimante Epson';

  @override
  String get printerReasonNoConnection => 'pas de connexion';

  @override
  String get printerReasonNoAnswerInTime => 'pas de réponse à temps';

  @override
  String get printerReasonNotEpson => 'pas une imprimante Epson';

  @override
  String get printerNetwork => 'Réseau';

  @override
  String get printerNetworkHint =>
      'Réseau de cet appareil, p. ex. 192.168.1, ou une adresse d\'imprimante';

  @override
  String get printerSearch => 'Rechercher';

  @override
  String printerSearchSlow(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '$count ont répondu lentement',
      one: '1 a répondu lentement',
    );
    return '$_temp0';
  }

  @override
  String printerSearchChecked(String address, String seconds) {
    return '$address vérifiée en $seconds s';
  }

  @override
  String printerSearchSearched(String network, String seconds) {
    return '$network.x parcouru en $seconds s';
  }

  @override
  String get printerFindPrinters => 'Rechercher des imprimantes';

  @override
  String get printerSearching => 'Recherche… rien n\'est imprimé';

  @override
  String printerSearchEmpty(String network) {
    return 'Aucune imprimante trouvée dans $network.x.';
  }

  @override
  String get printerFixedIpHint =>
      'Réservez une IP fixe pour chaque imprimante dans le routeur, afin que son adresse ne change pas.';

  @override
  String printerOpenTicketsDeleteTitle(String name) {
    return 'Supprimer $name';
  }

  @override
  String printerOpenTicketsDeactivateTitle(String name) {
    return 'Désactiver $name';
  }

  @override
  String printerOpenTicketsCount(String name, int count, int unclear) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '$count bons en attente',
      one: '1 bon en attente',
    );
    String _temp1 = intl.Intl.pluralLogic(
      unclear,
      locale: localeName,
      other: ' ($unclear incertains)',
      one: ' (1 incertain)',
      zero: '',
    );
    return '$name a $_temp0$_temp1.';
  }

  @override
  String get printerOpenTicketsBeforeDelete =>
      'Avant la suppression, choisissez ce qu\'il advient d\'eux.';

  @override
  String get printerOpenTicketsBeforeDeactivate =>
      'Une imprimante inactive n\'imprime rien: choisissez ce qu\'il advient d\'eux.';

  @override
  String get printerRedirectTo => 'Rediriger vers';

  @override
  String get printerRedirectHint =>
      'Rediriger: les bons en attente y sont imprimés avec son nom et les numéros suivants. Les bons incertains y sont déplacés sans impression; ses postes demandent s\'ils ont été imprimés.';

  @override
  String get printerOnlyDiscard =>
      'Aucune autre imprimante n\'est active: les bons peuvent seulement être supprimés.';

  @override
  String get printerDiscardHintDelete =>
      'Supprimer: les bons en attente sont marqués en échec avec «imprimante supprimée».';

  @override
  String printerDiscardHintDeactivate(String name) {
    return 'Supprimer: les bons en attente sont marqués en échec avec «aucune imprimante active». Les bons incertains restent sur $name.';
  }

  @override
  String get printerUnclearCannotDiscard =>
      'Les bons incertains ne peuvent pas être supprimés: choisissez une imprimante cible ou résolvez-les d\'abord au poste.';

  @override
  String get printerDiscard => 'Supprimer';

  @override
  String get printerRedirect => 'Rediriger';

  @override
  String get featureTables => 'Tables';

  @override
  String get featureStations => 'Postes';

  @override
  String get featureCustomers => 'Clients';

  @override
  String get featureInvoices => 'Factures';

  @override
  String get featureSalesReport => 'Rapport des ventes';

  @override
  String get featureInventory => 'Inventaire';

  @override
  String get featureHelpTables =>
      'Les commandes appartiennent à une table ; gestion des tables';

  @override
  String get featureHelpStations =>
      'Comptes de poste avec leur vue des tickets';

  @override
  String get featureHelpCustomers =>
      'Fiches clients ; les commandes peuvent avoir un client';

  @override
  String get featureHelpInvoices =>
      'Factures, reçus et PDF, avec ou sans client';

  @override
  String get featureHelpSalesReport =>
      'Rapport mensuel des ventes et export Excel';

  @override
  String get featureHelpInventory =>
      'Stock par article, articles épuisés, entrées de marchandises et comptages';

  @override
  String featureNeeds(String feature) {
    return 'Nécessite $feature';
  }

  @override
  String featureSwitchOffFirst(String feature) {
    return 'Désactivez d\'abord $feature';
  }

  @override
  String featureSwitchOffTitle(String feature) {
    return 'Désactiver $feature ?';
  }

  @override
  String get featureSwitchOffMessage =>
      'Ses fonctions sont masquées sur tous les appareils, mais toutes les données sont conservées. Vous pouvez la réactiver à tout moment.';

  @override
  String get featureSwitchOffAction => 'Désactiver';

  @override
  String get templateEvent => 'Événement';

  @override
  String get templateRestaurant => 'Restaurant';

  @override
  String get templateSalon => 'Salon';

  @override
  String get templateCounter => 'Vente au comptoir';

  @override
  String get templateCustom => 'Personnalisé';

  @override
  String templateApplyTitle(String template) {
    return 'Appliquer le modèle $template ?';
  }

  @override
  String get templateApplyMessage =>
      'Définit les fonctions et les termes de ce modèle. Les données comme les commandes, factures et clients restent inchangées. Tous les appareils affichent les nouvelles fonctions après leur prochaine actualisation.';

  @override
  String get templateApplyAction => 'Appliquer';

  @override
  String get languageTitle => 'Langue';

  @override
  String get languageHelp =>
      'La langue des applications, tickets et factures de cet établissement. S\'applique après l\'enregistrement.';

  @override
  String get languageReadOnlyHelp =>
      'Seul un administrateur peut changer la langue.';

  @override
  String settingsLoggedInAs(String name) {
    return 'Connecté en tant que $name';
  }

  @override
  String get settingsFieldBusinessName => 'Nom de l\'établissement';

  @override
  String get settingsFieldStreet => 'Rue';

  @override
  String get settingsFieldPostalCode => 'NPA';

  @override
  String get settingsFieldCity => 'Localité';

  @override
  String get settingsFieldPhone => 'Téléphone';

  @override
  String get settingsFieldEmail => 'E-mail';

  @override
  String get settingsFieldWebsite => 'Site web';

  @override
  String get settingsFieldIban => 'IBAN';

  @override
  String get settingsFieldAccountHolder => 'Titulaire du compte';

  @override
  String get settingsFieldVatUid => 'Numéro TVA (IDE)';

  @override
  String get settingsSaved => 'Paramètres enregistrés';

  @override
  String get settingsLogoTitle => 'Logo';

  @override
  String get settingsLogoHelp =>
      'PNG, JPEG ou WebP, 5 Mo au maximum. Affiché sur le PDF A4 des factures émises à partir de maintenant. Sur papier, il est imprimé en noir et blanc ; une version noir et blanc s\'imprime le mieux.';

  @override
  String get settingsLogoUpload => 'Charger un logo';

  @override
  String get settingsLogoReplace => 'Remplacer';

  @override
  String get settingsLogoRemove => 'Supprimer';

  @override
  String get settingsLogoOnTickets => 'Logo sur les tickets';

  @override
  String get settingsLogoOnTicketsHelp =>
      'Les tickets cuisine, bar et ANNULATION impriment le logo sous le numéro du ticket. Vérifiez-le avec une impression test.';

  @override
  String get settingsLogoOnReceipts => 'Logo sur les reçus';

  @override
  String get settingsLogoOnReceiptsHelp =>
      'Les reçus de facture impriment le logo au-dessus du nom de l\'établissement.';

  @override
  String get settingsTermsSaved => 'Termes enregistrés';

  @override
  String get settingsTemplateTitle => 'Modèle d\'établissement';

  @override
  String settingsTemplateCurrent(String template) {
    return 'Actuel : $template. Un modèle définit les fonctions et les termes ; vous pouvez les ajuster ensuite.';
  }

  @override
  String get settingsFeaturesTitle => 'Fonctions';

  @override
  String get settingsTermsTitle => 'Termes';

  @override
  String get settingsTermsHelp =>
      'Comment les applications nomment ces éléments. Les rôles enregistrés ne changent pas.';

  @override
  String get settingsTermWaiter => 'Rôle serveur';

  @override
  String get settingsTermItems => 'Articles du menu';

  @override
  String get settingsTermSend => 'Envoi d\'une commande';

  @override
  String get settingsTermsSave => 'Enregistrer les termes';

  @override
  String get settingsCurrencyTitle => 'Devise';

  @override
  String get settingsCurrencyHelp =>
      'Utilisée dans toute l\'application, les factures, les reçus et les rapports. Les montants ont deux décimales ; aucune conversion n\'est effectuée.';

  @override
  String get settingsCurrencyLocked =>
      'Verrouillée après l\'envoi de la première commande pour protéger les commandes et factures existantes.';

  @override
  String get settingsCurrencyChoose => 'Choisir la devise';

  @override
  String get settingsCurrencySearch => 'Rechercher une devise';

  @override
  String get settingsCurrencyNone => 'Aucune devise trouvée';

  @override
  String get settingsDetailsTitle => 'Coordonnées de l\'établissement';

  @override
  String get settingsDetailsHelp =>
      'Affichées sur chaque facture. Le nom, la rue, le NPA et la localité sont obligatoires.';

  @override
  String get settingsDetailsHelpNoInvoices =>
      'Nécessaires uniquement si les factures sont activées.';

  @override
  String get settingsVat => 'Afficher la TVA sur les factures';

  @override
  String get settingsVatHelp =>
      'S\'applique aux factures émises à partir de maintenant.';

  @override
  String get reportPrevMonth => 'Mois précédent';

  @override
  String get reportNextMonth => 'Mois suivant';

  @override
  String get reportDateRange => 'Période';

  @override
  String get reportExcel => 'Excel';

  @override
  String reportSaved(String name) {
    return '$name enregistré';
  }

  @override
  String get reportTabDays => 'Jours';

  @override
  String get reportTabServices => 'Prestations';

  @override
  String get reportTabCustomers => 'Clients';

  @override
  String reportInvoiceCount(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '$count factures',
      one: '1 facture',
    );
    return '$_temp0';
  }

  @override
  String reportCustomerNumber(String number, String invoices) {
    return 'N° $number · $invoices';
  }

  @override
  String reportRevenue(String currency) {
    return 'Chiffre d\'affaires $currency';
  }

  @override
  String get reportInvoices => 'Factures';

  @override
  String reportPaid(String currency) {
    return 'Payé $currency';
  }

  @override
  String reportOpen(String currency) {
    return 'Ouvert $currency';
  }

  @override
  String reportPaidBy(String methods) {
    return 'Payé par : $methods';
  }

  @override
  String reportVat(
    String rate,
    String currency,
    String vat,
    String net,
    String gross,
  ) {
    return 'TVA $rate % : $currency $vat (net $currency $net, brut $currency $gross)';
  }

  @override
  String get reportMethodCash => 'Espèces';

  @override
  String get reportMethodCard => 'Carte';

  @override
  String get reportMethodTwint => 'TWINT';

  @override
  String get reportMethodBankTransfer => 'Virement bancaire';

  @override
  String get exportTitle => 'Exporter les commandes en CSV';

  @override
  String exportFrom(String date) {
    return 'Du $date';
  }

  @override
  String exportTo(String date) {
    return 'Au $date';
  }

  @override
  String get exportStatusSent => 'Envoyées';

  @override
  String get exportStatusVoided => 'Annulées';

  @override
  String get exportStatusAll => 'Toutes';

  @override
  String get exportDownload => 'Télécharger';

  @override
  String get printerUsbUnsupported =>
      'Les imprimantes USB nécessitent Chrome ou Edge sur un ordinateur, ou l’app Android.';

  @override
  String get authTrialEnded =>
      'La période d\'essai de cet établissement est terminée. La personne de contact a reçu un e-mail avec la marche à suivre.';

  @override
  String get authRegisterBusiness => 'Inscrire un nouvel établissement';

  @override
  String trialDaysLeft(int days, String date) {
    String _temp0 = intl.Intl.pluralLogic(
      days,
      locale: localeName,
      other: 'Encore $days jours d\'essai, jusqu\'au $date',
      one: 'Encore 1 jour d\'essai, jusqu\'au $date',
      zero: 'Dernier jour d\'essai: $date',
    );
    return '$_temp0';
  }

  @override
  String get trialDetailsByEmail => 'Les détails ont été envoyés par e-mail.';

  @override
  String get trialRequestLicense => 'Demander une licence';

  @override
  String get homeSectionInventory => 'Inventaire';

  @override
  String inventoryLowCount(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '$count articles bas',
      one: '1 article bas',
      zero: 'Aucun article bas',
    );
    return '$_temp0';
  }

  @override
  String get inventoryFilterLow => 'Stock bas';

  @override
  String get inventoryJournal => 'Journal';

  @override
  String get inventoryNotTracked => 'Sans suivi du stock';

  @override
  String inventoryStock(String stock) {
    return 'Stock $stock';
  }

  @override
  String inventoryStockMin(String stock, String min) {
    return 'Stock $stock · minimum $min';
  }

  @override
  String get inventoryLow => 'Bas';

  @override
  String get inventoryEmpty => 'Pas encore d\'articles';

  @override
  String get inventoryNoLowItems => 'Aucun article n\'est bas';

  @override
  String get inventorySelectItem => 'Choisissez un article';

  @override
  String get inventoryTrack => 'Suivre le stock';

  @override
  String get inventoryUntrack => 'Arrêter le suivi';

  @override
  String inventoryUntrackTitle(String item) {
    return 'Arrêter le suivi de $item ?';
  }

  @override
  String get inventoryUntrackMessage =>
      'L\'article redevient illimité. Le journal est conservé ; un nouveau suivi demande un nouveau stock initial.';

  @override
  String get inventoryEditMin => 'Stock minimum';

  @override
  String get inventoryReceipt => 'Entrée de marchandises';

  @override
  String get inventoryCount => 'Comptage';

  @override
  String get inventoryStartStock => 'Stock initial';

  @override
  String get inventoryMinOptional => 'Stock minimum (facultatif)';

  @override
  String get inventoryQty => 'Pièces';

  @override
  String get inventoryNoteOptional => 'Note (facultatif)';

  @override
  String get inventoryCounted => 'Stock compté';

  @override
  String get inventoryReason => 'Motif';

  @override
  String get inventoryReasonRequired => 'Saisissez un motif';

  @override
  String inventoryWholeNumber(String min) {
    return 'Saisissez un nombre entier de $min à 99 999';
  }

  @override
  String get inventoryKindStart => 'Début du suivi';

  @override
  String get inventoryKindReceipt => 'Entrée de marchandises';

  @override
  String get inventoryKindCount => 'Comptage';

  @override
  String get inventoryKindSale => 'Vente';

  @override
  String get inventoryKindCancel => 'Annulation';

  @override
  String inventoryOrderRef(String id) {
    return 'Commande $id';
  }

  @override
  String inventoryJournalOf(String item) {
    return 'Journal : $item';
  }

  @override
  String get inventoryJournalAll => 'Journal de tous les articles';

  @override
  String get inventoryNoMovements => 'Aucune entrée pendant cette période';

  @override
  String get menuSoldOut => 'Épuisé';

  @override
  String orderStockLeft(String count) {
    return 'reste $count';
  }

  @override
  String inventoryReserved(String reserved) {
    return '$reserved réservé(s)';
  }

  @override
  String get inventoryGuestSale => 'Commande client';

  @override
  String get featureSelfOrdering => 'Commande autonome';

  @override
  String get featureHelpSelfOrdering =>
      'Les clients commandent et paient eux-mêmes par code QR ou sur un écran de commande';

  @override
  String get featureSelfOrderingUnavailable =>
      'Non disponible : la commande autonome n\'existe que sur les installations hébergées';

  @override
  String get paymentProviderTitle => 'Paiement en ligne';

  @override
  String get paymentProviderHelp =>
      'Les clients paient les commandes autonomes via votre propre compte marchand Payrexx. Les remboursements se font dans le tableau de bord Payrexx.';

  @override
  String get paymentProviderName => 'Prestataire';

  @override
  String get paymentProviderInstance => 'Nom de l\'instance';

  @override
  String get paymentProviderSecret => 'Secret API';

  @override
  String get paymentProviderSecretSaved =>
      'Secret enregistré. Laissez vide pour le conserver.';

  @override
  String get paymentProviderTest => 'Tester les identifiants';

  @override
  String get paymentProviderTestOk =>
      'Le prestataire de paiement a accepté les identifiants';

  @override
  String get paymentProviderSaved => 'Prestataire de paiement enregistré';

  @override
  String get adminTablesQrDownload => 'Codes QR';

  @override
  String get adminTablesQrRegenerate => 'Nouveau code QR';

  @override
  String adminTablesQrRegenerateTitle(String number) {
    return 'Nouveau code QR pour la table $number ?';
  }

  @override
  String get adminTablesQrRegenerateText =>
      'Le code QR imprimé de cette table cesse de fonctionner immédiatement. Imprimez et placez la nouvelle carte.';

  @override
  String adminTablesQrRegenerated(String number) {
    return 'La table $number a un nouveau code QR';
  }

  @override
  String get counterOrderingTitle => 'Commande au comptoir';

  @override
  String get counterOrderingHelp =>
      'Les clients scannent la carte QR ou commandent sur un écran dans le magasin et retirent au comptoir.';

  @override
  String get counterOrderingQrDownload => 'Télécharger le code QR';

  @override
  String get counterOrderingMonitor => 'Ouvrir l\'écran de commande';

  @override
  String get guestTitle => 'Commander';

  @override
  String guestTable(String number) {
    return 'Table $number';
  }

  @override
  String get guestCounterPickup => 'À retirer au comptoir';

  @override
  String get guestStateNotAvailable =>
      'La commande autonome n\'est pas disponible pour le moment, veuillez commander auprès du personnel';

  @override
  String get guestStateInvalidCode =>
      'Ce code QR n\'est plus valable, veuillez commander auprès du personnel';

  @override
  String get guestStateScanTableCode =>
      'Veuillez scanner le code QR de votre table';

  @override
  String get guestStateOrderWithStaff =>
      'Veuillez commander auprès du personnel';

  @override
  String get guestAdd => 'Ajouter';

  @override
  String get guestSoldOut => 'Épuisé';

  @override
  String get guestCart => 'Votre commande';

  @override
  String get guestCartEmpty => 'Votre commande est vide';

  @override
  String get guestTotal => 'Total';

  @override
  String get guestName => 'Votre nom';

  @override
  String get guestNameRequired => 'Saisissez votre nom';

  @override
  String get guestNote => 'Remarque';

  @override
  String get guestNoteHint => 'p. ex. sans olives';

  @override
  String get guestAddNote => 'Ajouter une remarque';

  @override
  String get guestEditNote => 'Modifier la remarque';

  @override
  String guestPay(String amount) {
    return 'Payer $amount';
  }

  @override
  String guestToCart(int count, String amount) {
    return 'Vers la commande ($count) · $amount';
  }

  @override
  String get guestPaymentCancelled =>
      'Le paiement a été annulé. Votre commande est toujours là, vous pouvez payer à nouveau.';

  @override
  String get guestPaymentFailed =>
      'Le paiement a échoué. Votre commande est toujours là, vous pouvez payer à nouveau.';

  @override
  String get guestExpired =>
      'Le délai de paiement a expiré. Veuillez payer à nouveau.';

  @override
  String get guestWaitingForPayment => 'En attente du paiement…';

  @override
  String get guestScanToPay =>
      'Scannez le code avec votre téléphone pour payer';

  @override
  String get guestConfirmationTitle => 'Merci, votre commande est payée';

  @override
  String guestOrderNumber(int number) {
    return 'Commande $number';
  }

  @override
  String guestServedAtTable(String number) {
    return 'Votre commande est servie à la table $number';
  }

  @override
  String get guestPickupHint => 'Veuillez retirer votre commande au comptoir';

  @override
  String guestPaidAmount(String amount) {
    return 'Payé : $amount';
  }

  @override
  String get guestNewOrder => 'Nouvelle commande';

  @override
  String get guestLanguage => 'Langue';

  @override
  String get guestConnectionError => 'Pas de connexion. Veuillez réessayer.';

  @override
  String get historyGuestName => 'Nom du client';

  @override
  String historyGuestOrder(String name) {
    return 'Client : $name';
  }

  @override
  String get historyGuestMark => 'Commande autonome, payée en ligne';

  @override
  String get historyUnprintedGuestTitle =>
      'Commandes clients payées non imprimées';

  @override
  String get homeSectionFloorPlan => 'Plan de salle';

  @override
  String get floorPlanEmpty => 'Aucun plan de salle n\'a encore été créé.';

  @override
  String get floorPlanRefresh => 'Actualiser';

  @override
  String get adminTablesViewList => 'Liste';

  @override
  String get adminTablesViewPlan => 'Plan';

  @override
  String get floorPlanPhoneHint =>
      'Le plan ne peut être modifié que sur une tablette ou un ordinateur.';

  @override
  String get floorPlanSize => 'Taille du plan';

  @override
  String get floorPlanWidth => 'Largeur (cases)';

  @override
  String get floorPlanHeight => 'Hauteur (cases)';

  @override
  String get floorPlanNotPlaced => 'Tables non placées';

  @override
  String get floorPlanAllPlaced => 'Toutes les tables sont placées';

  @override
  String get floorPlanZones => 'Zones des groupes';

  @override
  String get floorPlanAllZones => 'Chaque groupe a une zone';

  @override
  String get floorPlanDecoration => 'Décoration';

  @override
  String get floorPlanKindWall => 'Mur';

  @override
  String get floorPlanKindBar => 'Comptoir';

  @override
  String get floorPlanKindEntrance => 'Entrée';

  @override
  String get floorPlanKindLabel => 'Texte';

  @override
  String get floorPlanDragHint =>
      'Faites glisser les éléments sur le plan. Touchez un élément du plan pour le modifier.';

  @override
  String get floorPlanColumn => 'Colonne';

  @override
  String get floorPlanRow => 'Ligne';

  @override
  String get floorPlanItemWidth => 'Largeur';

  @override
  String get floorPlanItemHeight => 'Hauteur';

  @override
  String floorPlanIncrease(String label) {
    return 'Augmenter $label';
  }

  @override
  String floorPlanDecrease(String label) {
    return 'Diminuer $label';
  }

  @override
  String get floorPlanShapeRound => 'Ronde';

  @override
  String get floorPlanShapeRect => 'Rectangulaire';

  @override
  String get floorPlanText => 'Texte';

  @override
  String get floorPlanRemove => 'Retirer du plan';

  @override
  String floorPlanZoneOf(String name) {
    return 'Zone $name';
  }

  @override
  String get floorPlanDiscard => 'Annuler les modifications';

  @override
  String get floorPlanSaved => 'Plan de salle enregistré';

  @override
  String get floorPlanDiscardTitle => 'Annuler les modifications ?';

  @override
  String get floorPlanDiscardText =>
      'Vos modifications du plan de salle ne sont pas enregistrées.';

  @override
  String get floorPlanStay => 'Rester';

  @override
  String get floorPlanDiscardConfirm => 'Annuler les modifications';

  @override
  String get floorPlanZoom => 'Zoom';

  @override
  String get floorPlanSelectHint =>
      'Sélectionnez un élément du plan pour le modifier.';

  @override
  String get floorPlanExport => 'Exporter en PDF';

  @override
  String get floorPlanExportTitle => 'Exporter le plan de salle';

  @override
  String get floorPlanExportPaper => 'Format du papier';

  @override
  String get floorPlanExportConfirm => 'Exporter';

  @override
  String get floorPlanExportSaveFirst => 'Enregistrez d\'abord le plan';
}
