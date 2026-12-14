import 'package:flutter/widgets.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:paynesh_pos/l10n/language.dart';
import 'package:paynesh_pos/orders/order_models.dart';

/// Order texts built with configurable terms and in model code (change
/// add-multilanguage-support, design D7).
void main() {
  AppLocalizations l10n(String code) => lookupAppLocalizations(Locale(code));

  test('the sent message uses the past tense of the default send terms', () {
    expect(l10n('en').orderSentMessage('Order', 'send'), 'Order sent');
    expect(l10n('en').orderSentMessage('Order', 'publish'), 'Order done');
    expect(l10n('de').orderSentMessage('Bestellung', 'bestaetigen'), 'Bestellung bestätigt');
    expect(l10n('fr').orderSentMessage('Commande', 'vendre'), 'Commande vendue');
    expect(l10n('it').orderSentMessage('Ordine', 'invia'), 'Ordine inviato');
    expect(l10n('es').orderSentMessage('Pedido', 'confirmar'), 'Pedido confirmado');
  });

  test('the empty send button reads naturally with the term', () {
    expect(l10n('en').orderNothingToSend('send'), 'Nothing to send');
    expect(l10n('de').orderNothingToSend('senden'), 'Nichts zu senden');
    expect(l10n('it').orderNothingToSend('invia'), 'Niente da inviare');
    expect(l10n('es').orderNothingToSend('vender'), 'Nada que vender');
  });

  test('titles, invoice states, and who did it are translated', () {
    final de = l10n('de');
    expect(orderTitle(de, id: 42), 'Bestellung 42');
    expect(orderTitle(de, id: 42, tableLabel: '12', customerName: 'Anna'), 'Tisch 12 · Anna');
    expect(InvoiceRef(id: 1, number: '2026-0042', status: 'paid').label(de), '2026-0042 · bezahlt');
    expect(
      withWhom(de.orderCancelled, 'Anna', 'Bar', l10n: de),
      'Storniert von Anna an Bar',
    );
    expect(withWhom('Cancelled', 'Anna', 'Bar'), 'Cancelled by Anna at Bar');
  });
}
