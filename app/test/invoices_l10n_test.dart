import 'package:flutter/widgets.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:paynesh_pos/customers/customers_screen.dart';
import 'package:paynesh_pos/invoices/invoice_models.dart';
import 'package:paynesh_pos/invoices/invoices_screen.dart';
import 'package:paynesh_pos/l10n/language.dart';

void main() {
  test('invoice labels follow the app language, server values stay', () {
    final de = lookupAppLocalizations(const Locale('de'));
    final en = lookupAppLocalizations(const Locale('en'));
    expect(PaymentMethod.bankTransfer.labelIn(de), 'Banküberweisung');
    expect(PaymentMethod.bankTransfer.json, 'bank_transfer');
    expect(InvoiceStatus.cancelled.label(de), 'storniert');
    expect(invoiceStatusLabel('paid', en), 'paid');
    expect(monthLabel(DateTime(2026, 3), de), 'März 2026');
    expect(monthLabel(DateTime(2026, 3)), 'March 2026');
    final receipt = ReceiptStatus(status: 'failed', printer: 'Bar');
    expect(receipt.textOn(en, withPrinter: true), 'Bar: Receipt failed: unknown error');
    expect(receipt.text(de), 'Bon fehlgeschlagen: unbekannter Fehler');
  });
}
