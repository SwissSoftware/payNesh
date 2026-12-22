// ignore: unused_import
import 'package:intl/intl.dart' as intl;

import 'app_localizations.dart';

// ignore_for_file: type=lint

/// The translations for Spanish Castilian (`es`).
class AppLocalizationsEs extends AppLocalizations {
  AppLocalizationsEs([String locale = 'es']) : super(locale);

  @override
  String get languageName => 'Español';

  @override
  String get commonCancel => 'Cancelar';

  @override
  String get commonSave => 'Guardar';

  @override
  String get commonDelete => 'Eliminar';

  @override
  String get commonClose => 'Cerrar';

  @override
  String get commonOk => 'Aceptar';

  @override
  String get commonRetry => 'Reintentar';

  @override
  String get commonEdit => 'Editar';

  @override
  String get commonAdd => 'Añadir';

  @override
  String get commonBack => 'Atrás';

  @override
  String get commonYes => 'Sí';

  @override
  String get commonNo => 'No';

  @override
  String get commonConfirm => 'Confirmar';

  @override
  String get authBusinessCodeRequired => 'Introduzca el código del negocio';

  @override
  String get authConnectBusinessTitle => '¿Conectar con este negocio?';

  @override
  String get authConnect => 'Conectar';

  @override
  String get authBusinessCodeIntro =>
      'Introduzca el código de su negocio. Su administrador lo conoce.';

  @override
  String get authBusinessCodeLabel => 'Código del negocio';

  @override
  String get authContinue => 'Continuar';

  @override
  String get authBusinessNotFound => 'Código de negocio no encontrado';

  @override
  String get authBusinessNotAvailable =>
      'Este negocio no está disponible en este momento';

  @override
  String get authBusinessNoConnection =>
      'Sin conexión. Compruebe la conexión a Internet e inténtelo de nuevo.';

  @override
  String get authLoginRequired => 'Introduzca el usuario y el PIN';

  @override
  String get authUsername => 'Usuario';

  @override
  String get authPin => 'PIN';

  @override
  String get authLogIn => 'Iniciar sesión';

  @override
  String get authChangeBusiness => 'Cambiar de negocio';

  @override
  String get authSessionEnded =>
      'Su sesión ha finalizado. Inicie sesión de nuevo.';

  @override
  String get homeSectionOrder => 'Pedido';

  @override
  String get homeSectionHistory => 'Historial';

  @override
  String get homeSectionCustomer => 'Clientes';

  @override
  String get homeSectionInvoices => 'Facturas';

  @override
  String get homeSectionReport => 'Informe';

  @override
  String homeSectionItemsSetup(String items) {
    return 'Configurar $items';
  }

  @override
  String get homeSectionTables => 'Mesas';

  @override
  String get homeSectionPrinters => 'Impresoras';

  @override
  String get homeSectionStaff => 'Personal';

  @override
  String get homeSectionSettings => 'Ajustes';

  @override
  String get homeSectionStation => 'Estación';

  @override
  String get homeMore => 'Más';

  @override
  String get homeLogOut => 'Cerrar sesión';

  @override
  String homeBusinessLogoLabel(String name) {
    return 'Logo de $name';
  }

  @override
  String get homeBusinessLogo => 'Logo de la empresa';

  @override
  String stationAlertStatus(String printer, String status) {
    return '$printer: $status';
  }

  @override
  String stationAlertStatusWaiting(String printer, String status, int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '$count tickets en espera',
      one: '1 ticket en espera',
    );
    return '$printer: $status, $_temp0';
  }

  @override
  String stationAlertWaitingLong(String printer, int count, String seconds) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '$count tickets en espera',
      one: '1 ticket en espera',
    );
    return '$printer: $_temp0 desde hace $seconds s';
  }

  @override
  String stationAlertUnclear(String printer, int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '$count tickets dudosos',
      one: '1 ticket dudoso',
    );
    return '$printer: $_temp0, revise la pila';
  }

  @override
  String get stationNoPrinter =>
      'No hay ninguna impresora asignada a esta estación.';

  @override
  String get stationNoTickets => 'Todavía no hay tickets hoy.';

  @override
  String get stationArmSound => 'Toque para activar las alertas sonoras';

  @override
  String stationLastPrinted(String label) {
    return 'último $label';
  }

  @override
  String get stationKindStorno => 'ANULACIÓN';

  @override
  String get stationKindReprint => 'reimpresión';

  @override
  String stationStatusWaitingReason(String reason) {
    return 'En espera: $reason';
  }

  @override
  String get stationStatusWaiting => 'En espera';

  @override
  String get stationStatusPrinting => 'Imprimiendo…';

  @override
  String get stationStatusPrinted => 'Impreso';

  @override
  String stationStatusUnclearOpen(String error) {
    return 'DUDOSO: $error';
  }

  @override
  String get stationStatusUnclearResolved => 'Dudoso, resuelto';

  @override
  String stationStatusFailed(String error) {
    return 'Error: $error';
  }

  @override
  String stationTicketTable(String table) {
    return 'Mesa $table';
  }

  @override
  String stationTicketSubtitle(String waiter, int count, String status) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '$count líneas',
      one: '1 línea',
    );
    return '$waiter · $_temp0 · $status';
  }

  @override
  String get stationWasPrinted => 'Se imprimió';

  @override
  String get stationReprint => 'Reimprimir';

  @override
  String get stationOrderTitle => 'Pedido';

  @override
  String stationOrderTitleTable(String table, String id) {
    return 'Mesa $table · #$id';
  }

  @override
  String stationVoidTitle(String table) {
    return '¿Anular el pedido de la mesa $table?';
  }

  @override
  String get stationVoidOrder => 'Anular pedido';

  @override
  String stationDone(String action) {
    return '$action: hecho';
  }

  @override
  String get stationVoided => 'Anulado';

  @override
  String stationVoidedBy(String who) {
    return 'Anulado por $who';
  }

  @override
  String stationVoidedAt(String station) {
    return 'Anulado en $station';
  }

  @override
  String stationVoidedByAt(String who, String station) {
    return 'Anulado por $who en $station';
  }

  @override
  String get stationCancelled => 'Anulada';

  @override
  String stationCancelledBy(String who) {
    return 'Anulada por $who';
  }

  @override
  String stationCancelledAt(String station) {
    return 'Anulada en $station';
  }

  @override
  String stationCancelledByAt(String who, String station) {
    return 'Anulada por $who en $station';
  }

  @override
  String stationCancelTitle(String qty, String name) {
    return '¿Anular $qty × $name?';
  }

  @override
  String get stationCancelLine => 'Anular línea';

  @override
  String get stationCancelButton => 'Anular';

  @override
  String get stationConfirmRequired => 'Se requieren motivo, usuario y PIN';

  @override
  String get stationReason => 'Motivo';

  @override
  String get stationYourUsername => 'Su usuario';

  @override
  String get stationYourPin => 'Su PIN';

  @override
  String get bridgeTitle => 'Puente de impresión';

  @override
  String get bridgeEmpty =>
      'No hay ninguna impresora USB vinculada a este dispositivo. Un administrador la vincula en la página Impresoras.';

  @override
  String get bridgeRunsTitle =>
      'La impresión USB funciona mientras la app esté abierta';

  @override
  String get bridgeRunsHint =>
      'No necesita mantener esta pantalla abierta. Mantenga la app en primer plano; los navegadores pueden retrasar la impresión desde pestañas ocultas.';

  @override
  String get bridgeHiddenTitle => 'Esta pantalla estaba en segundo plano';

  @override
  String get bridgeHiddenHint =>
      'Los navegadores pueden ralentizar las pestañas ocultas y los tickets pueden imprimirse tarde. Si es posible, mantenga la app abierta y la pestaña visible.';

  @override
  String get bridgeDismiss => 'Descartar';

  @override
  String get bridgeRemoved =>
      'Esta impresora se eliminó o se vinculó a otro dispositivo. Este dispositivo ya no imprime en ella.';

  @override
  String get bridgeForget => 'Quitar de este dispositivo';

  @override
  String bridgeStatus(String status) {
    return 'Estado: $status';
  }

  @override
  String bridgeWaiting(String count) {
    return 'En espera: $count';
  }

  @override
  String bridgeServerUnreachable(String error) {
    return 'Servidor no accesible ($error); reintentando.';
  }

  @override
  String bridgeServerErrorStatus(String status) {
    return 'Error del servidor $status';
  }

  @override
  String bridgeTicketPrinted(String time) {
    return 'Ticket impreso a las $time';
  }

  @override
  String bridgeTicketWaits(String reason, String time) {
    return 'Ticket en espera: $reason ($time)';
  }

  @override
  String bridgeTicketUnclear(String reason, String time) {
    return 'Ticket dudoso: $reason ($time)';
  }

  @override
  String bridgeTestPrinted(String time) {
    return 'Impresión de prueba impresa a las $time';
  }

  @override
  String bridgeTestWaits(String reason, String time) {
    return 'Impresión de prueba en espera: $reason ($time)';
  }

  @override
  String bridgeTestUnclear(String reason, String time) {
    return 'Impresión de prueba dudosa: $reason ($time)';
  }

  @override
  String get bridgeStateReady => 'lista';

  @override
  String get bridgeStateOffline => 'sin conexión';

  @override
  String get bridgeStatePaperEnd => 'sin papel';

  @override
  String get bridgeStateCoverOpen => 'tapa abierta';

  @override
  String get bridgeStatePaperNearEnd => 'poco papel';

  @override
  String get bridgeStateUnknown => 'desconocido';

  @override
  String get bridgeDetailNotConnected => 'impresora USB no conectada';

  @override
  String get bridgeReasonOffline => 'impresora sin conexión';

  @override
  String get bridgeReasonConnectionLost => 'conexión USB perdida al imprimir';

  @override
  String get bridgeReasonPaperEndPrinting => 'sin papel al imprimir';

  @override
  String get apiNoConnection => 'Sin conexión con el servidor';

  @override
  String apiErrorStatus(String status) {
    return 'Error $status';
  }

  @override
  String orderTableLabel(String table) {
    return 'Mesa $table';
  }

  @override
  String orderNumberTitle(String id) {
    return 'Pedido $id';
  }

  @override
  String get orderInvoiceStatusOpen => 'abierta';

  @override
  String get orderInvoiceStatusPaid => 'pagada';

  @override
  String get orderInvoiceStatusCancelled => 'anulada';

  @override
  String orderByWho(String who) {
    return 'por $who';
  }

  @override
  String orderAtStation(String station) {
    return 'en $station';
  }

  @override
  String get orderVoided => 'Anulado';

  @override
  String get orderCancelled => 'Anulada';

  @override
  String orderFieldRequired(String label) {
    return '$label es obligatorio';
  }

  @override
  String get orderNoConnection =>
      'Sin conexión con el servidor. No se pueden enviar pedidos hasta que vuelva.';

  @override
  String get orderSendMaybeFailed =>
      'Conexión perdida: el pedido puede haber llegado o no. Volver a enviarlo es seguro y no crea un segundo pedido.';

  @override
  String get orderTableInvalid => 'De 1 a 10 letras o dígitos';

  @override
  String orderNoteTitle(String item) {
    return 'Nota para $item';
  }

  @override
  String get orderNote => 'Nota';

  @override
  String get orderChooseATable => 'Elija una mesa';

  @override
  String get orderChooseACustomer => 'Elija un cliente';

  @override
  String orderForTable(String table) {
    return 'Pedido para la mesa $table';
  }

  @override
  String orderForCustomer(String name) {
    return 'Pedido para $name';
  }

  @override
  String get orderPlain => 'Pedido';

  @override
  String orderSentMessage(String what, String send) {
    String _temp0 = intl.Intl.selectLogic(send, {
      'send': 'enviado',
      'enviar': 'enviado',
      'confirm': 'confirmado',
      'confirmar': 'confirmado',
      'sell': 'vendido',
      'vender': 'vendido',
      'other': 'completado',
    });
    return '$what $_temp0';
  }

  @override
  String orderSentInvoiceFailed(String what, String send, String error) {
    String _temp0 = intl.Intl.selectLogic(send, {
      'send': 'enviado',
      'enviar': 'enviado',
      'confirm': 'confirmado',
      'confirmar': 'confirmado',
      'sell': 'vendido',
      'vender': 'vendido',
      'other': 'completado',
    });
    return '$what $_temp0, pero la factura no se emitió: $error. Emítala desde el historial.';
  }

  @override
  String orderInvoiceIssued(String number) {
    return 'Factura $number emitida';
  }

  @override
  String orderInvoiceIssuedNoReceiptPrinter(String number) {
    return 'Factura $number emitida, pero no se imprimió ningún ticket: ninguna impresora tiene los tickets activados';
  }

  @override
  String orderInvoiceIssuedNoReceipt(String number, String error) {
    return 'Factura $number emitida, pero no se imprimió ningún ticket: $error';
  }

  @override
  String orderItemCount(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '$count artículos',
      one: '1 artículo',
    );
    return '$_temp0';
  }

  @override
  String get orderHideLines => 'Ocultar líneas';

  @override
  String get orderShowLines => 'Mostrar líneas';

  @override
  String get orderTapToAdd => 'Toque artículos para añadirlos.';

  @override
  String get orderTotal => 'Total';

  @override
  String orderSending(String send) {
    return '$send…';
  }

  @override
  String orderNothingToSend(String send) {
    return 'Nada que $send';
  }

  @override
  String orderSendAndInvoiceCount(String send, int count) {
    return '$send y facturar ($count)';
  }

  @override
  String orderSendCount(String send, int count) {
    return '$send ($count)';
  }

  @override
  String orderSendOnly(String send) {
    return 'Solo $send, facturar después';
  }

  @override
  String orderSendAndInvoice(String send) {
    return '$send y facturar';
  }

  @override
  String get orderChooseTable => 'Elegir mesa';

  @override
  String get orderChange => 'Cambiar';

  @override
  String get orderTableUnknown => '¿Mesa?';

  @override
  String orderCustomerTooltip(String name) {
    return 'Cliente: $name';
  }

  @override
  String get orderTable => 'Mesa';

  @override
  String orderSwitchTitle(String from, int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '$count artículos',
      one: '1 artículo',
    );
    return 'La mesa $from tiene $_temp0';
  }

  @override
  String orderSwitchQuestion(String from, String to) {
    return '¿Llevarlos a la mesa $to o dejarlos en la mesa $from?';
  }

  @override
  String orderSwitchLeave(String from) {
    return 'Dejar en la mesa $from';
  }

  @override
  String orderSwitchTake(String to) {
    return 'Llevar a la mesa $to';
  }

  @override
  String get orderOneLess => 'Uno menos';

  @override
  String get orderOneMore => 'Uno más';

  @override
  String get orderRemove => 'Quitar';

  @override
  String get orderCustomer => 'Cliente';

  @override
  String get orderCustomerOptional => 'Cliente (opcional)';

  @override
  String get orderNoCustomer => 'Sin cliente';

  @override
  String orderCustomerWithNumber(String name, String number) {
    return '$name (n.º $number)';
  }

  @override
  String get orderReason => 'Motivo';

  @override
  String orderCancelLineTitle(String qty, String name) {
    return '¿Anular $qty × $name?';
  }

  @override
  String get orderCancelLine => 'Anular línea';

  @override
  String orderVoidTableTitle(String table) {
    return '¿Anular el pedido de la mesa $table?';
  }

  @override
  String orderVoidCustomerTitle(String name) {
    return '¿Anular el pedido de $name?';
  }

  @override
  String get orderVoidThisTitle => '¿Anular este pedido?';

  @override
  String get orderVoidOrder => 'Anular pedido';

  @override
  String orderSentInfo(String date, String time, String waiter) {
    return 'Enviado el $date a las $time por $waiter';
  }

  @override
  String orderTicketUnclear(String ticket, String error) {
    return '$ticket dudoso: $error';
  }

  @override
  String orderTicketFailed(String ticket, String error) {
    return '$ticket fallido: $error';
  }

  @override
  String get orderCheckTickets =>
      'Revise los tickets en la impresora. Reimprima solo si falta.';

  @override
  String get orderFixPrinter =>
      'Arregle la impresora y luego reimprima el ticket.';

  @override
  String get orderReprint => 'Reimprimir';

  @override
  String get orderNotInvoiced => 'Sin facturar';

  @override
  String orderInvoiceLabel(String invoice) {
    return 'Factura $invoice';
  }

  @override
  String get orderIssueInvoice => 'Emitir factura';

  @override
  String get orderOpenInvoice => 'Abrir factura';

  @override
  String get orderTickets => 'Tickets';

  @override
  String get orderTicketName => 'Ticket';

  @override
  String orderPrinterTicket(String printer) {
    return 'Ticket $printer';
  }

  @override
  String get orderStorno => 'ANULACIÓN';

  @override
  String orderPrinterStorno(String printer) {
    return '$printer ANULACIÓN';
  }

  @override
  String get orderReprintName => 'Reimpresión';

  @override
  String orderPrinterReprint(String printer) {
    return 'Reimpresión $printer';
  }

  @override
  String get orderTicketReprinted => 'reimpreso';

  @override
  String get orderTicketFoundPrinted => 'encontrado impreso';

  @override
  String orderTicketWaiting(String reason) {
    return 'En espera: $reason';
  }

  @override
  String get orderTicketPrinting => 'Imprimiendo…';

  @override
  String get orderTicketPrinted => 'Impreso';

  @override
  String orderTicketUnclearStatus(String error) {
    return 'Dudoso: $error';
  }

  @override
  String orderTicketFailedStatus(String error) {
    return 'Fallido: $error';
  }

  @override
  String get historySelectTime => 'Elegir hora';

  @override
  String get historyUseSelectedTime => 'Usar la hora elegida';

  @override
  String historyDownloaded(String file) {
    return '$file descargado';
  }

  @override
  String get historyPreviousDay => 'Día anterior';

  @override
  String get historyNextDay => 'Día siguiente';

  @override
  String get historyToday => 'Hoy';

  @override
  String get historyExportCsv => 'Exportar como CSV';

  @override
  String get historySelectTable => 'Elegir mesa';

  @override
  String get historyTime => 'Hora';

  @override
  String historyAmount(String currency) {
    return 'Importe ($currency)';
  }

  @override
  String get historyClearFilters => 'Borrar filtros';

  @override
  String get historyEmpty => 'No se enviaron pedidos este día.';

  @override
  String get historyNoMatch => 'Ningún pedido coincide con los filtros.';

  @override
  String get historyNoTables => 'No hay mesas activas.';

  @override
  String historyTicketFailed(String error) {
    return 'Ticket fallido: $error';
  }

  @override
  String historyTicketUnclear(String error) {
    return 'Ticket dudoso: $error';
  }

  @override
  String historyTicketWaiting(String error) {
    return 'Ticket en espera: $error';
  }

  @override
  String get historyNotInvoiced => 'sin facturar';

  @override
  String get historyTicketFailedShort => 'Ticket fallido';

  @override
  String get historyTicketUnclearShort => 'Ticket dudoso';

  @override
  String get historyPrinting => 'Imprimiendo';

  @override
  String get tablePickerAll => 'Todas';

  @override
  String get tablePickerFavorite => 'Grupo favorito';

  @override
  String get tablePickerMakeFavorite => 'Marcar este grupo como favorito';

  @override
  String get menuEmpty => 'El menú está vacío.';

  @override
  String get menuAll => 'Todo';

  @override
  String get menuProductsPerRow => 'Productos por fila';

  @override
  String get menuAuto => 'Auto';

  @override
  String menuDuration(String minutes) {
    return '$minutes min';
  }

  @override
  String get customerTitle => 'Cliente';

  @override
  String get customerSearchHint => 'Nombre, número, teléfono o e-mail';

  @override
  String get customerNoneFound => 'No se encontraron clientes.';

  @override
  String customerNumberShort(String number) {
    return 'N.º $number';
  }

  @override
  String get customerNew => 'Nuevo cliente';

  @override
  String get customerFirstName => 'Nombre';

  @override
  String get customerLastName => 'Apellido';

  @override
  String get customerPhone => 'Teléfono';

  @override
  String get customerEmail => 'E-mail';

  @override
  String get customerStreet => 'Calle';

  @override
  String get customerPostalCode => 'Código postal';

  @override
  String get customerCity => 'Ciudad';

  @override
  String get customerNote => 'Nota';

  @override
  String get customerNameRequired => 'Se requiere nombre o apellido';

  @override
  String customerEditTitle(String name) {
    return 'Editar $name';
  }

  @override
  String get customerDuplicateTitle => 'Este cliente quizá ya existe';

  @override
  String get customerDuplicateHint =>
      'Toque un cliente para usarlo o cree uno nuevo de todos modos.';

  @override
  String get customerCreateAnyway => 'Crear de todos modos';

  @override
  String get customerShowInactive => 'Mostrar clientes inactivos';

  @override
  String get customerInactive => 'inactivo';

  @override
  String customerDeleteTitle(String name) {
    return '¿Eliminar $name?';
  }

  @override
  String get customerDeleteText =>
      'Un cliente sin pedidos se elimina. Un cliente con pedidos se anonimiza: se eliminan el nombre y los datos de contacto; las facturas emitidas conservan su copia durante el plazo de conservación.';

  @override
  String get customerAnonymized => 'Cliente anonimizado';

  @override
  String customerSaved(String name) {
    return '$name guardado';
  }

  @override
  String get customerDeactivate => 'Desactivar';

  @override
  String get customerReactivate => 'Reactivar';

  @override
  String get customerExport => 'Exportar datos';

  @override
  String customerNumberLine(String number) {
    return 'Cliente n.º $number';
  }

  @override
  String get customerInvoices => 'Facturas';

  @override
  String customerRevenue(String currency, String amount) {
    return 'Ingresos $currency $amount';
  }

  @override
  String get customerNoInvoices => 'Aún no hay facturas.';

  @override
  String get invoiceStatusOpen => 'abierta';

  @override
  String get invoiceStatusPaid => 'pagada';

  @override
  String get invoiceStatusCancelled => 'anulada';

  @override
  String get invoicesFilterAll => 'todas';

  @override
  String get invoicesPrevMonth => 'Mes anterior';

  @override
  String get invoicesNextMonth => 'Mes siguiente';

  @override
  String get invoicesSearchHint => 'Número o cliente';

  @override
  String get invoicesEmpty => 'No hay facturas.';

  @override
  String get invoiceMonthJanuary => 'enero';

  @override
  String get invoiceMonthFebruary => 'febrero';

  @override
  String get invoiceMonthMarch => 'marzo';

  @override
  String get invoiceMonthApril => 'abril';

  @override
  String get invoiceMonthMay => 'mayo';

  @override
  String get invoiceMonthJune => 'junio';

  @override
  String get invoiceMonthJuly => 'julio';

  @override
  String get invoiceMonthAugust => 'agosto';

  @override
  String get invoiceMonthSeptember => 'septiembre';

  @override
  String get invoiceMonthOctober => 'octubre';

  @override
  String get invoiceMonthNovember => 'noviembre';

  @override
  String get invoiceMonthDecember => 'diciembre';

  @override
  String get invoiceReason => 'Motivo';

  @override
  String get invoiceMarkedPaid => 'Marcada como pagada';

  @override
  String invoiceCancelTitle(String number) {
    return '¿Anular la factura $number?';
  }

  @override
  String get invoiceCancelAction => 'Anular factura';

  @override
  String get invoiceCancelled => 'Factura anulada';

  @override
  String invoiceUndoTitle(String number) {
    return '¿Volver a abrir $number?';
  }

  @override
  String get invoiceUndoPayment => 'Deshacer pago';

  @override
  String get invoicePaymentRemoved => 'Pago eliminado';

  @override
  String get invoiceTitle => 'Factura';

  @override
  String invoiceTitleNumber(String number) {
    return 'Factura $number';
  }

  @override
  String invoiceCancelledBy(String name, String reason) {
    return 'Anulada por $name: $reason';
  }

  @override
  String invoiceCancelledReason(String reason) {
    return 'Anulada: $reason';
  }

  @override
  String invoiceTotal(String currency) {
    return 'Total $currency';
  }

  @override
  String invoiceVatNumber(String uid) {
    return 'N.º IVA $uid';
  }

  @override
  String invoiceVatRow(String rate, String vat, String net) {
    return 'IVA $rate %: $vat (neto $net)';
  }

  @override
  String invoicePaidOn(String date, String method, String user) {
    return 'Pagada el $date con $method (registrado por $user)';
  }

  @override
  String invoiceRemovedPayment(
    String method,
    String date,
    String reason,
    String user,
  ) {
    return 'Pago eliminado: $method, $date – $reason ($user)';
  }

  @override
  String get invoiceNoReceipt =>
      'Ningún ticket impreso: ninguna impresora tiene los tickets activados';

  @override
  String get invoiceCopySent => 'Copia enviada a la impresora de tickets';

  @override
  String invoiceSaved(String name) {
    return '$name guardado';
  }

  @override
  String get invoicePrintCopy => 'Imprimir copia';

  @override
  String get invoiceDownloadPdf => 'Descargar PDF';

  @override
  String get invoiceMarkPaid => 'Marcar como pagada';

  @override
  String get paymentCash => 'Efectivo';

  @override
  String get paymentCard => 'Tarjeta';

  @override
  String get paymentTwint => 'TWINT';

  @override
  String get paymentBankTransfer => 'Transferencia';

  @override
  String get invoiceWithoutCustomer => 'Sin cliente';

  @override
  String get invoiceReceiptPrinted => 'Ticket impreso';

  @override
  String get invoiceReceiptWaiting => 'Ticket en espera';

  @override
  String invoiceReceiptWaitingReason(String reason) {
    return 'Ticket en espera: $reason';
  }

  @override
  String get invoiceReceiptPrinting => 'Imprimiendo ticket';

  @override
  String get invoiceReceiptUnclear =>
      'Ticket incierto: revise el ticket e imprima una copia si es necesario';

  @override
  String invoiceReceiptFailed(String error) {
    return 'Error del ticket: $error';
  }

  @override
  String get invoiceReceiptUnknownError => 'error desconocido';

  @override
  String invoiceReceiptOnPrinter(String printer, String status) {
    return '$printer: $status';
  }

  @override
  String get adminMenuAddCategory => 'Añadir categoría';

  @override
  String get adminMenuRenameCategory => 'Cambiar nombre de la categoría';

  @override
  String adminMenuDeleteItemTitle(String name) {
    return '¿Eliminar $name?';
  }

  @override
  String adminMenuDeleteItemText(String item, String items) {
    return 'El elemento se elimina definitivamente de $items. Solo es posible si nunca se ha pedido.';
  }

  @override
  String adminMenuAddItem(String item, String items) {
    return 'Añadir a $items';
  }

  @override
  String adminMenuInactiveHint(String itemsLower, String items) {
    return 'Los elementos inactivos de $items no se ofrecen al tomar pedidos';
  }

  @override
  String get adminMenuCategories => 'Categorías';

  @override
  String get adminMenuRename => 'Cambiar nombre';

  @override
  String get adminMenuStart => 'Añada una categoría para empezar.';

  @override
  String get adminMenuCategoryEmpty =>
      'Aún no hay elementos en esta categoría.';

  @override
  String get adminMenuInactive => 'inactivo';

  @override
  String adminMenuCannotDelete(String name) {
    return 'No se puede eliminar $name';
  }

  @override
  String get adminMenuDeactivateInstead => 'Desactivar en su lugar';

  @override
  String get adminMenuName => 'Nombre';

  @override
  String get adminMenuReplaceImage => 'Reemplazar imagen';

  @override
  String get adminMenuChooseImage => 'Elegir imagen';

  @override
  String get adminMenuRemoveImage => 'Quitar imagen';

  @override
  String get adminMenuImageFormats => 'JPEG, PNG o WebP, máx. 5 MB';

  @override
  String get adminMenuTileColour => 'Color de la ficha sin imagen';

  @override
  String adminMenuEditItem(String name) {
    return 'Editar $name';
  }

  @override
  String get adminMenuPrice => 'Precio';

  @override
  String get adminMenuDuration => 'Duración (opcional)';

  @override
  String get adminMenuMinutes => 'min';

  @override
  String get adminMenuVatRate => 'Tipo de IVA';

  @override
  String get adminMenuCategory => 'Categoría';

  @override
  String get adminMenuDescription => 'Descripción breve (opcional)';

  @override
  String get adminMenuActive => 'Activo';

  @override
  String get adminMenuColourAutomatic => 'Automático';

  @override
  String adminMenuColourNumber(int number) {
    return 'Color $number';
  }

  @override
  String staffPinWasReset(String name) {
    return 'El PIN de $name se ha restablecido';
  }

  @override
  String get staffAdd => 'Añadir personal';

  @override
  String staffRoleInText(String roleLower, String role) {
    return '$role';
  }

  @override
  String get staffInactive => 'inactivo';

  @override
  String get staffResetPin => 'Restablecer PIN';

  @override
  String staffEdit(String name) {
    return 'Editar $name';
  }

  @override
  String get staffUsername => 'Usuario';

  @override
  String get staffDisplayName => 'Nombre visible';

  @override
  String get staffPin => 'PIN (4–8 dígitos)';

  @override
  String get staffStationPrinters => 'Impresoras que muestra esta estación';

  @override
  String get staffActive => 'Activo';

  @override
  String get staffInactiveHint =>
      'El personal inactivo no puede iniciar sesión';

  @override
  String staffResetPinFor(String name) {
    return 'Restablecer el PIN de $name';
  }

  @override
  String get staffNewPin => 'Nuevo PIN (4–8 dígitos)';

  @override
  String get roleAdmin => 'Admin';

  @override
  String get roleStation => 'Estación';

  @override
  String adminTablesDeleteGroupTitle(String name) {
    return '¿Eliminar el grupo $name?';
  }

  @override
  String get adminTablesDeleteGroupText => 'Sus mesas se conservan sin grupo.';

  @override
  String adminTablesDeleteTitle(String number) {
    return '¿Eliminar la mesa $number?';
  }

  @override
  String get adminTablesDeleteText =>
      'Los pedidos ya enviados conservan su número de mesa.';

  @override
  String adminTablesDeleteCount(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '$count mesas',
      one: '1 mesa',
    );
    return '¿Eliminar $_temp0?';
  }

  @override
  String get adminTablesNoGroup => 'Sin grupo';

  @override
  String adminTablesCount(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '$count mesas',
      one: '1 mesa',
      zero: 'Sin mesas',
    );
    return '$_temp0';
  }

  @override
  String get adminTablesMoveUp => 'Subir';

  @override
  String get adminTablesMoveDown => 'Bajar';

  @override
  String get adminTablesDeleteGroup => 'Eliminar grupo';

  @override
  String get adminTablesCollapse => 'Contraer';

  @override
  String get adminTablesExpand => 'Expandir';

  @override
  String get adminTablesCollapseAll => 'Contraer todo';

  @override
  String get adminTablesExpandAll => 'Expandir todo';

  @override
  String adminTablesTable(String number) {
    return 'Mesa $number';
  }

  @override
  String get adminTablesInactive => 'inactiva';

  @override
  String get adminTablesSelectHint =>
      'Toque mesas o un grupo para seleccionarlas';

  @override
  String get adminTablesSelect => 'Seleccionar';

  @override
  String get adminTablesAddGroup => 'Añadir grupo';

  @override
  String adminTablesSelected(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '$count seleccionadas',
      one: '1 seleccionada',
    );
    return '$_temp0';
  }

  @override
  String adminTablesDeleteSelected(int count) {
    return 'Eliminar $count';
  }

  @override
  String get adminTablesAdd => 'Añadir mesa';

  @override
  String get adminTablesEmpty =>
      'Aún no hay mesas. Hasta que añada alguna, el personal escribe la mesa a mano.';

  @override
  String adminTablesEdit(String number) {
    return 'Editar mesa $number';
  }

  @override
  String get adminTablesNumber => 'Número';

  @override
  String get adminTablesNumberHelper => 'Se muestra en pedidos y comandas';

  @override
  String get adminTablesNameOptional => 'Nombre (opcional)';

  @override
  String get adminTablesNameHint => 'p. ej. Ventana terraza';

  @override
  String get adminTablesGroup => 'Grupo';

  @override
  String get adminTablesActive => 'Activa';

  @override
  String get adminTablesInactiveHint =>
      'Las mesas inactivas se ocultan al personal';

  @override
  String adminTablesRenameGroup(String name) {
    return 'Cambiar nombre del grupo $name';
  }

  @override
  String get adminTablesName => 'Nombre';

  @override
  String get adminTablesGroupNameHint => 'p. ej. Fila 1 o Terraza';

  @override
  String get printerNoUsbConnected =>
      'No hay ninguna impresora USB conectada a este dispositivo';

  @override
  String get printerWhichUsb => '¿Qué impresora USB?';

  @override
  String printerPairedWithDevice(String name) {
    return '$name está vinculada a este dispositivo';
  }

  @override
  String get printerUsbPrinters => 'Impresoras USB';

  @override
  String get printerUsbOnThisDevice => 'Impresora USB en este dispositivo';

  @override
  String get printerUsbPrintersOnThisDevice =>
      'Impresoras USB en este dispositivo';

  @override
  String get printerUsbNone =>
      'Aún no hay impresoras USB conectadas o permitidas';

  @override
  String printerPairedName(String name) {
    return 'Vinculada: $name';
  }

  @override
  String get printerUsbKeepRunning =>
      'Las impresoras USB vinculadas imprimen automáticamente mientras esta app está abierta. Mantenga la app en primer plano; las pestañas ocultas pueden retrasar la impresión.';

  @override
  String get printerOpenBridge => 'Abrir el puente de impresión';

  @override
  String printerTestSent(String name) {
    return 'Impresión de prueba enviada a $name';
  }

  @override
  String printerTestFailed(String name, String error) {
    return 'Falló la impresión de prueba en $name: $error';
  }

  @override
  String get printerAdd => 'Añadir impresora';

  @override
  String get printerFindInNetwork => 'Buscar impresoras en la red';

  @override
  String get printerNeedsDevice =>
      'Para imprimir se necesita un dispositivo en el local';

  @override
  String get printerCloudHint =>
      'Esta instalación funciona en la nube y no puede buscar impresoras de red. Las impresoras USB vinculadas a un dispositivo en marcha siguen disponibles y se pueden probar aquí.';

  @override
  String printerNotPrinted(String categories) {
    return 'No se imprimen: $categories';
  }

  @override
  String get printerNotPrintedHint =>
      'Ninguna impresora activa imprime estas categorías. Asígnelas a una impresora si se necesitan sus comandas.';

  @override
  String get printerInactive => 'inactiva';

  @override
  String get printerPairedHere => 'Vinculada a este dispositivo';

  @override
  String get printerPairedElsewhere => 'Vinculada a otro dispositivo';

  @override
  String get printerStationNeverConnected => 'nunca conectada';

  @override
  String printerStationLastSeen(String time) {
    return 'último contacto $time';
  }

  @override
  String printerStatusLine(String status) {
    return 'Estado: $status';
  }

  @override
  String get printerStateReady => 'lista';

  @override
  String get printerStateOffline => 'sin conexión';

  @override
  String get printerStatePaperEnd => 'sin papel';

  @override
  String get printerStateCoverOpen => 'tapa abierta';

  @override
  String get printerStatePaperNearEnd => 'poco papel';

  @override
  String get printerStateUnknown => 'desconocido';

  @override
  String get printerTest => 'Probar';

  @override
  String printerPrintsTickets(String categories) {
    return 'Comandas: $categories';
  }

  @override
  String get printerNoCategories => 'ninguna categoría';

  @override
  String get printerReceipts => 'Recibos';

  @override
  String get printerPrintsNothing => 'No imprime nada';

  @override
  String printerEdit(String name) {
    return 'Editar $name';
  }

  @override
  String get printerName => 'Nombre';

  @override
  String get printerNameHint => 'p. ej. Cocina';

  @override
  String get printerTickets => 'Comandas';

  @override
  String get printerTicketsHint =>
      'Imprime las líneas de las categorías elegidas';

  @override
  String get printerReceiptsHint => 'Imprime los recibos de las facturas';

  @override
  String get printerActive => 'Activa';

  @override
  String printerConnectionValue(String connection) {
    return 'Conexión: $connection';
  }

  @override
  String get printerConnectionFromNewerApp =>
      'Configurada con una app más reciente; se mantiene igual.';

  @override
  String get printerConnection => 'Conexión';

  @override
  String get printerConnectionEscpos => 'ESC/POS en la red';

  @override
  String get printerConnectionUsb => 'USB en un dispositivo';

  @override
  String get printerAddress => 'Dirección';

  @override
  String get printerAddressHint => 'p. ej. 192.168.1.50';

  @override
  String get printerDeviceId => 'ID de dispositivo ePOS';

  @override
  String get printerPort => 'Puerto';

  @override
  String get printerUsbOnADevice => 'Impresora USB en un dispositivo';

  @override
  String get printerUsbBridgeHint =>
      'Imprime mientras la pantalla Puente de impresión esté abierta en ese dispositivo.';

  @override
  String get printerPairAgain => 'Vincular de nuevo';

  @override
  String get printerPaperWidth => 'Ancho del papel';

  @override
  String get printerPaper80 => '80 mm (48 caracteres)';

  @override
  String get printerPaper58 => '58 mm (32 caracteres)';

  @override
  String get printerAddressPublic =>
      'Esta dirección no está en una red local. Compruebe si hay un error, p. ej. 192.1.168.x en lugar de 192.168.1.x.';

  @override
  String printerAddressInUse(String names, int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: 'usan',
      one: 'usa',
    );
    return '$names ya $_temp0 esta dirección.';
  }

  @override
  String get printerNoCategoriesYet =>
      'Aún no hay categorías. Créelas primero en el menú.';

  @override
  String printerDeleteTitle(String name) {
    return '¿Eliminar $name?';
  }

  @override
  String get printerDeleteText =>
      'Las comandas ya impresas conservan su nombre. Sus categorías dejan de imprimirse salvo que otra impresora las tenga.';

  @override
  String printerAddedAs(String name) {
    return 'Añadida como $name';
  }

  @override
  String get printerEposReady => 'ePOS-Print lista';

  @override
  String get printerEscposReady => 'ESC/POS lista (puerto 9100)';

  @override
  String get printerEposOff =>
      'Impresora Epson, ePOS-Print desactivado: actívelo en su configuración web y vuelva a buscar';

  @override
  String get printerOpenSetup => 'Abrir configuración';

  @override
  String get printerNotAnswering => 'No responde';

  @override
  String get printerNotEpson => 'No es una impresora Epson';

  @override
  String get printerReasonNoConnection => 'sin conexión';

  @override
  String get printerReasonNoAnswerInTime => 'sin respuesta a tiempo';

  @override
  String get printerReasonNotEpson => 'no es una impresora Epson';

  @override
  String get printerNetwork => 'Red';

  @override
  String get printerNetworkHint =>
      'Red de este dispositivo, p. ej. 192.168.1, o la dirección de una impresora';

  @override
  String get printerSearch => 'Buscar';

  @override
  String printerSearchSlow(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '$count respondieron lentamente',
      one: '1 respondió lentamente',
    );
    return '$_temp0';
  }

  @override
  String printerSearchChecked(String address, String seconds) {
    return '$address comprobada en $seconds s';
  }

  @override
  String printerSearchSearched(String network, String seconds) {
    return '$network.x buscada en $seconds s';
  }

  @override
  String get printerFindPrinters => 'Buscar impresoras';

  @override
  String get printerSearching => 'Buscando… no se imprime nada';

  @override
  String printerSearchEmpty(String network) {
    return 'No se encontraron impresoras en $network.x.';
  }

  @override
  String get printerFixedIpHint =>
      'Reserve una IP fija para cada impresora en el router, para que su dirección no cambie.';

  @override
  String printerOpenTicketsDeleteTitle(String name) {
    return 'Eliminar $name';
  }

  @override
  String printerOpenTicketsDeactivateTitle(String name) {
    return 'Desactivar $name';
  }

  @override
  String printerOpenTicketsCount(String name, int count, int unclear) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '$count comandas pendientes',
      one: '1 comanda pendiente',
    );
    String _temp1 = intl.Intl.pluralLogic(
      unclear,
      locale: localeName,
      other: ' ($unclear dudosas)',
      one: ' (1 dudosa)',
      zero: '',
    );
    return '$name tiene $_temp0$_temp1.';
  }

  @override
  String get printerOpenTicketsBeforeDelete =>
      'Antes de eliminarla, elija qué hacer con ellas.';

  @override
  String get printerOpenTicketsBeforeDeactivate =>
      'Una impresora inactiva no imprime nada: elija qué hacer con ellas.';

  @override
  String get printerRedirectTo => 'Redirigir a';

  @override
  String get printerRedirectHint =>
      'Redirigir: las comandas en espera se imprimen allí con su nombre y los números siguientes. Las comandas dudosas pasan allí sin imprimirse; sus estaciones preguntan si se imprimieron.';

  @override
  String get printerOnlyDiscard =>
      'No hay otra impresora activa, así que las comandas solo se pueden descartar.';

  @override
  String get printerDiscardHintDelete =>
      'Descartar: las comandas en espera se marcan como fallidas con «impresora eliminada».';

  @override
  String printerDiscardHintDeactivate(String name) {
    return 'Descartar: las comandas en espera se marcan como fallidas con «ninguna impresora activa». Las comandas dudosas se quedan en $name.';
  }

  @override
  String get printerUnclearCannotDiscard =>
      'Las comandas dudosas no se pueden descartar: elija una impresora de destino o resuélvalas primero en la estación.';

  @override
  String get printerDiscard => 'Descartar';

  @override
  String get printerRedirect => 'Redirigir';

  @override
  String get featureTables => 'Mesas';

  @override
  String get featureStations => 'Estaciones';

  @override
  String get featureCustomers => 'Clientes';

  @override
  String get featureInvoices => 'Facturas';

  @override
  String get featureSalesReport => 'Informe de ventas';

  @override
  String get featureInventory => 'Inventario';

  @override
  String get featureHelpTables =>
      'Los pedidos pertenecen a una mesa; gestión de mesas';

  @override
  String get featureHelpStations =>
      'Cuentas de estación con su vista de tickets';

  @override
  String get featureHelpCustomers =>
      'Fichas de clientes; los pedidos pueden tener un cliente';

  @override
  String get featureHelpInvoices =>
      'Facturas, recibos y PDF, con o sin cliente';

  @override
  String get featureHelpSalesReport =>
      'Informe mensual de ventas y exportación a Excel';

  @override
  String get featureHelpInventory =>
      'Existencias por artículo, artículos agotados, entradas de mercancía y recuentos';

  @override
  String featureNeeds(String feature) {
    return 'Requiere $feature';
  }

  @override
  String featureSwitchOffFirst(String feature) {
    return 'Desactive primero $feature';
  }

  @override
  String featureSwitchOffTitle(String feature) {
    return '¿Desactivar $feature?';
  }

  @override
  String get featureSwitchOffMessage =>
      'Sus funciones se ocultan en todos los dispositivos, pero se conservan todos los datos. Puede volver a activarla en cualquier momento.';

  @override
  String get featureSwitchOffAction => 'Desactivar';

  @override
  String get templateEvent => 'Evento';

  @override
  String get templateRestaurant => 'Restaurante';

  @override
  String get templateSalon => 'Salón';

  @override
  String get templateCounter => 'Venta en mostrador';

  @override
  String get templateCustom => 'Personalizado';

  @override
  String templateApplyTitle(String template) {
    return '¿Aplicar la plantilla $template?';
  }

  @override
  String get templateApplyMessage =>
      'Establece las funciones y los términos de esta plantilla. Los datos como pedidos, facturas y clientes no cambian. Todos los dispositivos muestran las nuevas funciones tras su próxima actualización.';

  @override
  String get templateApplyAction => 'Aplicar';

  @override
  String get languageTitle => 'Idioma';

  @override
  String get languageHelp =>
      'El idioma de las aplicaciones, tickets y facturas de este negocio. Se aplica al guardar.';

  @override
  String get languageReadOnlyHelp =>
      'Solo un administrador puede cambiar el idioma.';

  @override
  String settingsLoggedInAs(String name) {
    return 'Sesión iniciada como $name';
  }

  @override
  String get settingsFieldBusinessName => 'Nombre del negocio';

  @override
  String get settingsFieldStreet => 'Calle';

  @override
  String get settingsFieldPostalCode => 'Código postal';

  @override
  String get settingsFieldCity => 'Ciudad';

  @override
  String get settingsFieldPhone => 'Teléfono';

  @override
  String get settingsFieldEmail => 'Correo electrónico';

  @override
  String get settingsFieldWebsite => 'Sitio web';

  @override
  String get settingsFieldIban => 'IBAN';

  @override
  String get settingsFieldAccountHolder => 'Titular de la cuenta';

  @override
  String get settingsFieldVatUid => 'Número de IVA (UID)';

  @override
  String get settingsSaved => 'Ajustes guardados';

  @override
  String get settingsLogoTitle => 'Logotipo';

  @override
  String get settingsLogoHelp =>
      'PNG, JPEG o WebP, como máximo 5 MB. Aparece en el PDF A4 de las facturas emitidas a partir de ahora. En papel se imprime en blanco y negro; una versión en blanco y negro se imprime mejor.';

  @override
  String get settingsLogoUpload => 'Subir logotipo';

  @override
  String get settingsLogoReplace => 'Reemplazar';

  @override
  String get settingsLogoRemove => 'Quitar';

  @override
  String get settingsLogoOnTickets => 'Logotipo en los tickets';

  @override
  String get settingsLogoOnTicketsHelp =>
      'Los tickets de cocina, barra y ANULACIÓN imprimen el logotipo bajo el número del ticket. Compruébelo con una impresión de prueba.';

  @override
  String get settingsLogoOnReceipts => 'Logotipo en los recibos';

  @override
  String get settingsLogoOnReceiptsHelp =>
      'Los recibos de factura imprimen el logotipo encima del nombre del negocio.';

  @override
  String get settingsTermsSaved => 'Términos guardados';

  @override
  String get settingsTemplateTitle => 'Plantilla de negocio';

  @override
  String settingsTemplateCurrent(String template) {
    return 'Actual: $template. Una plantilla define funciones y términos; puede ajustarlos después.';
  }

  @override
  String get settingsFeaturesTitle => 'Funciones';

  @override
  String get settingsTermsTitle => 'Términos';

  @override
  String get settingsTermsHelp =>
      'Cómo las aplicaciones llaman a estas cosas. Los roles guardados no cambian.';

  @override
  String get settingsTermWaiter => 'Rol de camarero';

  @override
  String get settingsTermItems => 'Artículos del menú';

  @override
  String get settingsTermSend => 'Envío de un pedido';

  @override
  String get settingsTermsSave => 'Guardar términos';

  @override
  String get settingsCurrencyTitle => 'Moneda';

  @override
  String get settingsCurrencyHelp =>
      'Se usa en toda la aplicación, facturas, recibos e informes. Los importes tienen dos decimales; no se realiza conversión de moneda.';

  @override
  String get settingsCurrencyLocked =>
      'Bloqueada tras enviar el primer pedido para proteger los pedidos y facturas existentes.';

  @override
  String get settingsCurrencyChoose => 'Elegir moneda';

  @override
  String get settingsCurrencySearch => 'Buscar monedas';

  @override
  String get settingsCurrencyNone => 'No se encontraron monedas';

  @override
  String get settingsDetailsTitle => 'Datos del negocio';

  @override
  String get settingsDetailsHelp =>
      'Aparecen en cada factura. Nombre, calle, código postal y ciudad son obligatorios.';

  @override
  String get settingsDetailsHelpNoInvoices =>
      'Solo se necesitan con las facturas activadas.';

  @override
  String get settingsVat => 'Mostrar IVA en las facturas';

  @override
  String get settingsVatHelp =>
      'Se aplica a las facturas emitidas a partir de ahora.';

  @override
  String get reportPrevMonth => 'Mes anterior';

  @override
  String get reportNextMonth => 'Mes siguiente';

  @override
  String get reportDateRange => 'Periodo';

  @override
  String get reportExcel => 'Excel';

  @override
  String reportSaved(String name) {
    return '$name guardado';
  }

  @override
  String get reportTabDays => 'Días';

  @override
  String get reportTabServices => 'Servicios';

  @override
  String get reportTabCustomers => 'Clientes';

  @override
  String reportInvoiceCount(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '$count facturas',
      one: '1 factura',
    );
    return '$_temp0';
  }

  @override
  String reportCustomerNumber(String number, String invoices) {
    return 'N.º $number · $invoices';
  }

  @override
  String reportRevenue(String currency) {
    return 'Ingresos $currency';
  }

  @override
  String get reportInvoices => 'Facturas';

  @override
  String reportPaid(String currency) {
    return 'Pagado $currency';
  }

  @override
  String reportOpen(String currency) {
    return 'Pendiente $currency';
  }

  @override
  String reportPaidBy(String methods) {
    return 'Pagado con: $methods';
  }

  @override
  String reportVat(
    String rate,
    String currency,
    String vat,
    String net,
    String gross,
  ) {
    return 'IVA $rate %: $currency $vat (neto $currency $net, bruto $currency $gross)';
  }

  @override
  String get reportMethodCash => 'Efectivo';

  @override
  String get reportMethodCard => 'Tarjeta';

  @override
  String get reportMethodTwint => 'TWINT';

  @override
  String get reportMethodBankTransfer => 'Transferencia bancaria';

  @override
  String get exportTitle => 'Exportar pedidos como CSV';

  @override
  String exportFrom(String date) {
    return 'Desde $date';
  }

  @override
  String exportTo(String date) {
    return 'Hasta $date';
  }

  @override
  String get exportStatusSent => 'Enviados';

  @override
  String get exportStatusVoided => 'Anulados';

  @override
  String get exportStatusAll => 'Todos';

  @override
  String get exportDownload => 'Descargar';

  @override
  String get printerUsbUnsupported =>
      'Las impresoras USB necesitan Chrome o Edge en un ordenador, o la app de Android.';

  @override
  String get authTrialEnded =>
      'El período de prueba de este negocio ha terminado. La persona de contacto ha recibido un correo con los siguientes pasos.';

  @override
  String get authRegisterBusiness => 'Registrar un nuevo negocio';

  @override
  String trialDaysLeft(int days, String date) {
    String _temp0 = intl.Intl.pluralLogic(
      days,
      locale: localeName,
      other: 'Quedan $days días de prueba, hasta el $date',
      one: 'Queda 1 día de prueba, hasta el $date',
      zero: 'Último día de prueba: $date',
    );
    return '$_temp0';
  }

  @override
  String get trialDetailsByEmail => 'Los detalles se enviaron por correo.';

  @override
  String get trialRequestLicense => 'Solicitar una licencia';

  @override
  String get homeSectionInventory => 'Inventario';

  @override
  String inventoryLowCount(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '$count artículos bajos',
      one: '1 artículo bajo',
      zero: 'Ningún artículo bajo',
    );
    return '$_temp0';
  }

  @override
  String get inventoryFilterLow => 'Existencias bajas';

  @override
  String get inventoryJournal => 'Registro';

  @override
  String get inventoryNotTracked => 'Sin control de existencias';

  @override
  String inventoryStock(String stock) {
    return 'Existencias $stock';
  }

  @override
  String inventoryStockMin(String stock, String min) {
    return 'Existencias $stock · mínimo $min';
  }

  @override
  String get inventoryLow => 'Bajo';

  @override
  String get inventoryEmpty => 'Todavía no hay artículos';

  @override
  String get inventoryNoLowItems => 'Ningún artículo está bajo';

  @override
  String get inventorySelectItem => 'Elige un artículo';

  @override
  String get inventoryTrack => 'Controlar existencias';

  @override
  String get inventoryUntrack => 'Dejar de controlar';

  @override
  String inventoryUntrackTitle(String item) {
    return '¿Dejar de controlar $item?';
  }

  @override
  String get inventoryUntrackMessage =>
      'El artículo vuelve a ser ilimitado. El registro se conserva; para controlarlo de nuevo hace falta unas existencias iniciales nuevas.';

  @override
  String get inventoryEditMin => 'Existencias mínimas';

  @override
  String get inventoryReceipt => 'Entrada de mercancía';

  @override
  String get inventoryCount => 'Recuento';

  @override
  String get inventoryStartStock => 'Existencias iniciales';

  @override
  String get inventoryMinOptional => 'Existencias mínimas (opcional)';

  @override
  String get inventoryQty => 'Unidades';

  @override
  String get inventoryNoteOptional => 'Nota (opcional)';

  @override
  String get inventoryCounted => 'Existencias contadas';

  @override
  String get inventoryReason => 'Motivo';

  @override
  String get inventoryReasonRequired => 'Introduce un motivo';

  @override
  String inventoryWholeNumber(String min) {
    return 'Introduce un número entero de $min a 99 999';
  }

  @override
  String get inventoryKindStart => 'Inicio del control';

  @override
  String get inventoryKindReceipt => 'Entrada de mercancía';

  @override
  String get inventoryKindCount => 'Recuento';

  @override
  String get inventoryKindSale => 'Venta';

  @override
  String get inventoryKindCancel => 'Anulación';

  @override
  String inventoryOrderRef(String id) {
    return 'Pedido $id';
  }

  @override
  String inventoryJournalOf(String item) {
    return 'Registro: $item';
  }

  @override
  String get inventoryJournalAll => 'Registro de todos los artículos';

  @override
  String get inventoryNoMovements => 'No hay entradas en este período';

  @override
  String get menuSoldOut => 'Agotado';

  @override
  String orderStockLeft(String count) {
    return 'quedan $count';
  }

  @override
  String inventoryReserved(String reserved) {
    return '$reserved reservados';
  }

  @override
  String get inventoryGuestSale => 'Pedido de cliente';

  @override
  String get featureSelfOrdering => 'Autopedido';

  @override
  String get featureHelpSelfOrdering =>
      'Los clientes piden y pagan por sí mismos con un código QR o en un monitor de pedidos';

  @override
  String get featureSelfOrderingUnavailable =>
      'No disponible: el autopedido solo existe en instalaciones alojadas';

  @override
  String get paymentProviderTitle => 'Pago en línea';

  @override
  String get paymentProviderHelp =>
      'Los clientes pagan los autopedidos con su propia cuenta de comercio Payrexx. Los reembolsos se hacen en el panel de Payrexx.';

  @override
  String get paymentProviderName => 'Proveedor';

  @override
  String get paymentProviderInstance => 'Nombre de la instancia';

  @override
  String get paymentProviderSecret => 'Secreto de la API';

  @override
  String get paymentProviderSecretSaved =>
      'Secreto guardado. Déjelo vacío para conservarlo.';

  @override
  String get paymentProviderTest => 'Probar credenciales';

  @override
  String get paymentProviderTestOk =>
      'El proveedor de pago aceptó las credenciales';

  @override
  String get paymentProviderSaved => 'Proveedor de pago guardado';

  @override
  String get adminTablesQrDownload => 'Códigos QR';

  @override
  String get adminTablesQrRegenerate => 'Nuevo código QR';

  @override
  String adminTablesQrRegenerateTitle(String number) {
    return '¿Nuevo código QR para la mesa $number?';
  }

  @override
  String get adminTablesQrRegenerateText =>
      'El código QR impreso de esta mesa deja de funcionar de inmediato. Imprima y coloque la nueva tarjeta.';

  @override
  String adminTablesQrRegenerated(String number) {
    return 'La mesa $number tiene un nuevo código QR';
  }

  @override
  String get counterOrderingTitle => 'Pedidos en el mostrador';

  @override
  String get counterOrderingHelp =>
      'Los clientes escanean la tarjeta QR o piden en una pantalla de la tienda y recogen en el mostrador.';

  @override
  String get counterOrderingQrDownload => 'Descargar código QR';

  @override
  String get counterOrderingMonitor => 'Abrir pantalla de pedidos';

  @override
  String get guestTitle => 'Pedir';

  @override
  String guestTable(String number) {
    return 'Mesa $number';
  }

  @override
  String get guestCounterPickup => 'Recoger en el mostrador';

  @override
  String get guestStateNotAvailable =>
      'El autopedido no está disponible en este momento, por favor pida al personal';

  @override
  String get guestStateInvalidCode =>
      'Este código QR ya no es válido, por favor pida al personal';

  @override
  String get guestStateScanTableCode =>
      'Por favor escanee el código QR de su mesa';

  @override
  String get guestStateOrderWithStaff => 'Por favor pida al personal';

  @override
  String get guestAdd => 'Añadir';

  @override
  String get guestSoldOut => 'Agotado';

  @override
  String get guestCart => 'Su pedido';

  @override
  String get guestCartEmpty => 'Su pedido está vacío';

  @override
  String get guestTotal => 'Total';

  @override
  String get guestName => 'Su nombre';

  @override
  String get guestNameRequired => 'Introduzca su nombre';

  @override
  String get guestNote => 'Nota';

  @override
  String get guestNoteHint => 'p. ej. sin aceitunas';

  @override
  String get guestAddNote => 'Añadir nota';

  @override
  String get guestEditNote => 'Cambiar nota';

  @override
  String guestPay(String amount) {
    return 'Pagar $amount';
  }

  @override
  String guestToCart(int count, String amount) {
    return 'A su pedido ($count) · $amount';
  }

  @override
  String get guestPaymentCancelled =>
      'El pago se canceló. Su pedido sigue aquí, puede pagar de nuevo.';

  @override
  String get guestPaymentFailed =>
      'El pago falló. Su pedido sigue aquí, puede pagar de nuevo.';

  @override
  String get guestExpired =>
      'Se acabó el tiempo para pagar. Por favor pague de nuevo.';

  @override
  String get guestWaitingForPayment => 'Esperando el pago…';

  @override
  String get guestScanToPay => 'Escanee el código con su móvil para pagar';

  @override
  String get guestConfirmationTitle => 'Gracias, su pedido está pagado';

  @override
  String guestOrderNumber(int number) {
    return 'Pedido $number';
  }

  @override
  String guestServedAtTable(String number) {
    return 'Su pedido se sirve en la mesa $number';
  }

  @override
  String get guestPickupHint => 'Por favor recoja su pedido en el mostrador';

  @override
  String guestPaidAmount(String amount) {
    return 'Pagado: $amount';
  }

  @override
  String get guestNewOrder => 'Nuevo pedido';

  @override
  String get guestLanguage => 'Idioma';

  @override
  String get guestConnectionError => 'Sin conexión. Inténtelo de nuevo.';

  @override
  String get historyGuestName => 'Nombre del cliente';

  @override
  String historyGuestOrder(String name) {
    return 'Cliente: $name';
  }

  @override
  String get historyGuestMark => 'Autopedido, pagado en línea';

  @override
  String get historyUnprintedGuestTitle =>
      'Pedidos de clientes pagados sin imprimir';

  @override
  String get homeSectionFloorPlan => 'Plano del local';

  @override
  String get floorPlanEmpty =>
      'Todavía no se ha creado ningún plano del local.';

  @override
  String get floorPlanRefresh => 'Actualizar';

  @override
  String get adminTablesViewList => 'Lista';

  @override
  String get adminTablesViewPlan => 'Plano';

  @override
  String get floorPlanPhoneHint =>
      'El plano solo se puede editar en una tableta o un ordenador.';

  @override
  String get floorPlanSize => 'Tamaño del plano';

  @override
  String get floorPlanWidth => 'Ancho (casillas)';

  @override
  String get floorPlanHeight => 'Alto (casillas)';

  @override
  String get floorPlanNotPlaced => 'Mesas sin colocar';

  @override
  String get floorPlanAllPlaced => 'Todas las mesas están colocadas';

  @override
  String get floorPlanZones => 'Zonas de los grupos';

  @override
  String get floorPlanAllZones => 'Cada grupo tiene una zona';

  @override
  String get floorPlanDecoration => 'Decoración';

  @override
  String get floorPlanKindWall => 'Pared';

  @override
  String get floorPlanKindBar => 'Barra';

  @override
  String get floorPlanKindEntrance => 'Entrada';

  @override
  String get floorPlanKindLabel => 'Texto';

  @override
  String get floorPlanDragHint =>
      'Arrastre los elementos al plano. Toque un elemento del plano para cambiarlo.';

  @override
  String get floorPlanColumn => 'Columna';

  @override
  String get floorPlanRow => 'Fila';

  @override
  String get floorPlanItemWidth => 'Ancho';

  @override
  String get floorPlanItemHeight => 'Alto';

  @override
  String floorPlanIncrease(String label) {
    return 'Aumentar $label';
  }

  @override
  String floorPlanDecrease(String label) {
    return 'Reducir $label';
  }

  @override
  String get floorPlanShapeRound => 'Redonda';

  @override
  String get floorPlanShapeRect => 'Rectangular';

  @override
  String get floorPlanText => 'Texto';

  @override
  String get floorPlanRemove => 'Quitar del plano';

  @override
  String floorPlanZoneOf(String name) {
    return 'Zona $name';
  }

  @override
  String get floorPlanDiscard => 'Descartar cambios';

  @override
  String get floorPlanSaved => 'Plano del local guardado';

  @override
  String get floorPlanDiscardTitle => '¿Descartar los cambios?';

  @override
  String get floorPlanDiscardText =>
      'Los cambios en el plano del local no se han guardado.';

  @override
  String get floorPlanStay => 'Quedarse';

  @override
  String get floorPlanDiscardConfirm => 'Descartar';

  @override
  String get floorPlanZoom => 'Zoom';

  @override
  String get floorPlanSelectHint =>
      'Seleccione un elemento del plano para cambiarlo.';

  @override
  String get floorPlanExport => 'Exportar PDF';

  @override
  String get floorPlanExportTitle => 'Exportar plano de mesas';

  @override
  String get floorPlanExportPaper => 'Tamaño del papel';

  @override
  String get floorPlanExportConfirm => 'Exportar';

  @override
  String get floorPlanExportSaveFirst => 'Guarda primero el plano';
}
