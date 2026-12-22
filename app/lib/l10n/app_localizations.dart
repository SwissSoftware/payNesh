import 'dart:async';

import 'package:flutter/foundation.dart';
import 'package:flutter/widgets.dart';
import 'package:flutter_localizations/flutter_localizations.dart';
import 'package:intl/intl.dart' as intl;

import 'app_localizations_de.dart';
import 'app_localizations_en.dart';
import 'app_localizations_es.dart';
import 'app_localizations_fr.dart';
import 'app_localizations_it.dart';

// ignore_for_file: type=lint

/// Callers can lookup localized strings with an instance of AppLocalizations
/// returned by `AppLocalizations.of(context)`.
///
/// Applications need to include `AppLocalizations.delegate()` in their app's
/// `localizationDelegates` list, and the locales they support in the app's
/// `supportedLocales` list. For example:
///
/// ```dart
/// import 'l10n/app_localizations.dart';
///
/// return MaterialApp(
///   localizationsDelegates: AppLocalizations.localizationsDelegates,
///   supportedLocales: AppLocalizations.supportedLocales,
///   home: MyApplicationHome(),
/// );
/// ```
///
/// ## Update pubspec.yaml
///
/// Please make sure to update your pubspec.yaml to include the following
/// packages:
///
/// ```yaml
/// dependencies:
///   # Internationalization support.
///   flutter_localizations:
///     sdk: flutter
///   intl: any # Use the pinned version from flutter_localizations
///
///   # Rest of dependencies
/// ```
///
/// ## iOS Applications
///
/// iOS applications define key application metadata, including supported
/// locales, in an Info.plist file that is built into the application bundle.
/// To configure the locales supported by your app, you’ll need to edit this
/// file.
///
/// First, open your project’s ios/Runner.xcworkspace Xcode workspace file.
/// Then, in the Project Navigator, open the Info.plist file under the Runner
/// project’s Runner folder.
///
/// Next, select the Information Property List item, select Add Item from the
/// Editor menu, then select Localizations from the pop-up menu.
///
/// Select and expand the newly-created Localizations item then, for each
/// locale your application supports, add a new item and select the locale
/// you wish to add from the pop-up menu in the Value field. This list should
/// be consistent with the languages listed in the AppLocalizations.supportedLocales
/// property.
abstract class AppLocalizations {
  AppLocalizations(String locale)
    : localeName = intl.Intl.canonicalizedLocale(locale.toString());

  final String localeName;

  static AppLocalizations of(BuildContext context) {
    return Localizations.of<AppLocalizations>(context, AppLocalizations)!;
  }

  static const LocalizationsDelegate<AppLocalizations> delegate =
      _AppLocalizationsDelegate();

  /// A list of this localizations delegate along with the default localizations
  /// delegates.
  ///
  /// Returns a list of localizations delegates containing this delegate along with
  /// GlobalMaterialLocalizations.delegate, GlobalCupertinoLocalizations.delegate,
  /// and GlobalWidgetsLocalizations.delegate.
  ///
  /// Additional delegates can be added by appending to this list in
  /// MaterialApp. This list does not have to be used at all if a custom list
  /// of delegates is preferred or required.
  static const List<LocalizationsDelegate<dynamic>> localizationsDelegates =
      <LocalizationsDelegate<dynamic>>[
        delegate,
        GlobalMaterialLocalizations.delegate,
        GlobalCupertinoLocalizations.delegate,
        GlobalWidgetsLocalizations.delegate,
      ];

  /// A list of this localizations delegate's supported locales.
  static const List<Locale> supportedLocales = <Locale>[
    Locale('de'),
    Locale('en'),
    Locale('es'),
    Locale('fr'),
    Locale('it'),
  ];

  /// Name of this language in itself, shown in the language picker
  ///
  /// In en, this message translates to:
  /// **'English'**
  String get languageName;

  /// No description provided for @commonCancel.
  ///
  /// In en, this message translates to:
  /// **'Cancel'**
  String get commonCancel;

  /// No description provided for @commonSave.
  ///
  /// In en, this message translates to:
  /// **'Save'**
  String get commonSave;

  /// No description provided for @commonDelete.
  ///
  /// In en, this message translates to:
  /// **'Delete'**
  String get commonDelete;

  /// No description provided for @commonClose.
  ///
  /// In en, this message translates to:
  /// **'Close'**
  String get commonClose;

  /// No description provided for @commonOk.
  ///
  /// In en, this message translates to:
  /// **'OK'**
  String get commonOk;

  /// No description provided for @commonRetry.
  ///
  /// In en, this message translates to:
  /// **'Retry'**
  String get commonRetry;

  /// No description provided for @commonEdit.
  ///
  /// In en, this message translates to:
  /// **'Edit'**
  String get commonEdit;

  /// No description provided for @commonAdd.
  ///
  /// In en, this message translates to:
  /// **'Add'**
  String get commonAdd;

  /// No description provided for @commonBack.
  ///
  /// In en, this message translates to:
  /// **'Back'**
  String get commonBack;

  /// No description provided for @commonYes.
  ///
  /// In en, this message translates to:
  /// **'Yes'**
  String get commonYes;

  /// No description provided for @commonNo.
  ///
  /// In en, this message translates to:
  /// **'No'**
  String get commonNo;

  /// No description provided for @commonConfirm.
  ///
  /// In en, this message translates to:
  /// **'Confirm'**
  String get commonConfirm;

  /// No description provided for @authBusinessCodeRequired.
  ///
  /// In en, this message translates to:
  /// **'Enter the business code'**
  String get authBusinessCodeRequired;

  /// No description provided for @authConnectBusinessTitle.
  ///
  /// In en, this message translates to:
  /// **'Connect to this business?'**
  String get authConnectBusinessTitle;

  /// No description provided for @authConnect.
  ///
  /// In en, this message translates to:
  /// **'Connect'**
  String get authConnect;

  /// No description provided for @authBusinessCodeIntro.
  ///
  /// In en, this message translates to:
  /// **'Enter the code of your business. Your admin knows it.'**
  String get authBusinessCodeIntro;

  /// No description provided for @authBusinessCodeLabel.
  ///
  /// In en, this message translates to:
  /// **'Business code'**
  String get authBusinessCodeLabel;

  /// No description provided for @authContinue.
  ///
  /// In en, this message translates to:
  /// **'Continue'**
  String get authContinue;

  /// No description provided for @authBusinessNotFound.
  ///
  /// In en, this message translates to:
  /// **'Business code not found'**
  String get authBusinessNotFound;

  /// No description provided for @authBusinessNotAvailable.
  ///
  /// In en, this message translates to:
  /// **'This business is currently not available'**
  String get authBusinessNotAvailable;

  /// No description provided for @authBusinessNoConnection.
  ///
  /// In en, this message translates to:
  /// **'No connection. Check the internet connection and try again.'**
  String get authBusinessNoConnection;

  /// No description provided for @authLoginRequired.
  ///
  /// In en, this message translates to:
  /// **'Enter username and PIN'**
  String get authLoginRequired;

  /// No description provided for @authUsername.
  ///
  /// In en, this message translates to:
  /// **'Username'**
  String get authUsername;

  /// No description provided for @authPin.
  ///
  /// In en, this message translates to:
  /// **'PIN'**
  String get authPin;

  /// No description provided for @authLogIn.
  ///
  /// In en, this message translates to:
  /// **'Log in'**
  String get authLogIn;

  /// No description provided for @authChangeBusiness.
  ///
  /// In en, this message translates to:
  /// **'Change business'**
  String get authChangeBusiness;

  /// No description provided for @authSessionEnded.
  ///
  /// In en, this message translates to:
  /// **'Your session has ended. Please log in again.'**
  String get authSessionEnded;

  /// No description provided for @homeSectionOrder.
  ///
  /// In en, this message translates to:
  /// **'Order'**
  String get homeSectionOrder;

  /// No description provided for @homeSectionHistory.
  ///
  /// In en, this message translates to:
  /// **'History'**
  String get homeSectionHistory;

  /// No description provided for @homeSectionCustomer.
  ///
  /// In en, this message translates to:
  /// **'Customer'**
  String get homeSectionCustomer;

  /// No description provided for @homeSectionInvoices.
  ///
  /// In en, this message translates to:
  /// **'Invoices'**
  String get homeSectionInvoices;

  /// No description provided for @homeSectionReport.
  ///
  /// In en, this message translates to:
  /// **'Report'**
  String get homeSectionReport;

  /// No description provided for @homeSectionItemsSetup.
  ///
  /// In en, this message translates to:
  /// **'{items} setup'**
  String homeSectionItemsSetup(String items);

  /// No description provided for @homeSectionTables.
  ///
  /// In en, this message translates to:
  /// **'Tables'**
  String get homeSectionTables;

  /// No description provided for @homeSectionPrinters.
  ///
  /// In en, this message translates to:
  /// **'Printers'**
  String get homeSectionPrinters;

  /// No description provided for @homeSectionStaff.
  ///
  /// In en, this message translates to:
  /// **'Staff'**
  String get homeSectionStaff;

  /// No description provided for @homeSectionSettings.
  ///
  /// In en, this message translates to:
  /// **'Settings'**
  String get homeSectionSettings;

  /// No description provided for @homeSectionStation.
  ///
  /// In en, this message translates to:
  /// **'Station'**
  String get homeSectionStation;

  /// No description provided for @homeMore.
  ///
  /// In en, this message translates to:
  /// **'More'**
  String get homeMore;

  /// No description provided for @homeLogOut.
  ///
  /// In en, this message translates to:
  /// **'Log out'**
  String get homeLogOut;

  /// No description provided for @homeBusinessLogoLabel.
  ///
  /// In en, this message translates to:
  /// **'{name} logo'**
  String homeBusinessLogoLabel(String name);

  /// No description provided for @homeBusinessLogo.
  ///
  /// In en, this message translates to:
  /// **'Business logo'**
  String get homeBusinessLogo;

  /// No description provided for @stationAlertStatus.
  ///
  /// In en, this message translates to:
  /// **'{printer}: {status}'**
  String stationAlertStatus(String printer, String status);

  /// No description provided for @stationAlertStatusWaiting.
  ///
  /// In en, this message translates to:
  /// **'{printer}: {status}, {count, plural, =1{1 ticket} other{{count} tickets}} waiting'**
  String stationAlertStatusWaiting(String printer, String status, int count);

  /// No description provided for @stationAlertWaitingLong.
  ///
  /// In en, this message translates to:
  /// **'{printer}: {count, plural, =1{1 ticket} other{{count} tickets}} waiting for {seconds} s'**
  String stationAlertWaitingLong(String printer, int count, String seconds);

  /// No description provided for @stationAlertUnclear.
  ///
  /// In en, this message translates to:
  /// **'{printer}: {count, plural, =1{1 unclear ticket} other{{count} unclear tickets}}, check the pile'**
  String stationAlertUnclear(String printer, int count);

  /// No description provided for @stationNoPrinter.
  ///
  /// In en, this message translates to:
  /// **'No printer is assigned to this station.'**
  String get stationNoPrinter;

  /// No description provided for @stationNoTickets.
  ///
  /// In en, this message translates to:
  /// **'No tickets yet today.'**
  String get stationNoTickets;

  /// No description provided for @stationArmSound.
  ///
  /// In en, this message translates to:
  /// **'Tap to enable sound alerts'**
  String get stationArmSound;

  /// No description provided for @stationLastPrinted.
  ///
  /// In en, this message translates to:
  /// **'last {label}'**
  String stationLastPrinted(String label);

  /// No description provided for @stationKindStorno.
  ///
  /// In en, this message translates to:
  /// **'STORNO'**
  String get stationKindStorno;

  /// No description provided for @stationKindReprint.
  ///
  /// In en, this message translates to:
  /// **'reprint'**
  String get stationKindReprint;

  /// No description provided for @stationStatusWaitingReason.
  ///
  /// In en, this message translates to:
  /// **'Waiting: {reason}'**
  String stationStatusWaitingReason(String reason);

  /// No description provided for @stationStatusWaiting.
  ///
  /// In en, this message translates to:
  /// **'Waiting'**
  String get stationStatusWaiting;

  /// No description provided for @stationStatusPrinting.
  ///
  /// In en, this message translates to:
  /// **'Printing…'**
  String get stationStatusPrinting;

  /// No description provided for @stationStatusPrinted.
  ///
  /// In en, this message translates to:
  /// **'Printed'**
  String get stationStatusPrinted;

  /// No description provided for @stationStatusUnclearOpen.
  ///
  /// In en, this message translates to:
  /// **'UNCLEAR: {error}'**
  String stationStatusUnclearOpen(String error);

  /// No description provided for @stationStatusUnclearResolved.
  ///
  /// In en, this message translates to:
  /// **'Unclear, resolved'**
  String get stationStatusUnclearResolved;

  /// No description provided for @stationStatusFailed.
  ///
  /// In en, this message translates to:
  /// **'Failed: {error}'**
  String stationStatusFailed(String error);

  /// No description provided for @stationTicketTable.
  ///
  /// In en, this message translates to:
  /// **'Table {table}'**
  String stationTicketTable(String table);

  /// No description provided for @stationTicketSubtitle.
  ///
  /// In en, this message translates to:
  /// **'{waiter} · {count, plural, =1{1 line} other{{count} lines}} · {status}'**
  String stationTicketSubtitle(String waiter, int count, String status);

  /// No description provided for @stationWasPrinted.
  ///
  /// In en, this message translates to:
  /// **'Was printed'**
  String get stationWasPrinted;

  /// No description provided for @stationReprint.
  ///
  /// In en, this message translates to:
  /// **'Reprint'**
  String get stationReprint;

  /// No description provided for @stationOrderTitle.
  ///
  /// In en, this message translates to:
  /// **'Order'**
  String get stationOrderTitle;

  /// No description provided for @stationOrderTitleTable.
  ///
  /// In en, this message translates to:
  /// **'Table {table} · #{id}'**
  String stationOrderTitleTable(String table, String id);

  /// No description provided for @stationVoidTitle.
  ///
  /// In en, this message translates to:
  /// **'Void the order for table {table}?'**
  String stationVoidTitle(String table);

  /// No description provided for @stationVoidOrder.
  ///
  /// In en, this message translates to:
  /// **'Void order'**
  String get stationVoidOrder;

  /// No description provided for @stationDone.
  ///
  /// In en, this message translates to:
  /// **'{action}: done'**
  String stationDone(String action);

  /// No description provided for @stationVoided.
  ///
  /// In en, this message translates to:
  /// **'Voided'**
  String get stationVoided;

  /// No description provided for @stationVoidedBy.
  ///
  /// In en, this message translates to:
  /// **'Voided by {who}'**
  String stationVoidedBy(String who);

  /// No description provided for @stationVoidedAt.
  ///
  /// In en, this message translates to:
  /// **'Voided at {station}'**
  String stationVoidedAt(String station);

  /// No description provided for @stationVoidedByAt.
  ///
  /// In en, this message translates to:
  /// **'Voided by {who} at {station}'**
  String stationVoidedByAt(String who, String station);

  /// No description provided for @stationCancelled.
  ///
  /// In en, this message translates to:
  /// **'Cancelled'**
  String get stationCancelled;

  /// No description provided for @stationCancelledBy.
  ///
  /// In en, this message translates to:
  /// **'Cancelled by {who}'**
  String stationCancelledBy(String who);

  /// No description provided for @stationCancelledAt.
  ///
  /// In en, this message translates to:
  /// **'Cancelled at {station}'**
  String stationCancelledAt(String station);

  /// No description provided for @stationCancelledByAt.
  ///
  /// In en, this message translates to:
  /// **'Cancelled by {who} at {station}'**
  String stationCancelledByAt(String who, String station);

  /// No description provided for @stationCancelTitle.
  ///
  /// In en, this message translates to:
  /// **'Cancel {qty} × {name}?'**
  String stationCancelTitle(String qty, String name);

  /// No description provided for @stationCancelLine.
  ///
  /// In en, this message translates to:
  /// **'Cancel line'**
  String get stationCancelLine;

  /// No description provided for @stationCancelButton.
  ///
  /// In en, this message translates to:
  /// **'Cancel'**
  String get stationCancelButton;

  /// No description provided for @stationConfirmRequired.
  ///
  /// In en, this message translates to:
  /// **'Reason, username, and PIN are required'**
  String get stationConfirmRequired;

  /// No description provided for @stationReason.
  ///
  /// In en, this message translates to:
  /// **'Reason'**
  String get stationReason;

  /// No description provided for @stationYourUsername.
  ///
  /// In en, this message translates to:
  /// **'Your username'**
  String get stationYourUsername;

  /// No description provided for @stationYourPin.
  ///
  /// In en, this message translates to:
  /// **'Your PIN'**
  String get stationYourPin;

  /// No description provided for @bridgeTitle.
  ///
  /// In en, this message translates to:
  /// **'Print bridge'**
  String get bridgeTitle;

  /// No description provided for @bridgeEmpty.
  ///
  /// In en, this message translates to:
  /// **'No USB printer is paired with this device. An admin pairs one on the Printers page.'**
  String get bridgeEmpty;

  /// No description provided for @bridgeRunsTitle.
  ///
  /// In en, this message translates to:
  /// **'USB printing runs while the app is running'**
  String get bridgeRunsTitle;

  /// No description provided for @bridgeRunsHint.
  ///
  /// In en, this message translates to:
  /// **'You do not need to keep this screen open. Keep the app in the foreground; browsers may delay printing from hidden tabs.'**
  String get bridgeRunsHint;

  /// No description provided for @bridgeHiddenTitle.
  ///
  /// In en, this message translates to:
  /// **'This screen was in the background'**
  String get bridgeHiddenTitle;

  /// No description provided for @bridgeHiddenHint.
  ///
  /// In en, this message translates to:
  /// **'Browsers may slow down hidden tabs, so tickets can print late. Keep the app open and the tab visible when possible.'**
  String get bridgeHiddenHint;

  /// No description provided for @bridgeDismiss.
  ///
  /// In en, this message translates to:
  /// **'Dismiss'**
  String get bridgeDismiss;

  /// No description provided for @bridgeRemoved.
  ///
  /// In en, this message translates to:
  /// **'This printer was deleted or paired with another device. This device no longer prints it.'**
  String get bridgeRemoved;

  /// No description provided for @bridgeForget.
  ///
  /// In en, this message translates to:
  /// **'Remove from this device'**
  String get bridgeForget;

  /// No description provided for @bridgeStatus.
  ///
  /// In en, this message translates to:
  /// **'Status: {status}'**
  String bridgeStatus(String status);

  /// No description provided for @bridgeWaiting.
  ///
  /// In en, this message translates to:
  /// **'Waiting: {count}'**
  String bridgeWaiting(String count);

  /// No description provided for @bridgeServerUnreachable.
  ///
  /// In en, this message translates to:
  /// **'Server not reachable ({error}); trying again.'**
  String bridgeServerUnreachable(String error);

  /// No description provided for @bridgeServerErrorStatus.
  ///
  /// In en, this message translates to:
  /// **'Server error {status}'**
  String bridgeServerErrorStatus(String status);

  /// No description provided for @bridgeTicketPrinted.
  ///
  /// In en, this message translates to:
  /// **'Ticket printed at {time}'**
  String bridgeTicketPrinted(String time);

  /// No description provided for @bridgeTicketWaits.
  ///
  /// In en, this message translates to:
  /// **'Ticket waits: {reason} ({time})'**
  String bridgeTicketWaits(String reason, String time);

  /// No description provided for @bridgeTicketUnclear.
  ///
  /// In en, this message translates to:
  /// **'Ticket unclear: {reason} ({time})'**
  String bridgeTicketUnclear(String reason, String time);

  /// No description provided for @bridgeTestPrinted.
  ///
  /// In en, this message translates to:
  /// **'Test print printed at {time}'**
  String bridgeTestPrinted(String time);

  /// No description provided for @bridgeTestWaits.
  ///
  /// In en, this message translates to:
  /// **'Test print waits: {reason} ({time})'**
  String bridgeTestWaits(String reason, String time);

  /// No description provided for @bridgeTestUnclear.
  ///
  /// In en, this message translates to:
  /// **'Test print unclear: {reason} ({time})'**
  String bridgeTestUnclear(String reason, String time);

  /// No description provided for @bridgeStateReady.
  ///
  /// In en, this message translates to:
  /// **'ready'**
  String get bridgeStateReady;

  /// No description provided for @bridgeStateOffline.
  ///
  /// In en, this message translates to:
  /// **'offline'**
  String get bridgeStateOffline;

  /// No description provided for @bridgeStatePaperEnd.
  ///
  /// In en, this message translates to:
  /// **'paper end'**
  String get bridgeStatePaperEnd;

  /// No description provided for @bridgeStateCoverOpen.
  ///
  /// In en, this message translates to:
  /// **'cover open'**
  String get bridgeStateCoverOpen;

  /// No description provided for @bridgeStatePaperNearEnd.
  ///
  /// In en, this message translates to:
  /// **'paper near end'**
  String get bridgeStatePaperNearEnd;

  /// No description provided for @bridgeStateUnknown.
  ///
  /// In en, this message translates to:
  /// **'unknown'**
  String get bridgeStateUnknown;

  /// No description provided for @bridgeDetailNotConnected.
  ///
  /// In en, this message translates to:
  /// **'USB printer not connected'**
  String get bridgeDetailNotConnected;

  /// No description provided for @bridgeReasonOffline.
  ///
  /// In en, this message translates to:
  /// **'printer offline'**
  String get bridgeReasonOffline;

  /// No description provided for @bridgeReasonConnectionLost.
  ///
  /// In en, this message translates to:
  /// **'USB connection lost while printing'**
  String get bridgeReasonConnectionLost;

  /// No description provided for @bridgeReasonPaperEndPrinting.
  ///
  /// In en, this message translates to:
  /// **'paper end while printing'**
  String get bridgeReasonPaperEndPrinting;

  /// No description provided for @apiNoConnection.
  ///
  /// In en, this message translates to:
  /// **'No connection to the server'**
  String get apiNoConnection;

  /// No description provided for @apiErrorStatus.
  ///
  /// In en, this message translates to:
  /// **'Error {status}'**
  String apiErrorStatus(String status);

  /// No description provided for @orderTableLabel.
  ///
  /// In en, this message translates to:
  /// **'Table {table}'**
  String orderTableLabel(String table);

  /// No description provided for @orderNumberTitle.
  ///
  /// In en, this message translates to:
  /// **'Order {id}'**
  String orderNumberTitle(String id);

  /// No description provided for @orderInvoiceStatusOpen.
  ///
  /// In en, this message translates to:
  /// **'open'**
  String get orderInvoiceStatusOpen;

  /// No description provided for @orderInvoiceStatusPaid.
  ///
  /// In en, this message translates to:
  /// **'paid'**
  String get orderInvoiceStatusPaid;

  /// No description provided for @orderInvoiceStatusCancelled.
  ///
  /// In en, this message translates to:
  /// **'cancelled'**
  String get orderInvoiceStatusCancelled;

  /// No description provided for @orderByWho.
  ///
  /// In en, this message translates to:
  /// **'by {who}'**
  String orderByWho(String who);

  /// No description provided for @orderAtStation.
  ///
  /// In en, this message translates to:
  /// **'at {station}'**
  String orderAtStation(String station);

  /// No description provided for @orderVoided.
  ///
  /// In en, this message translates to:
  /// **'Voided'**
  String get orderVoided;

  /// No description provided for @orderCancelled.
  ///
  /// In en, this message translates to:
  /// **'Cancelled'**
  String get orderCancelled;

  /// No description provided for @orderFieldRequired.
  ///
  /// In en, this message translates to:
  /// **'{label} is required'**
  String orderFieldRequired(String label);

  /// No description provided for @orderNoConnection.
  ///
  /// In en, this message translates to:
  /// **'No connection to the server. Orders cannot be sent until it is back.'**
  String get orderNoConnection;

  /// No description provided for @orderSendMaybeFailed.
  ///
  /// In en, this message translates to:
  /// **'Connection lost: the order may or may not have arrived. Sending again is safe and cannot create a second order.'**
  String get orderSendMaybeFailed;

  /// No description provided for @orderTableInvalid.
  ///
  /// In en, this message translates to:
  /// **'1 to 10 letters or digits'**
  String get orderTableInvalid;

  /// No description provided for @orderNoteTitle.
  ///
  /// In en, this message translates to:
  /// **'Note for {item}'**
  String orderNoteTitle(String item);

  /// No description provided for @orderNote.
  ///
  /// In en, this message translates to:
  /// **'Note'**
  String get orderNote;

  /// No description provided for @orderChooseATable.
  ///
  /// In en, this message translates to:
  /// **'Choose a table'**
  String get orderChooseATable;

  /// No description provided for @orderChooseACustomer.
  ///
  /// In en, this message translates to:
  /// **'Choose a customer'**
  String get orderChooseACustomer;

  /// No description provided for @orderForTable.
  ///
  /// In en, this message translates to:
  /// **'Order for table {table}'**
  String orderForTable(String table);

  /// No description provided for @orderForCustomer.
  ///
  /// In en, this message translates to:
  /// **'Order for {name}'**
  String orderForCustomer(String name);

  /// No description provided for @orderPlain.
  ///
  /// In en, this message translates to:
  /// **'Order'**
  String get orderPlain;

  /// No description provided for @orderSentMessage.
  ///
  /// In en, this message translates to:
  /// **'{what} {send, select, send{sent} confirm{confirmed} sell{sold} other{done}}'**
  String orderSentMessage(String what, String send);

  /// No description provided for @orderSentInvoiceFailed.
  ///
  /// In en, this message translates to:
  /// **'{what} {send, select, send{sent} confirm{confirmed} sell{sold} other{done}}, but the invoice was not issued: {error}. Issue it from the history.'**
  String orderSentInvoiceFailed(String what, String send, String error);

  /// No description provided for @orderInvoiceIssued.
  ///
  /// In en, this message translates to:
  /// **'Invoice {number} issued'**
  String orderInvoiceIssued(String number);

  /// No description provided for @orderInvoiceIssuedNoReceiptPrinter.
  ///
  /// In en, this message translates to:
  /// **'Invoice {number} issued, but no receipt was printed: no printer has receipts switched on'**
  String orderInvoiceIssuedNoReceiptPrinter(String number);

  /// No description provided for @orderInvoiceIssuedNoReceipt.
  ///
  /// In en, this message translates to:
  /// **'Invoice {number} issued, but no receipt was printed: {error}'**
  String orderInvoiceIssuedNoReceipt(String number, String error);

  /// No description provided for @orderItemCount.
  ///
  /// In en, this message translates to:
  /// **'{count, plural, =1{1 item} other{{count} items}}'**
  String orderItemCount(int count);

  /// No description provided for @orderHideLines.
  ///
  /// In en, this message translates to:
  /// **'Hide lines'**
  String get orderHideLines;

  /// No description provided for @orderShowLines.
  ///
  /// In en, this message translates to:
  /// **'Show lines'**
  String get orderShowLines;

  /// No description provided for @orderTapToAdd.
  ///
  /// In en, this message translates to:
  /// **'Tap items to add them.'**
  String get orderTapToAdd;

  /// No description provided for @orderTotal.
  ///
  /// In en, this message translates to:
  /// **'Total'**
  String get orderTotal;

  /// No description provided for @orderSending.
  ///
  /// In en, this message translates to:
  /// **'{send}…'**
  String orderSending(String send);

  /// No description provided for @orderNothingToSend.
  ///
  /// In en, this message translates to:
  /// **'Nothing to {send}'**
  String orderNothingToSend(String send);

  /// No description provided for @orderSendAndInvoiceCount.
  ///
  /// In en, this message translates to:
  /// **'{send} and invoice ({count})'**
  String orderSendAndInvoiceCount(String send, int count);

  /// No description provided for @orderSendCount.
  ///
  /// In en, this message translates to:
  /// **'{send} ({count})'**
  String orderSendCount(String send, int count);

  /// No description provided for @orderSendOnly.
  ///
  /// In en, this message translates to:
  /// **'{send} only, invoice later'**
  String orderSendOnly(String send);

  /// No description provided for @orderSendAndInvoice.
  ///
  /// In en, this message translates to:
  /// **'{send} and invoice'**
  String orderSendAndInvoice(String send);

  /// No description provided for @orderChooseTable.
  ///
  /// In en, this message translates to:
  /// **'Choose table'**
  String get orderChooseTable;

  /// No description provided for @orderChange.
  ///
  /// In en, this message translates to:
  /// **'Change'**
  String get orderChange;

  /// No description provided for @orderTableUnknown.
  ///
  /// In en, this message translates to:
  /// **'Table?'**
  String get orderTableUnknown;

  /// No description provided for @orderCustomerTooltip.
  ///
  /// In en, this message translates to:
  /// **'Customer: {name}'**
  String orderCustomerTooltip(String name);

  /// No description provided for @orderTable.
  ///
  /// In en, this message translates to:
  /// **'Table'**
  String get orderTable;

  /// No description provided for @orderSwitchTitle.
  ///
  /// In en, this message translates to:
  /// **'Table {from} has {count, plural, =1{1 item} other{{count} items}}'**
  String orderSwitchTitle(String from, int count);

  /// No description provided for @orderSwitchQuestion.
  ///
  /// In en, this message translates to:
  /// **'Take them along to table {to}, or leave them at table {from}?'**
  String orderSwitchQuestion(String from, String to);

  /// No description provided for @orderSwitchLeave.
  ///
  /// In en, this message translates to:
  /// **'Leave at table {from}'**
  String orderSwitchLeave(String from);

  /// No description provided for @orderSwitchTake.
  ///
  /// In en, this message translates to:
  /// **'Take along to table {to}'**
  String orderSwitchTake(String to);

  /// No description provided for @orderOneLess.
  ///
  /// In en, this message translates to:
  /// **'One less'**
  String get orderOneLess;

  /// No description provided for @orderOneMore.
  ///
  /// In en, this message translates to:
  /// **'One more'**
  String get orderOneMore;

  /// No description provided for @orderRemove.
  ///
  /// In en, this message translates to:
  /// **'Remove'**
  String get orderRemove;

  /// No description provided for @orderCustomer.
  ///
  /// In en, this message translates to:
  /// **'Customer'**
  String get orderCustomer;

  /// No description provided for @orderCustomerOptional.
  ///
  /// In en, this message translates to:
  /// **'Customer (optional)'**
  String get orderCustomerOptional;

  /// No description provided for @orderNoCustomer.
  ///
  /// In en, this message translates to:
  /// **'No customer'**
  String get orderNoCustomer;

  /// No description provided for @orderCustomerWithNumber.
  ///
  /// In en, this message translates to:
  /// **'{name} (No. {number})'**
  String orderCustomerWithNumber(String name, String number);

  /// No description provided for @orderReason.
  ///
  /// In en, this message translates to:
  /// **'Reason'**
  String get orderReason;

  /// No description provided for @orderCancelLineTitle.
  ///
  /// In en, this message translates to:
  /// **'Cancel {qty} × {name}?'**
  String orderCancelLineTitle(String qty, String name);

  /// No description provided for @orderCancelLine.
  ///
  /// In en, this message translates to:
  /// **'Cancel line'**
  String get orderCancelLine;

  /// No description provided for @orderVoidTableTitle.
  ///
  /// In en, this message translates to:
  /// **'Void the order for table {table}?'**
  String orderVoidTableTitle(String table);

  /// No description provided for @orderVoidCustomerTitle.
  ///
  /// In en, this message translates to:
  /// **'Void the order of {name}?'**
  String orderVoidCustomerTitle(String name);

  /// No description provided for @orderVoidThisTitle.
  ///
  /// In en, this message translates to:
  /// **'Void this order?'**
  String get orderVoidThisTitle;

  /// No description provided for @orderVoidOrder.
  ///
  /// In en, this message translates to:
  /// **'Void order'**
  String get orderVoidOrder;

  /// No description provided for @orderSentInfo.
  ///
  /// In en, this message translates to:
  /// **'Sent {date} {time} by {waiter}'**
  String orderSentInfo(String date, String time, String waiter);

  /// No description provided for @orderTicketUnclear.
  ///
  /// In en, this message translates to:
  /// **'{ticket} unclear: {error}'**
  String orderTicketUnclear(String ticket, String error);

  /// No description provided for @orderTicketFailed.
  ///
  /// In en, this message translates to:
  /// **'{ticket} failed: {error}'**
  String orderTicketFailed(String ticket, String error);

  /// No description provided for @orderCheckTickets.
  ///
  /// In en, this message translates to:
  /// **'Check the tickets at the printer. Reprint only if it is missing.'**
  String get orderCheckTickets;

  /// No description provided for @orderFixPrinter.
  ///
  /// In en, this message translates to:
  /// **'Fix the printer, then reprint the ticket.'**
  String get orderFixPrinter;

  /// No description provided for @orderReprint.
  ///
  /// In en, this message translates to:
  /// **'Reprint'**
  String get orderReprint;

  /// No description provided for @orderNotInvoiced.
  ///
  /// In en, this message translates to:
  /// **'Not invoiced'**
  String get orderNotInvoiced;

  /// No description provided for @orderInvoiceLabel.
  ///
  /// In en, this message translates to:
  /// **'Invoice {invoice}'**
  String orderInvoiceLabel(String invoice);

  /// No description provided for @orderIssueInvoice.
  ///
  /// In en, this message translates to:
  /// **'Issue invoice'**
  String get orderIssueInvoice;

  /// No description provided for @orderOpenInvoice.
  ///
  /// In en, this message translates to:
  /// **'Open invoice'**
  String get orderOpenInvoice;

  /// No description provided for @orderTickets.
  ///
  /// In en, this message translates to:
  /// **'Tickets'**
  String get orderTickets;

  /// No description provided for @orderTicketName.
  ///
  /// In en, this message translates to:
  /// **'Ticket'**
  String get orderTicketName;

  /// No description provided for @orderPrinterTicket.
  ///
  /// In en, this message translates to:
  /// **'{printer} ticket'**
  String orderPrinterTicket(String printer);

  /// No description provided for @orderStorno.
  ///
  /// In en, this message translates to:
  /// **'STORNO'**
  String get orderStorno;

  /// No description provided for @orderPrinterStorno.
  ///
  /// In en, this message translates to:
  /// **'{printer} STORNO'**
  String orderPrinterStorno(String printer);

  /// No description provided for @orderReprintName.
  ///
  /// In en, this message translates to:
  /// **'Reprint'**
  String get orderReprintName;

  /// No description provided for @orderPrinterReprint.
  ///
  /// In en, this message translates to:
  /// **'{printer} reprint'**
  String orderPrinterReprint(String printer);

  /// No description provided for @orderTicketReprinted.
  ///
  /// In en, this message translates to:
  /// **'reprinted'**
  String get orderTicketReprinted;

  /// No description provided for @orderTicketFoundPrinted.
  ///
  /// In en, this message translates to:
  /// **'found printed'**
  String get orderTicketFoundPrinted;

  /// No description provided for @orderTicketWaiting.
  ///
  /// In en, this message translates to:
  /// **'Waiting: {reason}'**
  String orderTicketWaiting(String reason);

  /// No description provided for @orderTicketPrinting.
  ///
  /// In en, this message translates to:
  /// **'Printing…'**
  String get orderTicketPrinting;

  /// No description provided for @orderTicketPrinted.
  ///
  /// In en, this message translates to:
  /// **'Printed'**
  String get orderTicketPrinted;

  /// No description provided for @orderTicketUnclearStatus.
  ///
  /// In en, this message translates to:
  /// **'Unclear: {error}'**
  String orderTicketUnclearStatus(String error);

  /// No description provided for @orderTicketFailedStatus.
  ///
  /// In en, this message translates to:
  /// **'Failed: {error}'**
  String orderTicketFailedStatus(String error);

  /// No description provided for @historySelectTime.
  ///
  /// In en, this message translates to:
  /// **'Select time'**
  String get historySelectTime;

  /// No description provided for @historyUseSelectedTime.
  ///
  /// In en, this message translates to:
  /// **'Use selected time'**
  String get historyUseSelectedTime;

  /// No description provided for @historyDownloaded.
  ///
  /// In en, this message translates to:
  /// **'Downloaded {file}'**
  String historyDownloaded(String file);

  /// No description provided for @historyPreviousDay.
  ///
  /// In en, this message translates to:
  /// **'Previous day'**
  String get historyPreviousDay;

  /// No description provided for @historyNextDay.
  ///
  /// In en, this message translates to:
  /// **'Next day'**
  String get historyNextDay;

  /// No description provided for @historyToday.
  ///
  /// In en, this message translates to:
  /// **'Today'**
  String get historyToday;

  /// No description provided for @historyExportCsv.
  ///
  /// In en, this message translates to:
  /// **'Export as CSV'**
  String get historyExportCsv;

  /// No description provided for @historySelectTable.
  ///
  /// In en, this message translates to:
  /// **'Select table'**
  String get historySelectTable;

  /// No description provided for @historyTime.
  ///
  /// In en, this message translates to:
  /// **'Time'**
  String get historyTime;

  /// No description provided for @historyAmount.
  ///
  /// In en, this message translates to:
  /// **'Amount ({currency})'**
  String historyAmount(String currency);

  /// No description provided for @historyClearFilters.
  ///
  /// In en, this message translates to:
  /// **'Clear filters'**
  String get historyClearFilters;

  /// No description provided for @historyEmpty.
  ///
  /// In en, this message translates to:
  /// **'No orders sent on this day.'**
  String get historyEmpty;

  /// No description provided for @historyNoMatch.
  ///
  /// In en, this message translates to:
  /// **'No orders match the filters.'**
  String get historyNoMatch;

  /// No description provided for @historyNoTables.
  ///
  /// In en, this message translates to:
  /// **'No active tables.'**
  String get historyNoTables;

  /// No description provided for @historyTicketFailed.
  ///
  /// In en, this message translates to:
  /// **'Ticket failed: {error}'**
  String historyTicketFailed(String error);

  /// No description provided for @historyTicketUnclear.
  ///
  /// In en, this message translates to:
  /// **'Ticket unclear: {error}'**
  String historyTicketUnclear(String error);

  /// No description provided for @historyTicketWaiting.
  ///
  /// In en, this message translates to:
  /// **'Ticket waiting: {error}'**
  String historyTicketWaiting(String error);

  /// No description provided for @historyNotInvoiced.
  ///
  /// In en, this message translates to:
  /// **'not invoiced'**
  String get historyNotInvoiced;

  /// No description provided for @historyTicketFailedShort.
  ///
  /// In en, this message translates to:
  /// **'Ticket failed'**
  String get historyTicketFailedShort;

  /// No description provided for @historyTicketUnclearShort.
  ///
  /// In en, this message translates to:
  /// **'Ticket unclear'**
  String get historyTicketUnclearShort;

  /// No description provided for @historyPrinting.
  ///
  /// In en, this message translates to:
  /// **'Printing'**
  String get historyPrinting;

  /// No description provided for @tablePickerAll.
  ///
  /// In en, this message translates to:
  /// **'All'**
  String get tablePickerAll;

  /// No description provided for @tablePickerFavorite.
  ///
  /// In en, this message translates to:
  /// **'Favorite group'**
  String get tablePickerFavorite;

  /// No description provided for @tablePickerMakeFavorite.
  ///
  /// In en, this message translates to:
  /// **'Make this group my favorite'**
  String get tablePickerMakeFavorite;

  /// No description provided for @menuEmpty.
  ///
  /// In en, this message translates to:
  /// **'The menu is empty.'**
  String get menuEmpty;

  /// No description provided for @menuAll.
  ///
  /// In en, this message translates to:
  /// **'All'**
  String get menuAll;

  /// No description provided for @menuProductsPerRow.
  ///
  /// In en, this message translates to:
  /// **'Products per row'**
  String get menuProductsPerRow;

  /// No description provided for @menuAuto.
  ///
  /// In en, this message translates to:
  /// **'Auto'**
  String get menuAuto;

  /// No description provided for @menuDuration.
  ///
  /// In en, this message translates to:
  /// **'{minutes} min'**
  String menuDuration(String minutes);

  /// No description provided for @customerTitle.
  ///
  /// In en, this message translates to:
  /// **'Customer'**
  String get customerTitle;

  /// No description provided for @customerSearchHint.
  ///
  /// In en, this message translates to:
  /// **'Name, number, phone, or email'**
  String get customerSearchHint;

  /// No description provided for @customerNoneFound.
  ///
  /// In en, this message translates to:
  /// **'No customers found.'**
  String get customerNoneFound;

  /// No description provided for @customerNumberShort.
  ///
  /// In en, this message translates to:
  /// **'No. {number}'**
  String customerNumberShort(String number);

  /// No description provided for @customerNew.
  ///
  /// In en, this message translates to:
  /// **'New customer'**
  String get customerNew;

  /// No description provided for @customerFirstName.
  ///
  /// In en, this message translates to:
  /// **'First name'**
  String get customerFirstName;

  /// No description provided for @customerLastName.
  ///
  /// In en, this message translates to:
  /// **'Last name'**
  String get customerLastName;

  /// No description provided for @customerPhone.
  ///
  /// In en, this message translates to:
  /// **'Phone'**
  String get customerPhone;

  /// No description provided for @customerEmail.
  ///
  /// In en, this message translates to:
  /// **'Email'**
  String get customerEmail;

  /// No description provided for @customerStreet.
  ///
  /// In en, this message translates to:
  /// **'Street'**
  String get customerStreet;

  /// No description provided for @customerPostalCode.
  ///
  /// In en, this message translates to:
  /// **'Postal code'**
  String get customerPostalCode;

  /// No description provided for @customerCity.
  ///
  /// In en, this message translates to:
  /// **'City'**
  String get customerCity;

  /// No description provided for @customerNote.
  ///
  /// In en, this message translates to:
  /// **'Note'**
  String get customerNote;

  /// No description provided for @customerNameRequired.
  ///
  /// In en, this message translates to:
  /// **'First name or last name is required'**
  String get customerNameRequired;

  /// No description provided for @customerEditTitle.
  ///
  /// In en, this message translates to:
  /// **'Edit {name}'**
  String customerEditTitle(String name);

  /// No description provided for @customerDuplicateTitle.
  ///
  /// In en, this message translates to:
  /// **'This customer may already exist'**
  String get customerDuplicateTitle;

  /// No description provided for @customerDuplicateHint.
  ///
  /// In en, this message translates to:
  /// **'Tap a customer to use it, or create a new one anyway.'**
  String get customerDuplicateHint;

  /// No description provided for @customerCreateAnyway.
  ///
  /// In en, this message translates to:
  /// **'Create new anyway'**
  String get customerCreateAnyway;

  /// No description provided for @customerShowInactive.
  ///
  /// In en, this message translates to:
  /// **'Show inactive customers'**
  String get customerShowInactive;

  /// No description provided for @customerInactive.
  ///
  /// In en, this message translates to:
  /// **'inactive'**
  String get customerInactive;

  /// No description provided for @customerDeleteTitle.
  ///
  /// In en, this message translates to:
  /// **'Delete {name}?'**
  String customerDeleteTitle(String name);

  /// No description provided for @customerDeleteText.
  ///
  /// In en, this message translates to:
  /// **'A customer without orders is removed. A customer with orders is anonymized: name and contact details are removed, issued invoices keep their copy for the retention period.'**
  String get customerDeleteText;

  /// No description provided for @customerAnonymized.
  ///
  /// In en, this message translates to:
  /// **'Customer anonymized'**
  String get customerAnonymized;

  /// No description provided for @customerSaved.
  ///
  /// In en, this message translates to:
  /// **'Saved {name}'**
  String customerSaved(String name);

  /// No description provided for @customerDeactivate.
  ///
  /// In en, this message translates to:
  /// **'Deactivate'**
  String get customerDeactivate;

  /// No description provided for @customerReactivate.
  ///
  /// In en, this message translates to:
  /// **'Reactivate'**
  String get customerReactivate;

  /// No description provided for @customerExport.
  ///
  /// In en, this message translates to:
  /// **'Export data'**
  String get customerExport;

  /// No description provided for @customerNumberLine.
  ///
  /// In en, this message translates to:
  /// **'Customer no. {number}'**
  String customerNumberLine(String number);

  /// No description provided for @customerInvoices.
  ///
  /// In en, this message translates to:
  /// **'Invoices'**
  String get customerInvoices;

  /// No description provided for @customerRevenue.
  ///
  /// In en, this message translates to:
  /// **'Revenue {currency} {amount}'**
  String customerRevenue(String currency, String amount);

  /// No description provided for @customerNoInvoices.
  ///
  /// In en, this message translates to:
  /// **'No invoices yet.'**
  String get customerNoInvoices;

  /// No description provided for @invoiceStatusOpen.
  ///
  /// In en, this message translates to:
  /// **'open'**
  String get invoiceStatusOpen;

  /// No description provided for @invoiceStatusPaid.
  ///
  /// In en, this message translates to:
  /// **'paid'**
  String get invoiceStatusPaid;

  /// No description provided for @invoiceStatusCancelled.
  ///
  /// In en, this message translates to:
  /// **'cancelled'**
  String get invoiceStatusCancelled;

  /// No description provided for @invoicesFilterAll.
  ///
  /// In en, this message translates to:
  /// **'all'**
  String get invoicesFilterAll;

  /// No description provided for @invoicesPrevMonth.
  ///
  /// In en, this message translates to:
  /// **'Previous month'**
  String get invoicesPrevMonth;

  /// No description provided for @invoicesNextMonth.
  ///
  /// In en, this message translates to:
  /// **'Next month'**
  String get invoicesNextMonth;

  /// No description provided for @invoicesSearchHint.
  ///
  /// In en, this message translates to:
  /// **'Number or customer'**
  String get invoicesSearchHint;

  /// No description provided for @invoicesEmpty.
  ///
  /// In en, this message translates to:
  /// **'No invoices.'**
  String get invoicesEmpty;

  /// No description provided for @invoiceMonthJanuary.
  ///
  /// In en, this message translates to:
  /// **'January'**
  String get invoiceMonthJanuary;

  /// No description provided for @invoiceMonthFebruary.
  ///
  /// In en, this message translates to:
  /// **'February'**
  String get invoiceMonthFebruary;

  /// No description provided for @invoiceMonthMarch.
  ///
  /// In en, this message translates to:
  /// **'March'**
  String get invoiceMonthMarch;

  /// No description provided for @invoiceMonthApril.
  ///
  /// In en, this message translates to:
  /// **'April'**
  String get invoiceMonthApril;

  /// No description provided for @invoiceMonthMay.
  ///
  /// In en, this message translates to:
  /// **'May'**
  String get invoiceMonthMay;

  /// No description provided for @invoiceMonthJune.
  ///
  /// In en, this message translates to:
  /// **'June'**
  String get invoiceMonthJune;

  /// No description provided for @invoiceMonthJuly.
  ///
  /// In en, this message translates to:
  /// **'July'**
  String get invoiceMonthJuly;

  /// No description provided for @invoiceMonthAugust.
  ///
  /// In en, this message translates to:
  /// **'August'**
  String get invoiceMonthAugust;

  /// No description provided for @invoiceMonthSeptember.
  ///
  /// In en, this message translates to:
  /// **'September'**
  String get invoiceMonthSeptember;

  /// No description provided for @invoiceMonthOctober.
  ///
  /// In en, this message translates to:
  /// **'October'**
  String get invoiceMonthOctober;

  /// No description provided for @invoiceMonthNovember.
  ///
  /// In en, this message translates to:
  /// **'November'**
  String get invoiceMonthNovember;

  /// No description provided for @invoiceMonthDecember.
  ///
  /// In en, this message translates to:
  /// **'December'**
  String get invoiceMonthDecember;

  /// No description provided for @invoiceReason.
  ///
  /// In en, this message translates to:
  /// **'Reason'**
  String get invoiceReason;

  /// No description provided for @invoiceMarkedPaid.
  ///
  /// In en, this message translates to:
  /// **'Marked as paid'**
  String get invoiceMarkedPaid;

  /// No description provided for @invoiceCancelTitle.
  ///
  /// In en, this message translates to:
  /// **'Cancel invoice {number}?'**
  String invoiceCancelTitle(String number);

  /// No description provided for @invoiceCancelAction.
  ///
  /// In en, this message translates to:
  /// **'Cancel invoice'**
  String get invoiceCancelAction;

  /// No description provided for @invoiceCancelled.
  ///
  /// In en, this message translates to:
  /// **'Invoice cancelled'**
  String get invoiceCancelled;

  /// No description provided for @invoiceUndoTitle.
  ///
  /// In en, this message translates to:
  /// **'Set {number} back to open?'**
  String invoiceUndoTitle(String number);

  /// No description provided for @invoiceUndoPayment.
  ///
  /// In en, this message translates to:
  /// **'Undo payment'**
  String get invoiceUndoPayment;

  /// No description provided for @invoicePaymentRemoved.
  ///
  /// In en, this message translates to:
  /// **'Payment removed'**
  String get invoicePaymentRemoved;

  /// No description provided for @invoiceTitle.
  ///
  /// In en, this message translates to:
  /// **'Invoice'**
  String get invoiceTitle;

  /// No description provided for @invoiceTitleNumber.
  ///
  /// In en, this message translates to:
  /// **'Invoice {number}'**
  String invoiceTitleNumber(String number);

  /// No description provided for @invoiceCancelledBy.
  ///
  /// In en, this message translates to:
  /// **'Cancelled by {name}: {reason}'**
  String invoiceCancelledBy(String name, String reason);

  /// No description provided for @invoiceCancelledReason.
  ///
  /// In en, this message translates to:
  /// **'Cancelled: {reason}'**
  String invoiceCancelledReason(String reason);

  /// No description provided for @invoiceTotal.
  ///
  /// In en, this message translates to:
  /// **'Total {currency}'**
  String invoiceTotal(String currency);

  /// No description provided for @invoiceVatNumber.
  ///
  /// In en, this message translates to:
  /// **'VAT no. {uid}'**
  String invoiceVatNumber(String uid);

  /// No description provided for @invoiceVatRow.
  ///
  /// In en, this message translates to:
  /// **'VAT {rate} %: {vat} (net {net})'**
  String invoiceVatRow(String rate, String vat, String net);

  /// No description provided for @invoicePaidOn.
  ///
  /// In en, this message translates to:
  /// **'Paid on {date} by {method} (recorded by {user})'**
  String invoicePaidOn(String date, String method, String user);

  /// No description provided for @invoiceRemovedPayment.
  ///
  /// In en, this message translates to:
  /// **'Removed payment: {method}, {date} – {reason} ({user})'**
  String invoiceRemovedPayment(
    String method,
    String date,
    String reason,
    String user,
  );

  /// No description provided for @invoiceNoReceipt.
  ///
  /// In en, this message translates to:
  /// **'No receipt printed: no printer has receipts switched on'**
  String get invoiceNoReceipt;

  /// No description provided for @invoiceCopySent.
  ///
  /// In en, this message translates to:
  /// **'Copy sent to the receipt printer'**
  String get invoiceCopySent;

  /// No description provided for @invoiceSaved.
  ///
  /// In en, this message translates to:
  /// **'Saved {name}'**
  String invoiceSaved(String name);

  /// No description provided for @invoicePrintCopy.
  ///
  /// In en, this message translates to:
  /// **'Print copy'**
  String get invoicePrintCopy;

  /// No description provided for @invoiceDownloadPdf.
  ///
  /// In en, this message translates to:
  /// **'Download PDF'**
  String get invoiceDownloadPdf;

  /// No description provided for @invoiceMarkPaid.
  ///
  /// In en, this message translates to:
  /// **'Mark as paid'**
  String get invoiceMarkPaid;

  /// No description provided for @paymentCash.
  ///
  /// In en, this message translates to:
  /// **'Cash'**
  String get paymentCash;

  /// No description provided for @paymentCard.
  ///
  /// In en, this message translates to:
  /// **'Card'**
  String get paymentCard;

  /// No description provided for @paymentTwint.
  ///
  /// In en, this message translates to:
  /// **'TWINT'**
  String get paymentTwint;

  /// No description provided for @paymentBankTransfer.
  ///
  /// In en, this message translates to:
  /// **'Bank transfer'**
  String get paymentBankTransfer;

  /// No description provided for @invoiceWithoutCustomer.
  ///
  /// In en, this message translates to:
  /// **'Ohne Kunde'**
  String get invoiceWithoutCustomer;

  /// No description provided for @invoiceReceiptPrinted.
  ///
  /// In en, this message translates to:
  /// **'Receipt printed'**
  String get invoiceReceiptPrinted;

  /// No description provided for @invoiceReceiptWaiting.
  ///
  /// In en, this message translates to:
  /// **'Receipt waiting'**
  String get invoiceReceiptWaiting;

  /// No description provided for @invoiceReceiptWaitingReason.
  ///
  /// In en, this message translates to:
  /// **'Receipt waiting: {reason}'**
  String invoiceReceiptWaitingReason(String reason);

  /// No description provided for @invoiceReceiptPrinting.
  ///
  /// In en, this message translates to:
  /// **'Receipt printing'**
  String get invoiceReceiptPrinting;

  /// No description provided for @invoiceReceiptUnclear.
  ///
  /// In en, this message translates to:
  /// **'Receipt unclear: check the receipt and print a copy if needed'**
  String get invoiceReceiptUnclear;

  /// No description provided for @invoiceReceiptFailed.
  ///
  /// In en, this message translates to:
  /// **'Receipt failed: {error}'**
  String invoiceReceiptFailed(String error);

  /// No description provided for @invoiceReceiptUnknownError.
  ///
  /// In en, this message translates to:
  /// **'unknown error'**
  String get invoiceReceiptUnknownError;

  /// No description provided for @invoiceReceiptOnPrinter.
  ///
  /// In en, this message translates to:
  /// **'{printer}: {status}'**
  String invoiceReceiptOnPrinter(String printer, String status);

  /// No description provided for @adminMenuAddCategory.
  ///
  /// In en, this message translates to:
  /// **'Add category'**
  String get adminMenuAddCategory;

  /// No description provided for @adminMenuRenameCategory.
  ///
  /// In en, this message translates to:
  /// **'Rename category'**
  String get adminMenuRenameCategory;

  /// No description provided for @adminMenuDeleteItemTitle.
  ///
  /// In en, this message translates to:
  /// **'Delete {name}?'**
  String adminMenuDeleteItemTitle(String name);

  /// No description provided for @adminMenuDeleteItemText.
  ///
  /// In en, this message translates to:
  /// **'{items, select, other{The {item} is removed for good. This is only possible if it was never ordered.}}'**
  String adminMenuDeleteItemText(String item, String items);

  /// No description provided for @adminMenuAddItem.
  ///
  /// In en, this message translates to:
  /// **'{items, select, other{Add {item}}}'**
  String adminMenuAddItem(String item, String items);

  /// No description provided for @adminMenuInactiveHint.
  ///
  /// In en, this message translates to:
  /// **'{items, select, other{Inactive {itemsLower} are not offered when taking orders}}'**
  String adminMenuInactiveHint(String itemsLower, String items);

  /// No description provided for @adminMenuCategories.
  ///
  /// In en, this message translates to:
  /// **'Categories'**
  String get adminMenuCategories;

  /// No description provided for @adminMenuRename.
  ///
  /// In en, this message translates to:
  /// **'Rename'**
  String get adminMenuRename;

  /// No description provided for @adminMenuStart.
  ///
  /// In en, this message translates to:
  /// **'Add a category to start.'**
  String get adminMenuStart;

  /// No description provided for @adminMenuCategoryEmpty.
  ///
  /// In en, this message translates to:
  /// **'No items in this category yet.'**
  String get adminMenuCategoryEmpty;

  /// No description provided for @adminMenuInactive.
  ///
  /// In en, this message translates to:
  /// **'inactive'**
  String get adminMenuInactive;

  /// No description provided for @adminMenuCannotDelete.
  ///
  /// In en, this message translates to:
  /// **'Cannot delete {name}'**
  String adminMenuCannotDelete(String name);

  /// No description provided for @adminMenuDeactivateInstead.
  ///
  /// In en, this message translates to:
  /// **'Deactivate instead'**
  String get adminMenuDeactivateInstead;

  /// No description provided for @adminMenuName.
  ///
  /// In en, this message translates to:
  /// **'Name'**
  String get adminMenuName;

  /// No description provided for @adminMenuReplaceImage.
  ///
  /// In en, this message translates to:
  /// **'Replace image'**
  String get adminMenuReplaceImage;

  /// No description provided for @adminMenuChooseImage.
  ///
  /// In en, this message translates to:
  /// **'Choose image'**
  String get adminMenuChooseImage;

  /// No description provided for @adminMenuRemoveImage.
  ///
  /// In en, this message translates to:
  /// **'Remove image'**
  String get adminMenuRemoveImage;

  /// No description provided for @adminMenuImageFormats.
  ///
  /// In en, this message translates to:
  /// **'JPEG, PNG or WebP, max. 5 MB'**
  String get adminMenuImageFormats;

  /// No description provided for @adminMenuTileColour.
  ///
  /// In en, this message translates to:
  /// **'Tile colour without image'**
  String get adminMenuTileColour;

  /// No description provided for @adminMenuEditItem.
  ///
  /// In en, this message translates to:
  /// **'Edit {name}'**
  String adminMenuEditItem(String name);

  /// No description provided for @adminMenuPrice.
  ///
  /// In en, this message translates to:
  /// **'Price'**
  String get adminMenuPrice;

  /// No description provided for @adminMenuDuration.
  ///
  /// In en, this message translates to:
  /// **'Duration (optional)'**
  String get adminMenuDuration;

  /// No description provided for @adminMenuMinutes.
  ///
  /// In en, this message translates to:
  /// **'min'**
  String get adminMenuMinutes;

  /// No description provided for @adminMenuVatRate.
  ///
  /// In en, this message translates to:
  /// **'VAT rate'**
  String get adminMenuVatRate;

  /// No description provided for @adminMenuCategory.
  ///
  /// In en, this message translates to:
  /// **'Category'**
  String get adminMenuCategory;

  /// No description provided for @adminMenuDescription.
  ///
  /// In en, this message translates to:
  /// **'Short description (optional)'**
  String get adminMenuDescription;

  /// No description provided for @adminMenuActive.
  ///
  /// In en, this message translates to:
  /// **'Active'**
  String get adminMenuActive;

  /// No description provided for @adminMenuColourAutomatic.
  ///
  /// In en, this message translates to:
  /// **'Automatic'**
  String get adminMenuColourAutomatic;

  /// No description provided for @adminMenuColourNumber.
  ///
  /// In en, this message translates to:
  /// **'Colour {number}'**
  String adminMenuColourNumber(int number);

  /// No description provided for @staffPinWasReset.
  ///
  /// In en, this message translates to:
  /// **'PIN for {name} was reset'**
  String staffPinWasReset(String name);

  /// No description provided for @staffAdd.
  ///
  /// In en, this message translates to:
  /// **'Add staff'**
  String get staffAdd;

  /// No description provided for @staffRoleInText.
  ///
  /// In en, this message translates to:
  /// **'{role, select, other{{roleLower}}}'**
  String staffRoleInText(String roleLower, String role);

  /// No description provided for @staffInactive.
  ///
  /// In en, this message translates to:
  /// **'inactive'**
  String get staffInactive;

  /// No description provided for @staffResetPin.
  ///
  /// In en, this message translates to:
  /// **'Reset PIN'**
  String get staffResetPin;

  /// No description provided for @staffEdit.
  ///
  /// In en, this message translates to:
  /// **'Edit {name}'**
  String staffEdit(String name);

  /// No description provided for @staffUsername.
  ///
  /// In en, this message translates to:
  /// **'Username'**
  String get staffUsername;

  /// No description provided for @staffDisplayName.
  ///
  /// In en, this message translates to:
  /// **'Display name'**
  String get staffDisplayName;

  /// No description provided for @staffPin.
  ///
  /// In en, this message translates to:
  /// **'PIN (4–8 digits)'**
  String get staffPin;

  /// No description provided for @staffStationPrinters.
  ///
  /// In en, this message translates to:
  /// **'Printers this station shows'**
  String get staffStationPrinters;

  /// No description provided for @staffActive.
  ///
  /// In en, this message translates to:
  /// **'Active'**
  String get staffActive;

  /// No description provided for @staffInactiveHint.
  ///
  /// In en, this message translates to:
  /// **'Inactive staff cannot log in'**
  String get staffInactiveHint;

  /// No description provided for @staffResetPinFor.
  ///
  /// In en, this message translates to:
  /// **'Reset PIN for {name}'**
  String staffResetPinFor(String name);

  /// No description provided for @staffNewPin.
  ///
  /// In en, this message translates to:
  /// **'New PIN (4–8 digits)'**
  String get staffNewPin;

  /// No description provided for @roleAdmin.
  ///
  /// In en, this message translates to:
  /// **'Admin'**
  String get roleAdmin;

  /// No description provided for @roleStation.
  ///
  /// In en, this message translates to:
  /// **'Station'**
  String get roleStation;

  /// No description provided for @adminTablesDeleteGroupTitle.
  ///
  /// In en, this message translates to:
  /// **'Delete group {name}?'**
  String adminTablesDeleteGroupTitle(String name);

  /// No description provided for @adminTablesDeleteGroupText.
  ///
  /// In en, this message translates to:
  /// **'Its tables are kept without a group.'**
  String get adminTablesDeleteGroupText;

  /// No description provided for @adminTablesDeleteTitle.
  ///
  /// In en, this message translates to:
  /// **'Delete table {number}?'**
  String adminTablesDeleteTitle(String number);

  /// No description provided for @adminTablesDeleteText.
  ///
  /// In en, this message translates to:
  /// **'Orders already sent keep their table number.'**
  String get adminTablesDeleteText;

  /// No description provided for @adminTablesDeleteCount.
  ///
  /// In en, this message translates to:
  /// **'Delete {count, plural, =1{1 table} other{{count} tables}}?'**
  String adminTablesDeleteCount(int count);

  /// No description provided for @adminTablesNoGroup.
  ///
  /// In en, this message translates to:
  /// **'No group'**
  String get adminTablesNoGroup;

  /// No description provided for @adminTablesCount.
  ///
  /// In en, this message translates to:
  /// **'{count, plural, =0{No tables} =1{1 table} other{{count} tables}}'**
  String adminTablesCount(int count);

  /// No description provided for @adminTablesMoveUp.
  ///
  /// In en, this message translates to:
  /// **'Move up'**
  String get adminTablesMoveUp;

  /// No description provided for @adminTablesMoveDown.
  ///
  /// In en, this message translates to:
  /// **'Move down'**
  String get adminTablesMoveDown;

  /// No description provided for @adminTablesDeleteGroup.
  ///
  /// In en, this message translates to:
  /// **'Delete group'**
  String get adminTablesDeleteGroup;

  /// No description provided for @adminTablesCollapse.
  ///
  /// In en, this message translates to:
  /// **'Collapse'**
  String get adminTablesCollapse;

  /// No description provided for @adminTablesExpand.
  ///
  /// In en, this message translates to:
  /// **'Expand'**
  String get adminTablesExpand;

  /// No description provided for @adminTablesCollapseAll.
  ///
  /// In en, this message translates to:
  /// **'Collapse all'**
  String get adminTablesCollapseAll;

  /// No description provided for @adminTablesExpandAll.
  ///
  /// In en, this message translates to:
  /// **'Expand all'**
  String get adminTablesExpandAll;

  /// No description provided for @adminTablesTable.
  ///
  /// In en, this message translates to:
  /// **'Table {number}'**
  String adminTablesTable(String number);

  /// No description provided for @adminTablesInactive.
  ///
  /// In en, this message translates to:
  /// **'inactive'**
  String get adminTablesInactive;

  /// No description provided for @adminTablesSelectHint.
  ///
  /// In en, this message translates to:
  /// **'Tap tables or a group to select them'**
  String get adminTablesSelectHint;

  /// No description provided for @adminTablesSelect.
  ///
  /// In en, this message translates to:
  /// **'Select'**
  String get adminTablesSelect;

  /// No description provided for @adminTablesAddGroup.
  ///
  /// In en, this message translates to:
  /// **'Add group'**
  String get adminTablesAddGroup;

  /// No description provided for @adminTablesSelected.
  ///
  /// In en, this message translates to:
  /// **'{count} selected'**
  String adminTablesSelected(int count);

  /// No description provided for @adminTablesDeleteSelected.
  ///
  /// In en, this message translates to:
  /// **'Delete {count}'**
  String adminTablesDeleteSelected(int count);

  /// No description provided for @adminTablesAdd.
  ///
  /// In en, this message translates to:
  /// **'Add table'**
  String get adminTablesAdd;

  /// No description provided for @adminTablesEmpty.
  ///
  /// In en, this message translates to:
  /// **'No tables yet. Waiters type the table by hand until you add some.'**
  String get adminTablesEmpty;

  /// No description provided for @adminTablesEdit.
  ///
  /// In en, this message translates to:
  /// **'Edit table {number}'**
  String adminTablesEdit(String number);

  /// No description provided for @adminTablesNumber.
  ///
  /// In en, this message translates to:
  /// **'Number'**
  String get adminTablesNumber;

  /// No description provided for @adminTablesNumberHelper.
  ///
  /// In en, this message translates to:
  /// **'Shown on orders and tickets'**
  String get adminTablesNumberHelper;

  /// No description provided for @adminTablesNameOptional.
  ///
  /// In en, this message translates to:
  /// **'Name (optional)'**
  String get adminTablesNameOptional;

  /// No description provided for @adminTablesNameHint.
  ///
  /// In en, this message translates to:
  /// **'e.g. Terrace window'**
  String get adminTablesNameHint;

  /// No description provided for @adminTablesGroup.
  ///
  /// In en, this message translates to:
  /// **'Group'**
  String get adminTablesGroup;

  /// No description provided for @adminTablesActive.
  ///
  /// In en, this message translates to:
  /// **'Active'**
  String get adminTablesActive;

  /// No description provided for @adminTablesInactiveHint.
  ///
  /// In en, this message translates to:
  /// **'Inactive tables are hidden from waiters'**
  String get adminTablesInactiveHint;

  /// No description provided for @adminTablesRenameGroup.
  ///
  /// In en, this message translates to:
  /// **'Rename group {name}'**
  String adminTablesRenameGroup(String name);

  /// No description provided for @adminTablesName.
  ///
  /// In en, this message translates to:
  /// **'Name'**
  String get adminTablesName;

  /// No description provided for @adminTablesGroupNameHint.
  ///
  /// In en, this message translates to:
  /// **'e.g. Row 1 or Terrace'**
  String get adminTablesGroupNameHint;

  /// No description provided for @printerNoUsbConnected.
  ///
  /// In en, this message translates to:
  /// **'No USB printer is connected to this device'**
  String get printerNoUsbConnected;

  /// No description provided for @printerWhichUsb.
  ///
  /// In en, this message translates to:
  /// **'Which USB printer?'**
  String get printerWhichUsb;

  /// No description provided for @printerPairedWithDevice.
  ///
  /// In en, this message translates to:
  /// **'{name} is paired with this device'**
  String printerPairedWithDevice(String name);

  /// No description provided for @printerUsbPrinters.
  ///
  /// In en, this message translates to:
  /// **'USB printers'**
  String get printerUsbPrinters;

  /// No description provided for @printerUsbOnThisDevice.
  ///
  /// In en, this message translates to:
  /// **'USB printer on this device'**
  String get printerUsbOnThisDevice;

  /// No description provided for @printerUsbPrintersOnThisDevice.
  ///
  /// In en, this message translates to:
  /// **'USB printers on this device'**
  String get printerUsbPrintersOnThisDevice;

  /// No description provided for @printerUsbNone.
  ///
  /// In en, this message translates to:
  /// **'No USB printer connected or allowed yet'**
  String get printerUsbNone;

  /// No description provided for @printerPairedName.
  ///
  /// In en, this message translates to:
  /// **'Paired: {name}'**
  String printerPairedName(String name);

  /// No description provided for @printerUsbKeepRunning.
  ///
  /// In en, this message translates to:
  /// **'Paired USB printers print automatically while this app is running. Keep the app in the foreground; hidden browser tabs may delay printing.'**
  String get printerUsbKeepRunning;

  /// No description provided for @printerOpenBridge.
  ///
  /// In en, this message translates to:
  /// **'Open print bridge'**
  String get printerOpenBridge;

  /// No description provided for @printerTestSent.
  ///
  /// In en, this message translates to:
  /// **'Test print sent to {name}'**
  String printerTestSent(String name);

  /// No description provided for @printerTestFailed.
  ///
  /// In en, this message translates to:
  /// **'Test print on {name} failed: {error}'**
  String printerTestFailed(String name, String error);

  /// No description provided for @printerAdd.
  ///
  /// In en, this message translates to:
  /// **'Add printer'**
  String get printerAdd;

  /// No description provided for @printerFindInNetwork.
  ///
  /// In en, this message translates to:
  /// **'Find printers in the network'**
  String get printerFindInNetwork;

  /// No description provided for @printerNeedsDevice.
  ///
  /// In en, this message translates to:
  /// **'Printing needs a device in the restaurant'**
  String get printerNeedsDevice;

  /// No description provided for @printerCloudHint.
  ///
  /// In en, this message translates to:
  /// **'This installation runs in the cloud and cannot search for network printers. USB printers paired to a running device remain available to this business and can be test-printed here.'**
  String get printerCloudHint;

  /// No description provided for @printerNotPrinted.
  ///
  /// In en, this message translates to:
  /// **'Not printed: {categories}'**
  String printerNotPrinted(String categories);

  /// No description provided for @printerNotPrintedHint.
  ///
  /// In en, this message translates to:
  /// **'No active printer prints these categories. Assign them to a printer if their tickets are needed.'**
  String get printerNotPrintedHint;

  /// No description provided for @printerInactive.
  ///
  /// In en, this message translates to:
  /// **'inactive'**
  String get printerInactive;

  /// No description provided for @printerPairedHere.
  ///
  /// In en, this message translates to:
  /// **'Paired with this device'**
  String get printerPairedHere;

  /// No description provided for @printerPairedElsewhere.
  ///
  /// In en, this message translates to:
  /// **'Paired with another device'**
  String get printerPairedElsewhere;

  /// No description provided for @printerStationNeverConnected.
  ///
  /// In en, this message translates to:
  /// **'never connected'**
  String get printerStationNeverConnected;

  /// No description provided for @printerStationLastSeen.
  ///
  /// In en, this message translates to:
  /// **'last seen {time}'**
  String printerStationLastSeen(String time);

  /// No description provided for @printerStatusLine.
  ///
  /// In en, this message translates to:
  /// **'Status: {status}'**
  String printerStatusLine(String status);

  /// No description provided for @printerStateReady.
  ///
  /// In en, this message translates to:
  /// **'ready'**
  String get printerStateReady;

  /// No description provided for @printerStateOffline.
  ///
  /// In en, this message translates to:
  /// **'offline'**
  String get printerStateOffline;

  /// No description provided for @printerStatePaperEnd.
  ///
  /// In en, this message translates to:
  /// **'paper end'**
  String get printerStatePaperEnd;

  /// No description provided for @printerStateCoverOpen.
  ///
  /// In en, this message translates to:
  /// **'cover open'**
  String get printerStateCoverOpen;

  /// No description provided for @printerStatePaperNearEnd.
  ///
  /// In en, this message translates to:
  /// **'paper near end'**
  String get printerStatePaperNearEnd;

  /// No description provided for @printerStateUnknown.
  ///
  /// In en, this message translates to:
  /// **'unknown'**
  String get printerStateUnknown;

  /// No description provided for @printerTest.
  ///
  /// In en, this message translates to:
  /// **'Test'**
  String get printerTest;

  /// No description provided for @printerPrintsTickets.
  ///
  /// In en, this message translates to:
  /// **'Tickets: {categories}'**
  String printerPrintsTickets(String categories);

  /// No description provided for @printerNoCategories.
  ///
  /// In en, this message translates to:
  /// **'no categories'**
  String get printerNoCategories;

  /// No description provided for @printerReceipts.
  ///
  /// In en, this message translates to:
  /// **'Receipts'**
  String get printerReceipts;

  /// No description provided for @printerPrintsNothing.
  ///
  /// In en, this message translates to:
  /// **'Prints nothing'**
  String get printerPrintsNothing;

  /// No description provided for @printerEdit.
  ///
  /// In en, this message translates to:
  /// **'Edit {name}'**
  String printerEdit(String name);

  /// No description provided for @printerName.
  ///
  /// In en, this message translates to:
  /// **'Name'**
  String get printerName;

  /// No description provided for @printerNameHint.
  ///
  /// In en, this message translates to:
  /// **'e.g. Kitchen'**
  String get printerNameHint;

  /// No description provided for @printerTickets.
  ///
  /// In en, this message translates to:
  /// **'Tickets'**
  String get printerTickets;

  /// No description provided for @printerTicketsHint.
  ///
  /// In en, this message translates to:
  /// **'Prints the lines of the selected categories'**
  String get printerTicketsHint;

  /// No description provided for @printerReceiptsHint.
  ///
  /// In en, this message translates to:
  /// **'Prints invoice receipts'**
  String get printerReceiptsHint;

  /// No description provided for @printerActive.
  ///
  /// In en, this message translates to:
  /// **'Active'**
  String get printerActive;

  /// No description provided for @printerConnectionValue.
  ///
  /// In en, this message translates to:
  /// **'Connection: {connection}'**
  String printerConnectionValue(String connection);

  /// No description provided for @printerConnectionFromNewerApp.
  ///
  /// In en, this message translates to:
  /// **'Set up with a newer app; it stays as it is.'**
  String get printerConnectionFromNewerApp;

  /// No description provided for @printerConnection.
  ///
  /// In en, this message translates to:
  /// **'Connection'**
  String get printerConnection;

  /// No description provided for @printerConnectionEscpos.
  ///
  /// In en, this message translates to:
  /// **'ESC/POS in the network'**
  String get printerConnectionEscpos;

  /// No description provided for @printerConnectionUsb.
  ///
  /// In en, this message translates to:
  /// **'USB on a device'**
  String get printerConnectionUsb;

  /// No description provided for @printerAddress.
  ///
  /// In en, this message translates to:
  /// **'Address'**
  String get printerAddress;

  /// No description provided for @printerAddressHint.
  ///
  /// In en, this message translates to:
  /// **'e.g. 192.168.1.50'**
  String get printerAddressHint;

  /// No description provided for @printerDeviceId.
  ///
  /// In en, this message translates to:
  /// **'ePOS device ID'**
  String get printerDeviceId;

  /// No description provided for @printerPort.
  ///
  /// In en, this message translates to:
  /// **'Port'**
  String get printerPort;

  /// No description provided for @printerUsbOnADevice.
  ///
  /// In en, this message translates to:
  /// **'USB printer on a device'**
  String get printerUsbOnADevice;

  /// No description provided for @printerUsbBridgeHint.
  ///
  /// In en, this message translates to:
  /// **'Prints while the Print bridge screen is open on that device.'**
  String get printerUsbBridgeHint;

  /// No description provided for @printerPairAgain.
  ///
  /// In en, this message translates to:
  /// **'Pair again'**
  String get printerPairAgain;

  /// No description provided for @printerPaperWidth.
  ///
  /// In en, this message translates to:
  /// **'Paper width'**
  String get printerPaperWidth;

  /// No description provided for @printerPaper80.
  ///
  /// In en, this message translates to:
  /// **'80 mm (48 characters)'**
  String get printerPaper80;

  /// No description provided for @printerPaper58.
  ///
  /// In en, this message translates to:
  /// **'58 mm (32 characters)'**
  String get printerPaper58;

  /// No description provided for @printerAddressPublic.
  ///
  /// In en, this message translates to:
  /// **'This address is not in a local network. Check for a typo, e.g. 192.1.168.x instead of 192.168.1.x.'**
  String get printerAddressPublic;

  /// No description provided for @printerAddressInUse.
  ///
  /// In en, this message translates to:
  /// **'{names} already {count, plural, =1{uses} other{use}} this address.'**
  String printerAddressInUse(String names, int count);

  /// No description provided for @printerNoCategoriesYet.
  ///
  /// In en, this message translates to:
  /// **'No categories yet. Create them in the menu first.'**
  String get printerNoCategoriesYet;

  /// No description provided for @printerDeleteTitle.
  ///
  /// In en, this message translates to:
  /// **'Delete {name}?'**
  String printerDeleteTitle(String name);

  /// No description provided for @printerDeleteText.
  ///
  /// In en, this message translates to:
  /// **'Tickets it already printed keep its name. Its categories are no longer printed unless another printer has them.'**
  String get printerDeleteText;

  /// No description provided for @printerAddedAs.
  ///
  /// In en, this message translates to:
  /// **'Added as {name}'**
  String printerAddedAs(String name);

  /// No description provided for @printerEposReady.
  ///
  /// In en, this message translates to:
  /// **'ePOS-Print ready'**
  String get printerEposReady;

  /// No description provided for @printerEscposReady.
  ///
  /// In en, this message translates to:
  /// **'ESC/POS ready (port 9100)'**
  String get printerEscposReady;

  /// No description provided for @printerEposOff.
  ///
  /// In en, this message translates to:
  /// **'Epson printer, ePOS-Print off: enable it in its web configuration, then search again'**
  String get printerEposOff;

  /// No description provided for @printerOpenSetup.
  ///
  /// In en, this message translates to:
  /// **'Open setup'**
  String get printerOpenSetup;

  /// No description provided for @printerNotAnswering.
  ///
  /// In en, this message translates to:
  /// **'Not answering'**
  String get printerNotAnswering;

  /// No description provided for @printerNotEpson.
  ///
  /// In en, this message translates to:
  /// **'Not an Epson printer'**
  String get printerNotEpson;

  /// No description provided for @printerReasonNoConnection.
  ///
  /// In en, this message translates to:
  /// **'no connection'**
  String get printerReasonNoConnection;

  /// No description provided for @printerReasonNoAnswerInTime.
  ///
  /// In en, this message translates to:
  /// **'no answer in time'**
  String get printerReasonNoAnswerInTime;

  /// No description provided for @printerReasonNotEpson.
  ///
  /// In en, this message translates to:
  /// **'not an Epson printer'**
  String get printerReasonNotEpson;

  /// No description provided for @printerNetwork.
  ///
  /// In en, this message translates to:
  /// **'Network'**
  String get printerNetwork;

  /// No description provided for @printerNetworkHint.
  ///
  /// In en, this message translates to:
  /// **'This device\'s network, e.g. 192.168.1, or one printer address'**
  String get printerNetworkHint;

  /// No description provided for @printerSearch.
  ///
  /// In en, this message translates to:
  /// **'Search'**
  String get printerSearch;

  /// No description provided for @printerSearchSlow.
  ///
  /// In en, this message translates to:
  /// **'{count} answered slowly'**
  String printerSearchSlow(int count);

  /// No description provided for @printerSearchChecked.
  ///
  /// In en, this message translates to:
  /// **'Checked {address} in {seconds} s'**
  String printerSearchChecked(String address, String seconds);

  /// No description provided for @printerSearchSearched.
  ///
  /// In en, this message translates to:
  /// **'Searched {network}.x in {seconds} s'**
  String printerSearchSearched(String network, String seconds);

  /// No description provided for @printerFindPrinters.
  ///
  /// In en, this message translates to:
  /// **'Find printers'**
  String get printerFindPrinters;

  /// No description provided for @printerSearching.
  ///
  /// In en, this message translates to:
  /// **'Searching… nothing is printed'**
  String get printerSearching;

  /// No description provided for @printerSearchEmpty.
  ///
  /// In en, this message translates to:
  /// **'No printers found in {network}.x.'**
  String printerSearchEmpty(String network);

  /// No description provided for @printerFixedIpHint.
  ///
  /// In en, this message translates to:
  /// **'Reserve a fixed IP for each printer in the router, so its address does not change.'**
  String get printerFixedIpHint;

  /// No description provided for @printerOpenTicketsDeleteTitle.
  ///
  /// In en, this message translates to:
  /// **'Delete {name}'**
  String printerOpenTicketsDeleteTitle(String name);

  /// No description provided for @printerOpenTicketsDeactivateTitle.
  ///
  /// In en, this message translates to:
  /// **'Deactivate {name}'**
  String printerOpenTicketsDeactivateTitle(String name);

  /// No description provided for @printerOpenTicketsCount.
  ///
  /// In en, this message translates to:
  /// **'{name} has {count, plural, =1{1 open ticket} other{{count} open tickets}}{unclear, plural, =0{} other{ ({unclear} unclear)}}.'**
  String printerOpenTicketsCount(String name, int count, int unclear);

  /// No description provided for @printerOpenTicketsBeforeDelete.
  ///
  /// In en, this message translates to:
  /// **'Before it is deleted, choose what happens to them.'**
  String get printerOpenTicketsBeforeDelete;

  /// No description provided for @printerOpenTicketsBeforeDeactivate.
  ///
  /// In en, this message translates to:
  /// **'An inactive printer prints nothing, so choose what happens to them.'**
  String get printerOpenTicketsBeforeDeactivate;

  /// No description provided for @printerRedirectTo.
  ///
  /// In en, this message translates to:
  /// **'Redirect to'**
  String get printerRedirectTo;

  /// No description provided for @printerRedirectHint.
  ///
  /// In en, this message translates to:
  /// **'Redirect: waiting tickets print there with its name and next numbers. Unclear tickets move there without printing; its stations ask whether they were printed.'**
  String get printerRedirectHint;

  /// No description provided for @printerOnlyDiscard.
  ///
  /// In en, this message translates to:
  /// **'No other printer is active, so the tickets can only be discarded.'**
  String get printerOnlyDiscard;

  /// No description provided for @printerDiscardHintDelete.
  ///
  /// In en, this message translates to:
  /// **'Discard: waiting tickets are marked failed with \"printer was deleted\".'**
  String get printerDiscardHintDelete;

  /// No description provided for @printerDiscardHintDeactivate.
  ///
  /// In en, this message translates to:
  /// **'Discard: waiting tickets are marked failed with \"no active printer\". Unclear tickets stay with {name}.'**
  String printerDiscardHintDeactivate(String name);

  /// No description provided for @printerUnclearCannotDiscard.
  ///
  /// In en, this message translates to:
  /// **'Unclear tickets cannot be discarded: choose a target printer, or resolve them at the station first.'**
  String get printerUnclearCannotDiscard;

  /// No description provided for @printerDiscard.
  ///
  /// In en, this message translates to:
  /// **'Discard'**
  String get printerDiscard;

  /// No description provided for @printerRedirect.
  ///
  /// In en, this message translates to:
  /// **'Redirect'**
  String get printerRedirect;

  /// No description provided for @featureTables.
  ///
  /// In en, this message translates to:
  /// **'Tables'**
  String get featureTables;

  /// No description provided for @featureStations.
  ///
  /// In en, this message translates to:
  /// **'Stations'**
  String get featureStations;

  /// No description provided for @featureCustomers.
  ///
  /// In en, this message translates to:
  /// **'Customers'**
  String get featureCustomers;

  /// No description provided for @featureInvoices.
  ///
  /// In en, this message translates to:
  /// **'Invoices'**
  String get featureInvoices;

  /// No description provided for @featureSalesReport.
  ///
  /// In en, this message translates to:
  /// **'Sales report'**
  String get featureSalesReport;

  /// No description provided for @featureInventory.
  ///
  /// In en, this message translates to:
  /// **'Inventory'**
  String get featureInventory;

  /// No description provided for @featureHelpTables.
  ///
  /// In en, this message translates to:
  /// **'Orders belong to a table; table administration'**
  String get featureHelpTables;

  /// No description provided for @featureHelpStations.
  ///
  /// In en, this message translates to:
  /// **'Station accounts with their ticket view'**
  String get featureHelpStations;

  /// No description provided for @featureHelpCustomers.
  ///
  /// In en, this message translates to:
  /// **'Customer records; orders can have a customer'**
  String get featureHelpCustomers;

  /// No description provided for @featureHelpInvoices.
  ///
  /// In en, this message translates to:
  /// **'Invoices, receipts, and PDFs, with or without customer'**
  String get featureHelpInvoices;

  /// No description provided for @featureHelpSalesReport.
  ///
  /// In en, this message translates to:
  /// **'Monthly sales report and Excel export'**
  String get featureHelpSalesReport;

  /// No description provided for @featureHelpInventory.
  ///
  /// In en, this message translates to:
  /// **'Stock per item, sold-out items, goods receipts, and stock counts'**
  String get featureHelpInventory;

  /// No description provided for @featureNeeds.
  ///
  /// In en, this message translates to:
  /// **'Needs {feature}'**
  String featureNeeds(String feature);

  /// No description provided for @featureSwitchOffFirst.
  ///
  /// In en, this message translates to:
  /// **'Switch off {feature} first'**
  String featureSwitchOffFirst(String feature);

  /// No description provided for @featureSwitchOffTitle.
  ///
  /// In en, this message translates to:
  /// **'Switch off {feature}?'**
  String featureSwitchOffTitle(String feature);

  /// No description provided for @featureSwitchOffMessage.
  ///
  /// In en, this message translates to:
  /// **'Its functions are hidden on all devices, but all data is kept. You can switch it on again at any time.'**
  String get featureSwitchOffMessage;

  /// No description provided for @featureSwitchOffAction.
  ///
  /// In en, this message translates to:
  /// **'Switch off'**
  String get featureSwitchOffAction;

  /// No description provided for @templateEvent.
  ///
  /// In en, this message translates to:
  /// **'Event'**
  String get templateEvent;

  /// No description provided for @templateRestaurant.
  ///
  /// In en, this message translates to:
  /// **'Restaurant'**
  String get templateRestaurant;

  /// No description provided for @templateSalon.
  ///
  /// In en, this message translates to:
  /// **'Salon'**
  String get templateSalon;

  /// No description provided for @templateCounter.
  ///
  /// In en, this message translates to:
  /// **'Counter sales'**
  String get templateCounter;

  /// No description provided for @templateCustom.
  ///
  /// In en, this message translates to:
  /// **'Custom'**
  String get templateCustom;

  /// No description provided for @templateApplyTitle.
  ///
  /// In en, this message translates to:
  /// **'Apply the template {template}?'**
  String templateApplyTitle(String template);

  /// No description provided for @templateApplyMessage.
  ///
  /// In en, this message translates to:
  /// **'Sets the features and terms of this template. Data such as orders, invoices, and customers stays unchanged. All devices show the new functions after their next refresh.'**
  String get templateApplyMessage;

  /// No description provided for @templateApplyAction.
  ///
  /// In en, this message translates to:
  /// **'Apply'**
  String get templateApplyAction;

  /// No description provided for @languageTitle.
  ///
  /// In en, this message translates to:
  /// **'Language'**
  String get languageTitle;

  /// No description provided for @languageHelp.
  ///
  /// In en, this message translates to:
  /// **'The language of the apps, receipts, and invoices of this business. Applies after saving.'**
  String get languageHelp;

  /// No description provided for @languageReadOnlyHelp.
  ///
  /// In en, this message translates to:
  /// **'Only an admin can change the language.'**
  String get languageReadOnlyHelp;

  /// No description provided for @settingsLoggedInAs.
  ///
  /// In en, this message translates to:
  /// **'Logged in as {name}'**
  String settingsLoggedInAs(String name);

  /// No description provided for @settingsFieldBusinessName.
  ///
  /// In en, this message translates to:
  /// **'Business name'**
  String get settingsFieldBusinessName;

  /// No description provided for @settingsFieldStreet.
  ///
  /// In en, this message translates to:
  /// **'Street'**
  String get settingsFieldStreet;

  /// No description provided for @settingsFieldPostalCode.
  ///
  /// In en, this message translates to:
  /// **'Postal code'**
  String get settingsFieldPostalCode;

  /// No description provided for @settingsFieldCity.
  ///
  /// In en, this message translates to:
  /// **'City'**
  String get settingsFieldCity;

  /// No description provided for @settingsFieldPhone.
  ///
  /// In en, this message translates to:
  /// **'Phone'**
  String get settingsFieldPhone;

  /// No description provided for @settingsFieldEmail.
  ///
  /// In en, this message translates to:
  /// **'Email'**
  String get settingsFieldEmail;

  /// No description provided for @settingsFieldWebsite.
  ///
  /// In en, this message translates to:
  /// **'Website'**
  String get settingsFieldWebsite;

  /// No description provided for @settingsFieldIban.
  ///
  /// In en, this message translates to:
  /// **'IBAN'**
  String get settingsFieldIban;

  /// No description provided for @settingsFieldAccountHolder.
  ///
  /// In en, this message translates to:
  /// **'Account holder'**
  String get settingsFieldAccountHolder;

  /// No description provided for @settingsFieldVatUid.
  ///
  /// In en, this message translates to:
  /// **'VAT number (UID)'**
  String get settingsFieldVatUid;

  /// No description provided for @settingsSaved.
  ///
  /// In en, this message translates to:
  /// **'Settings saved'**
  String get settingsSaved;

  /// No description provided for @settingsLogoTitle.
  ///
  /// In en, this message translates to:
  /// **'Logo'**
  String get settingsLogoTitle;

  /// No description provided for @settingsLogoHelp.
  ///
  /// In en, this message translates to:
  /// **'PNG, JPEG, or WebP, at most 5 MB. Shown on the A4 invoice PDF for invoices issued from now on. On paper it prints in black and white; a black-and-white version prints best.'**
  String get settingsLogoHelp;

  /// No description provided for @settingsLogoUpload.
  ///
  /// In en, this message translates to:
  /// **'Upload logo'**
  String get settingsLogoUpload;

  /// No description provided for @settingsLogoReplace.
  ///
  /// In en, this message translates to:
  /// **'Replace'**
  String get settingsLogoReplace;

  /// No description provided for @settingsLogoRemove.
  ///
  /// In en, this message translates to:
  /// **'Remove'**
  String get settingsLogoRemove;

  /// No description provided for @settingsLogoOnTickets.
  ///
  /// In en, this message translates to:
  /// **'Logo on tickets'**
  String get settingsLogoOnTickets;

  /// No description provided for @settingsLogoOnTicketsHelp.
  ///
  /// In en, this message translates to:
  /// **'Kitchen, bar, and STORNO tickets print the logo below the ticket number. Check it with a test print.'**
  String get settingsLogoOnTicketsHelp;

  /// No description provided for @settingsLogoOnReceipts.
  ///
  /// In en, this message translates to:
  /// **'Logo on receipts'**
  String get settingsLogoOnReceipts;

  /// No description provided for @settingsLogoOnReceiptsHelp.
  ///
  /// In en, this message translates to:
  /// **'Invoice receipts print the logo above the business name.'**
  String get settingsLogoOnReceiptsHelp;

  /// No description provided for @settingsTermsSaved.
  ///
  /// In en, this message translates to:
  /// **'Terms saved'**
  String get settingsTermsSaved;

  /// No description provided for @settingsTemplateTitle.
  ///
  /// In en, this message translates to:
  /// **'Business template'**
  String get settingsTemplateTitle;

  /// No description provided for @settingsTemplateCurrent.
  ///
  /// In en, this message translates to:
  /// **'Current: {template}. A template sets features and terms; you can adjust both afterwards.'**
  String settingsTemplateCurrent(String template);

  /// No description provided for @settingsFeaturesTitle.
  ///
  /// In en, this message translates to:
  /// **'Features'**
  String get settingsFeaturesTitle;

  /// No description provided for @settingsTermsTitle.
  ///
  /// In en, this message translates to:
  /// **'Terms'**
  String get settingsTermsTitle;

  /// No description provided for @settingsTermsHelp.
  ///
  /// In en, this message translates to:
  /// **'How the apps name these things. Stored roles do not change.'**
  String get settingsTermsHelp;

  /// No description provided for @settingsTermWaiter.
  ///
  /// In en, this message translates to:
  /// **'Waiter role'**
  String get settingsTermWaiter;

  /// No description provided for @settingsTermItems.
  ///
  /// In en, this message translates to:
  /// **'Menu items'**
  String get settingsTermItems;

  /// No description provided for @settingsTermSend.
  ///
  /// In en, this message translates to:
  /// **'Sending an order'**
  String get settingsTermSend;

  /// No description provided for @settingsTermsSave.
  ///
  /// In en, this message translates to:
  /// **'Save terms'**
  String get settingsTermsSave;

  /// No description provided for @settingsCurrencyTitle.
  ///
  /// In en, this message translates to:
  /// **'Currency'**
  String get settingsCurrencyTitle;

  /// No description provided for @settingsCurrencyHelp.
  ///
  /// In en, this message translates to:
  /// **'Used throughout the app, invoices, receipts, and reports. Amounts use two decimal places; no currency conversion is performed.'**
  String get settingsCurrencyHelp;

  /// No description provided for @settingsCurrencyLocked.
  ///
  /// In en, this message translates to:
  /// **'Locked after the first order is sent to protect existing orders and invoices.'**
  String get settingsCurrencyLocked;

  /// No description provided for @settingsCurrencyChoose.
  ///
  /// In en, this message translates to:
  /// **'Choose currency'**
  String get settingsCurrencyChoose;

  /// No description provided for @settingsCurrencySearch.
  ///
  /// In en, this message translates to:
  /// **'Search currencies'**
  String get settingsCurrencySearch;

  /// No description provided for @settingsCurrencyNone.
  ///
  /// In en, this message translates to:
  /// **'No currencies found'**
  String get settingsCurrencyNone;

  /// No description provided for @settingsDetailsTitle.
  ///
  /// In en, this message translates to:
  /// **'Business details'**
  String get settingsDetailsTitle;

  /// No description provided for @settingsDetailsHelp.
  ///
  /// In en, this message translates to:
  /// **'Shown on every invoice. Name, street, postal code, and city are required.'**
  String get settingsDetailsHelp;

  /// No description provided for @settingsDetailsHelpNoInvoices.
  ///
  /// In en, this message translates to:
  /// **'Only needed while invoices are on.'**
  String get settingsDetailsHelpNoInvoices;

  /// No description provided for @settingsVat.
  ///
  /// In en, this message translates to:
  /// **'Show VAT on invoices'**
  String get settingsVat;

  /// No description provided for @settingsVatHelp.
  ///
  /// In en, this message translates to:
  /// **'Applies to invoices issued from now on.'**
  String get settingsVatHelp;

  /// No description provided for @reportPrevMonth.
  ///
  /// In en, this message translates to:
  /// **'Previous month'**
  String get reportPrevMonth;

  /// No description provided for @reportNextMonth.
  ///
  /// In en, this message translates to:
  /// **'Next month'**
  String get reportNextMonth;

  /// No description provided for @reportDateRange.
  ///
  /// In en, this message translates to:
  /// **'Date range'**
  String get reportDateRange;

  /// No description provided for @reportExcel.
  ///
  /// In en, this message translates to:
  /// **'Excel'**
  String get reportExcel;

  /// No description provided for @reportSaved.
  ///
  /// In en, this message translates to:
  /// **'Saved {name}'**
  String reportSaved(String name);

  /// No description provided for @reportTabDays.
  ///
  /// In en, this message translates to:
  /// **'Days'**
  String get reportTabDays;

  /// No description provided for @reportTabServices.
  ///
  /// In en, this message translates to:
  /// **'Services'**
  String get reportTabServices;

  /// No description provided for @reportTabCustomers.
  ///
  /// In en, this message translates to:
  /// **'Customers'**
  String get reportTabCustomers;

  /// No description provided for @reportInvoiceCount.
  ///
  /// In en, this message translates to:
  /// **'{count, plural, other{{count} invoices}}'**
  String reportInvoiceCount(int count);

  /// No description provided for @reportCustomerNumber.
  ///
  /// In en, this message translates to:
  /// **'No. {number} · {invoices}'**
  String reportCustomerNumber(String number, String invoices);

  /// No description provided for @reportRevenue.
  ///
  /// In en, this message translates to:
  /// **'Revenue {currency}'**
  String reportRevenue(String currency);

  /// No description provided for @reportInvoices.
  ///
  /// In en, this message translates to:
  /// **'Invoices'**
  String get reportInvoices;

  /// No description provided for @reportPaid.
  ///
  /// In en, this message translates to:
  /// **'Paid {currency}'**
  String reportPaid(String currency);

  /// No description provided for @reportOpen.
  ///
  /// In en, this message translates to:
  /// **'Open {currency}'**
  String reportOpen(String currency);

  /// No description provided for @reportPaidBy.
  ///
  /// In en, this message translates to:
  /// **'Paid by: {methods}'**
  String reportPaidBy(String methods);

  /// No description provided for @reportVat.
  ///
  /// In en, this message translates to:
  /// **'VAT {rate} %: {currency} {vat} (net {currency} {net}, gross {currency} {gross})'**
  String reportVat(
    String rate,
    String currency,
    String vat,
    String net,
    String gross,
  );

  /// No description provided for @reportMethodCash.
  ///
  /// In en, this message translates to:
  /// **'Cash'**
  String get reportMethodCash;

  /// No description provided for @reportMethodCard.
  ///
  /// In en, this message translates to:
  /// **'Card'**
  String get reportMethodCard;

  /// No description provided for @reportMethodTwint.
  ///
  /// In en, this message translates to:
  /// **'TWINT'**
  String get reportMethodTwint;

  /// No description provided for @reportMethodBankTransfer.
  ///
  /// In en, this message translates to:
  /// **'Bank transfer'**
  String get reportMethodBankTransfer;

  /// No description provided for @exportTitle.
  ///
  /// In en, this message translates to:
  /// **'Export orders as CSV'**
  String get exportTitle;

  /// No description provided for @exportFrom.
  ///
  /// In en, this message translates to:
  /// **'From {date}'**
  String exportFrom(String date);

  /// No description provided for @exportTo.
  ///
  /// In en, this message translates to:
  /// **'To {date}'**
  String exportTo(String date);

  /// No description provided for @exportStatusSent.
  ///
  /// In en, this message translates to:
  /// **'Sent'**
  String get exportStatusSent;

  /// No description provided for @exportStatusVoided.
  ///
  /// In en, this message translates to:
  /// **'Voided'**
  String get exportStatusVoided;

  /// No description provided for @exportStatusAll.
  ///
  /// In en, this message translates to:
  /// **'All'**
  String get exportStatusAll;

  /// No description provided for @exportDownload.
  ///
  /// In en, this message translates to:
  /// **'Download'**
  String get exportDownload;

  /// No description provided for @printerUsbUnsupported.
  ///
  /// In en, this message translates to:
  /// **'USB printers need Chrome or Edge on a computer, or the Android app.'**
  String get printerUsbUnsupported;

  /// No description provided for @authTrialEnded.
  ///
  /// In en, this message translates to:
  /// **'The trial of this business has ended. The contact person has received an e-mail with the next steps.'**
  String get authTrialEnded;

  /// No description provided for @authRegisterBusiness.
  ///
  /// In en, this message translates to:
  /// **'Register a new business'**
  String get authRegisterBusiness;

  /// No description provided for @trialDaysLeft.
  ///
  /// In en, this message translates to:
  /// **'{days, plural, =0{Last trial day: {date}} =1{1 trial day left, until {date}} other{{days} trial days left, until {date}}}'**
  String trialDaysLeft(int days, String date);

  /// No description provided for @trialDetailsByEmail.
  ///
  /// In en, this message translates to:
  /// **'Details were sent by e-mail.'**
  String get trialDetailsByEmail;

  /// No description provided for @trialRequestLicense.
  ///
  /// In en, this message translates to:
  /// **'Request a licence'**
  String get trialRequestLicense;

  /// No description provided for @homeSectionInventory.
  ///
  /// In en, this message translates to:
  /// **'Inventory'**
  String get homeSectionInventory;

  /// No description provided for @inventoryLowCount.
  ///
  /// In en, this message translates to:
  /// **'{count, plural, =0{No items low} =1{1 item low} other{{count} items low}}'**
  String inventoryLowCount(int count);

  /// No description provided for @inventoryFilterLow.
  ///
  /// In en, this message translates to:
  /// **'Low stock'**
  String get inventoryFilterLow;

  /// No description provided for @inventoryJournal.
  ///
  /// In en, this message translates to:
  /// **'Journal'**
  String get inventoryJournal;

  /// No description provided for @inventoryNotTracked.
  ///
  /// In en, this message translates to:
  /// **'Not tracked'**
  String get inventoryNotTracked;

  /// No description provided for @inventoryStock.
  ///
  /// In en, this message translates to:
  /// **'Stock {stock}'**
  String inventoryStock(String stock);

  /// No description provided for @inventoryStockMin.
  ///
  /// In en, this message translates to:
  /// **'Stock {stock} · minimum {min}'**
  String inventoryStockMin(String stock, String min);

  /// No description provided for @inventoryLow.
  ///
  /// In en, this message translates to:
  /// **'Low'**
  String get inventoryLow;

  /// No description provided for @inventoryEmpty.
  ///
  /// In en, this message translates to:
  /// **'No items yet'**
  String get inventoryEmpty;

  /// No description provided for @inventoryNoLowItems.
  ///
  /// In en, this message translates to:
  /// **'No items are low'**
  String get inventoryNoLowItems;

  /// No description provided for @inventorySelectItem.
  ///
  /// In en, this message translates to:
  /// **'Select an item'**
  String get inventorySelectItem;

  /// No description provided for @inventoryTrack.
  ///
  /// In en, this message translates to:
  /// **'Track stock'**
  String get inventoryTrack;

  /// No description provided for @inventoryUntrack.
  ///
  /// In en, this message translates to:
  /// **'Stop tracking'**
  String get inventoryUntrack;

  /// No description provided for @inventoryUntrackTitle.
  ///
  /// In en, this message translates to:
  /// **'Stop tracking {item}?'**
  String inventoryUntrackTitle(String item);

  /// No description provided for @inventoryUntrackMessage.
  ///
  /// In en, this message translates to:
  /// **'The item becomes unlimited again. The journal is kept; tracking it again needs a new starting stock.'**
  String get inventoryUntrackMessage;

  /// No description provided for @inventoryEditMin.
  ///
  /// In en, this message translates to:
  /// **'Minimum stock'**
  String get inventoryEditMin;

  /// No description provided for @inventoryReceipt.
  ///
  /// In en, this message translates to:
  /// **'Goods receipt'**
  String get inventoryReceipt;

  /// No description provided for @inventoryCount.
  ///
  /// In en, this message translates to:
  /// **'Stock count'**
  String get inventoryCount;

  /// No description provided for @inventoryStartStock.
  ///
  /// In en, this message translates to:
  /// **'Starting stock'**
  String get inventoryStartStock;

  /// No description provided for @inventoryMinOptional.
  ///
  /// In en, this message translates to:
  /// **'Minimum stock (optional)'**
  String get inventoryMinOptional;

  /// No description provided for @inventoryQty.
  ///
  /// In en, this message translates to:
  /// **'Pieces'**
  String get inventoryQty;

  /// No description provided for @inventoryNoteOptional.
  ///
  /// In en, this message translates to:
  /// **'Note (optional)'**
  String get inventoryNoteOptional;

  /// No description provided for @inventoryCounted.
  ///
  /// In en, this message translates to:
  /// **'Counted stock'**
  String get inventoryCounted;

  /// No description provided for @inventoryReason.
  ///
  /// In en, this message translates to:
  /// **'Reason'**
  String get inventoryReason;

  /// No description provided for @inventoryReasonRequired.
  ///
  /// In en, this message translates to:
  /// **'Enter a reason'**
  String get inventoryReasonRequired;

  /// No description provided for @inventoryWholeNumber.
  ///
  /// In en, this message translates to:
  /// **'Enter a whole number from {min} to 99 999'**
  String inventoryWholeNumber(String min);

  /// No description provided for @inventoryKindStart.
  ///
  /// In en, this message translates to:
  /// **'Start of tracking'**
  String get inventoryKindStart;

  /// No description provided for @inventoryKindReceipt.
  ///
  /// In en, this message translates to:
  /// **'Goods receipt'**
  String get inventoryKindReceipt;

  /// No description provided for @inventoryKindCount.
  ///
  /// In en, this message translates to:
  /// **'Stock count'**
  String get inventoryKindCount;

  /// No description provided for @inventoryKindSale.
  ///
  /// In en, this message translates to:
  /// **'Sale'**
  String get inventoryKindSale;

  /// No description provided for @inventoryKindCancel.
  ///
  /// In en, this message translates to:
  /// **'Cancellation'**
  String get inventoryKindCancel;

  /// No description provided for @inventoryOrderRef.
  ///
  /// In en, this message translates to:
  /// **'Order {id}'**
  String inventoryOrderRef(String id);

  /// No description provided for @inventoryJournalOf.
  ///
  /// In en, this message translates to:
  /// **'Journal: {item}'**
  String inventoryJournalOf(String item);

  /// No description provided for @inventoryJournalAll.
  ///
  /// In en, this message translates to:
  /// **'Journal of all items'**
  String get inventoryJournalAll;

  /// No description provided for @inventoryNoMovements.
  ///
  /// In en, this message translates to:
  /// **'No entries in this period'**
  String get inventoryNoMovements;

  /// No description provided for @menuSoldOut.
  ///
  /// In en, this message translates to:
  /// **'Sold out'**
  String get menuSoldOut;

  /// No description provided for @orderStockLeft.
  ///
  /// In en, this message translates to:
  /// **'{count} left'**
  String orderStockLeft(String count);

  /// Pieces held by guest orders waiting for payment, appended to the stock line
  ///
  /// In en, this message translates to:
  /// **'{reserved} reserved'**
  String inventoryReserved(String reserved);

  /// No description provided for @inventoryGuestSale.
  ///
  /// In en, this message translates to:
  /// **'Guest order'**
  String get inventoryGuestSale;

  /// No description provided for @featureSelfOrdering.
  ///
  /// In en, this message translates to:
  /// **'Self-ordering'**
  String get featureSelfOrdering;

  /// No description provided for @featureHelpSelfOrdering.
  ///
  /// In en, this message translates to:
  /// **'Guests order and pay on their own by QR code or at an ordering monitor'**
  String get featureHelpSelfOrdering;

  /// No description provided for @featureSelfOrderingUnavailable.
  ///
  /// In en, this message translates to:
  /// **'Not available: self-ordering is only available on hosted installations'**
  String get featureSelfOrderingUnavailable;

  /// No description provided for @paymentProviderTitle.
  ///
  /// In en, this message translates to:
  /// **'Online payment'**
  String get paymentProviderTitle;

  /// No description provided for @paymentProviderHelp.
  ///
  /// In en, this message translates to:
  /// **'Guests pay self-orders through your own Payrexx merchant account. Refunds are made in the Payrexx dashboard.'**
  String get paymentProviderHelp;

  /// No description provided for @paymentProviderName.
  ///
  /// In en, this message translates to:
  /// **'Provider'**
  String get paymentProviderName;

  /// No description provided for @paymentProviderInstance.
  ///
  /// In en, this message translates to:
  /// **'Instance name'**
  String get paymentProviderInstance;

  /// No description provided for @paymentProviderSecret.
  ///
  /// In en, this message translates to:
  /// **'API secret'**
  String get paymentProviderSecret;

  /// No description provided for @paymentProviderSecretSaved.
  ///
  /// In en, this message translates to:
  /// **'Secret saved. Leave empty to keep it.'**
  String get paymentProviderSecretSaved;

  /// No description provided for @paymentProviderTest.
  ///
  /// In en, this message translates to:
  /// **'Test credentials'**
  String get paymentProviderTest;

  /// No description provided for @paymentProviderTestOk.
  ///
  /// In en, this message translates to:
  /// **'The payment provider accepted the credentials'**
  String get paymentProviderTestOk;

  /// No description provided for @paymentProviderSaved.
  ///
  /// In en, this message translates to:
  /// **'Payment provider saved'**
  String get paymentProviderSaved;

  /// No description provided for @adminTablesQrDownload.
  ///
  /// In en, this message translates to:
  /// **'QR codes'**
  String get adminTablesQrDownload;

  /// No description provided for @adminTablesQrRegenerate.
  ///
  /// In en, this message translates to:
  /// **'New QR code'**
  String get adminTablesQrRegenerate;

  /// No description provided for @adminTablesQrRegenerateTitle.
  ///
  /// In en, this message translates to:
  /// **'New QR code for table {number}?'**
  String adminTablesQrRegenerateTitle(String number);

  /// No description provided for @adminTablesQrRegenerateText.
  ///
  /// In en, this message translates to:
  /// **'The printed QR code of this table stops working at once. Print and place the new card.'**
  String get adminTablesQrRegenerateText;

  /// No description provided for @adminTablesQrRegenerated.
  ///
  /// In en, this message translates to:
  /// **'Table {number} has a new QR code'**
  String adminTablesQrRegenerated(String number);

  /// No description provided for @counterOrderingTitle.
  ///
  /// In en, this message translates to:
  /// **'Ordering at the counter'**
  String get counterOrderingTitle;

  /// No description provided for @counterOrderingHelp.
  ///
  /// In en, this message translates to:
  /// **'Guests scan the QR code card or order on a monitor in the shop and pick up at the counter.'**
  String get counterOrderingHelp;

  /// No description provided for @counterOrderingQrDownload.
  ///
  /// In en, this message translates to:
  /// **'Download QR code'**
  String get counterOrderingQrDownload;

  /// No description provided for @counterOrderingMonitor.
  ///
  /// In en, this message translates to:
  /// **'Open ordering monitor'**
  String get counterOrderingMonitor;

  /// No description provided for @guestTitle.
  ///
  /// In en, this message translates to:
  /// **'Order'**
  String get guestTitle;

  /// No description provided for @guestTable.
  ///
  /// In en, this message translates to:
  /// **'Table {number}'**
  String guestTable(String number);

  /// No description provided for @guestCounterPickup.
  ///
  /// In en, this message translates to:
  /// **'Pickup at the counter'**
  String get guestCounterPickup;

  /// No description provided for @guestStateNotAvailable.
  ///
  /// In en, this message translates to:
  /// **'Self-ordering is currently not available, please order with the staff'**
  String get guestStateNotAvailable;

  /// No description provided for @guestStateInvalidCode.
  ///
  /// In en, this message translates to:
  /// **'This QR code is no longer valid, please order with the staff'**
  String get guestStateInvalidCode;

  /// No description provided for @guestStateScanTableCode.
  ///
  /// In en, this message translates to:
  /// **'Please scan the QR code on your table'**
  String get guestStateScanTableCode;

  /// No description provided for @guestStateOrderWithStaff.
  ///
  /// In en, this message translates to:
  /// **'Please order with the staff'**
  String get guestStateOrderWithStaff;

  /// No description provided for @guestAdd.
  ///
  /// In en, this message translates to:
  /// **'Add'**
  String get guestAdd;

  /// No description provided for @guestSoldOut.
  ///
  /// In en, this message translates to:
  /// **'Sold out'**
  String get guestSoldOut;

  /// No description provided for @guestCart.
  ///
  /// In en, this message translates to:
  /// **'Your order'**
  String get guestCart;

  /// No description provided for @guestCartEmpty.
  ///
  /// In en, this message translates to:
  /// **'Your order is empty'**
  String get guestCartEmpty;

  /// No description provided for @guestTotal.
  ///
  /// In en, this message translates to:
  /// **'Total'**
  String get guestTotal;

  /// No description provided for @guestName.
  ///
  /// In en, this message translates to:
  /// **'Your name'**
  String get guestName;

  /// No description provided for @guestNameRequired.
  ///
  /// In en, this message translates to:
  /// **'Enter your name'**
  String get guestNameRequired;

  /// No description provided for @guestNote.
  ///
  /// In en, this message translates to:
  /// **'Note'**
  String get guestNote;

  /// No description provided for @guestNoteHint.
  ///
  /// In en, this message translates to:
  /// **'e.g. no olives'**
  String get guestNoteHint;

  /// No description provided for @guestAddNote.
  ///
  /// In en, this message translates to:
  /// **'Add note'**
  String get guestAddNote;

  /// No description provided for @guestEditNote.
  ///
  /// In en, this message translates to:
  /// **'Change note'**
  String get guestEditNote;

  /// No description provided for @guestPay.
  ///
  /// In en, this message translates to:
  /// **'Pay {amount}'**
  String guestPay(String amount);

  /// No description provided for @guestToCart.
  ///
  /// In en, this message translates to:
  /// **'To your order ({count}) · {amount}'**
  String guestToCart(int count, String amount);

  /// No description provided for @guestPaymentCancelled.
  ///
  /// In en, this message translates to:
  /// **'The payment was cancelled. Your order is still here, you can pay again.'**
  String get guestPaymentCancelled;

  /// No description provided for @guestPaymentFailed.
  ///
  /// In en, this message translates to:
  /// **'The payment failed. Your order is still here, you can pay again.'**
  String get guestPaymentFailed;

  /// No description provided for @guestExpired.
  ///
  /// In en, this message translates to:
  /// **'The time to pay ran out. Please pay again.'**
  String get guestExpired;

  /// No description provided for @guestWaitingForPayment.
  ///
  /// In en, this message translates to:
  /// **'Waiting for the payment…'**
  String get guestWaitingForPayment;

  /// No description provided for @guestScanToPay.
  ///
  /// In en, this message translates to:
  /// **'Scan the code with your phone to pay'**
  String get guestScanToPay;

  /// No description provided for @guestConfirmationTitle.
  ///
  /// In en, this message translates to:
  /// **'Thank you, your order is paid'**
  String get guestConfirmationTitle;

  /// No description provided for @guestOrderNumber.
  ///
  /// In en, this message translates to:
  /// **'Order {number}'**
  String guestOrderNumber(int number);

  /// No description provided for @guestServedAtTable.
  ///
  /// In en, this message translates to:
  /// **'Your order is brought to table {number}'**
  String guestServedAtTable(String number);

  /// No description provided for @guestPickupHint.
  ///
  /// In en, this message translates to:
  /// **'Please pick up your order at the counter'**
  String get guestPickupHint;

  /// No description provided for @guestPaidAmount.
  ///
  /// In en, this message translates to:
  /// **'Paid: {amount}'**
  String guestPaidAmount(String amount);

  /// No description provided for @guestNewOrder.
  ///
  /// In en, this message translates to:
  /// **'New order'**
  String get guestNewOrder;

  /// No description provided for @guestLanguage.
  ///
  /// In en, this message translates to:
  /// **'Language'**
  String get guestLanguage;

  /// No description provided for @guestConnectionError.
  ///
  /// In en, this message translates to:
  /// **'No connection. Please try again.'**
  String get guestConnectionError;

  /// No description provided for @historyGuestName.
  ///
  /// In en, this message translates to:
  /// **'Guest name'**
  String get historyGuestName;

  /// No description provided for @historyGuestOrder.
  ///
  /// In en, this message translates to:
  /// **'Guest: {name}'**
  String historyGuestOrder(String name);

  /// No description provided for @historyGuestMark.
  ///
  /// In en, this message translates to:
  /// **'Self-order, paid online'**
  String get historyGuestMark;

  /// No description provided for @historyUnprintedGuestTitle.
  ///
  /// In en, this message translates to:
  /// **'Paid guest orders not printed'**
  String get historyUnprintedGuestTitle;

  /// No description provided for @homeSectionFloorPlan.
  ///
  /// In en, this message translates to:
  /// **'Floor plan'**
  String get homeSectionFloorPlan;

  /// No description provided for @floorPlanEmpty.
  ///
  /// In en, this message translates to:
  /// **'No floor plan has been set up yet.'**
  String get floorPlanEmpty;

  /// No description provided for @floorPlanRefresh.
  ///
  /// In en, this message translates to:
  /// **'Refresh'**
  String get floorPlanRefresh;

  /// No description provided for @adminTablesViewList.
  ///
  /// In en, this message translates to:
  /// **'List'**
  String get adminTablesViewList;

  /// No description provided for @adminTablesViewPlan.
  ///
  /// In en, this message translates to:
  /// **'Plan'**
  String get adminTablesViewPlan;

  /// No description provided for @floorPlanPhoneHint.
  ///
  /// In en, this message translates to:
  /// **'The plan can only be edited on a tablet or computer.'**
  String get floorPlanPhoneHint;

  /// No description provided for @floorPlanSize.
  ///
  /// In en, this message translates to:
  /// **'Plan size'**
  String get floorPlanSize;

  /// No description provided for @floorPlanWidth.
  ///
  /// In en, this message translates to:
  /// **'Width (cells)'**
  String get floorPlanWidth;

  /// No description provided for @floorPlanHeight.
  ///
  /// In en, this message translates to:
  /// **'Height (cells)'**
  String get floorPlanHeight;

  /// No description provided for @floorPlanNotPlaced.
  ///
  /// In en, this message translates to:
  /// **'Tables not placed'**
  String get floorPlanNotPlaced;

  /// No description provided for @floorPlanAllPlaced.
  ///
  /// In en, this message translates to:
  /// **'All tables are placed'**
  String get floorPlanAllPlaced;

  /// No description provided for @floorPlanZones.
  ///
  /// In en, this message translates to:
  /// **'Group zones'**
  String get floorPlanZones;

  /// No description provided for @floorPlanAllZones.
  ///
  /// In en, this message translates to:
  /// **'Every group has a zone'**
  String get floorPlanAllZones;

  /// No description provided for @floorPlanDecoration.
  ///
  /// In en, this message translates to:
  /// **'Decoration'**
  String get floorPlanDecoration;

  /// No description provided for @floorPlanKindWall.
  ///
  /// In en, this message translates to:
  /// **'Wall'**
  String get floorPlanKindWall;

  /// No description provided for @floorPlanKindBar.
  ///
  /// In en, this message translates to:
  /// **'Bar counter'**
  String get floorPlanKindBar;

  /// No description provided for @floorPlanKindEntrance.
  ///
  /// In en, this message translates to:
  /// **'Entrance'**
  String get floorPlanKindEntrance;

  /// No description provided for @floorPlanKindLabel.
  ///
  /// In en, this message translates to:
  /// **'Text'**
  String get floorPlanKindLabel;

  /// No description provided for @floorPlanDragHint.
  ///
  /// In en, this message translates to:
  /// **'Drag items onto the plan. Tap an item on the plan to change it.'**
  String get floorPlanDragHint;

  /// No description provided for @floorPlanColumn.
  ///
  /// In en, this message translates to:
  /// **'Column'**
  String get floorPlanColumn;

  /// No description provided for @floorPlanRow.
  ///
  /// In en, this message translates to:
  /// **'Row'**
  String get floorPlanRow;

  /// No description provided for @floorPlanItemWidth.
  ///
  /// In en, this message translates to:
  /// **'Width'**
  String get floorPlanItemWidth;

  /// No description provided for @floorPlanItemHeight.
  ///
  /// In en, this message translates to:
  /// **'Height'**
  String get floorPlanItemHeight;

  /// No description provided for @floorPlanIncrease.
  ///
  /// In en, this message translates to:
  /// **'Increase {label}'**
  String floorPlanIncrease(String label);

  /// No description provided for @floorPlanDecrease.
  ///
  /// In en, this message translates to:
  /// **'Decrease {label}'**
  String floorPlanDecrease(String label);

  /// No description provided for @floorPlanShapeRound.
  ///
  /// In en, this message translates to:
  /// **'Round'**
  String get floorPlanShapeRound;

  /// No description provided for @floorPlanShapeRect.
  ///
  /// In en, this message translates to:
  /// **'Rectangular'**
  String get floorPlanShapeRect;

  /// No description provided for @floorPlanText.
  ///
  /// In en, this message translates to:
  /// **'Text'**
  String get floorPlanText;

  /// No description provided for @floorPlanRemove.
  ///
  /// In en, this message translates to:
  /// **'Remove from plan'**
  String get floorPlanRemove;

  /// No description provided for @floorPlanZoneOf.
  ///
  /// In en, this message translates to:
  /// **'Zone {name}'**
  String floorPlanZoneOf(String name);

  /// No description provided for @floorPlanDiscard.
  ///
  /// In en, this message translates to:
  /// **'Discard changes'**
  String get floorPlanDiscard;

  /// No description provided for @floorPlanSaved.
  ///
  /// In en, this message translates to:
  /// **'Floor plan saved'**
  String get floorPlanSaved;

  /// No description provided for @floorPlanDiscardTitle.
  ///
  /// In en, this message translates to:
  /// **'Discard changes?'**
  String get floorPlanDiscardTitle;

  /// No description provided for @floorPlanDiscardText.
  ///
  /// In en, this message translates to:
  /// **'Your changes to the floor plan have not been saved.'**
  String get floorPlanDiscardText;

  /// No description provided for @floorPlanStay.
  ///
  /// In en, this message translates to:
  /// **'Stay'**
  String get floorPlanStay;

  /// No description provided for @floorPlanDiscardConfirm.
  ///
  /// In en, this message translates to:
  /// **'Discard'**
  String get floorPlanDiscardConfirm;

  /// No description provided for @floorPlanZoom.
  ///
  /// In en, this message translates to:
  /// **'Zoom'**
  String get floorPlanZoom;

  /// No description provided for @floorPlanSelectHint.
  ///
  /// In en, this message translates to:
  /// **'Select an item on the plan to change it.'**
  String get floorPlanSelectHint;

  /// No description provided for @floorPlanExport.
  ///
  /// In en, this message translates to:
  /// **'Export PDF'**
  String get floorPlanExport;

  /// No description provided for @floorPlanExportTitle.
  ///
  /// In en, this message translates to:
  /// **'Export floor plan'**
  String get floorPlanExportTitle;

  /// No description provided for @floorPlanExportPaper.
  ///
  /// In en, this message translates to:
  /// **'Paper size'**
  String get floorPlanExportPaper;

  /// No description provided for @floorPlanExportConfirm.
  ///
  /// In en, this message translates to:
  /// **'Export'**
  String get floorPlanExportConfirm;

  /// No description provided for @floorPlanExportSaveFirst.
  ///
  /// In en, this message translates to:
  /// **'Save the plan first'**
  String get floorPlanExportSaveFirst;
}

class _AppLocalizationsDelegate
    extends LocalizationsDelegate<AppLocalizations> {
  const _AppLocalizationsDelegate();

  @override
  Future<AppLocalizations> load(Locale locale) {
    return SynchronousFuture<AppLocalizations>(lookupAppLocalizations(locale));
  }

  @override
  bool isSupported(Locale locale) =>
      <String>['de', 'en', 'es', 'fr', 'it'].contains(locale.languageCode);

  @override
  bool shouldReload(_AppLocalizationsDelegate old) => false;
}

AppLocalizations lookupAppLocalizations(Locale locale) {
  // Lookup logic when only language code is specified.
  switch (locale.languageCode) {
    case 'de':
      return AppLocalizationsDe();
    case 'en':
      return AppLocalizationsEn();
    case 'es':
      return AppLocalizationsEs();
    case 'fr':
      return AppLocalizationsFr();
    case 'it':
      return AppLocalizationsIt();
  }

  throw FlutterError(
    'AppLocalizations.delegate failed to load unsupported locale "$locale". This is likely '
    'an issue with the localizations generation tool. Please file an issue '
    'on GitHub with a reproducible sample app and the gen-l10n configuration '
    'that was used.',
  );
}
