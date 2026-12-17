# Tasks

## 1. Ticket number label fits the paper

- [x] 1.1 In `printing/Ticket.java`, add a `label` flag to `Row` and give label rows the prefix "N " in `encode()` and `decode()`. Decode them as large rows. Keep the existing `Row` constructors (design D2). Verify with a `TicketTest` round-trip: encode, decode, and encode again gives the same text, and old content without "N " still decodes as before.
- [x] 1.2 Add `numbered(printerName, no, paper)` and `relabeled(printerName, no, paper)`. Use one row when `label()` fits in `paper.columns() / 2`. Otherwise use the wrapped upper-case name rows followed by the 4-digit number row. `relabeled()` replaces all label rows, or row 0 for content stored without "N " rows (design D1, D2). Remove or delegate the old overloads. Verify with `TicketTest` cases for these scenarios: "Short label stays on one row" ("BAR 0142" on 58 mm), "Long printer name on 58 mm paper" ("KASSE TERRASSE" / "0142"), "Long printer name on 80 mm paper" (one row), "Moved ticket gets a new split label", "Ticket stored before the change is moved", and a reprint that keeps the split label below the "NACHDRUCK" banner.
- [x] 1.3 Pass `printer.paperWidth()` in `PrintJobs.create()` and the target's `paperWidth()` in `PrinterService.redirect()`. Verify that `TicketNumberTest` and `OpenTicketsTest` pass. Add an `OpenTicketsTest` case that moves a ticket from a 58 mm printer with a long name to "Bar" and asserts the stored content starts with "N BAR 0009" and has no leftover label row.
- [x] 1.4 Verify that `Ticket.label()` is still the one-line string used by `TicketView` and `StationController`: the existing station and ticket API tests and `FestivalLoadTest` pass unchanged.

## 2. Production and STORNO tickets wrap their lines

- [x] 2.1 In `printing/TicketRenderer.java`, have `lines()` write item lines and notes through the `Labels.large()` wrapper instead of the raw builder (design D6). Verify with a `TicketRenderingTest` case for the scenario "Long line on 58 mm paper": "2 x Cordon bleu mit Pommes frites" with the note "ohne Zitrone bitte" gives only large rows of at most 16 characters, and all words are present. The existing 80 mm ticket expectations stay unchanged.
- [x] 2.2 Add a `TicketRenderingTest` case that renders an order ticket, a STORNO ticket, and a test print for a 58 mm printer named "Kasse Terrasse", numbers them through `numbered(..., MM58)`, and asserts that no large row is longer than 16 characters and no normal row is longer than 32. Verify that it passes.

## 3. Receipt fits 58 mm paper

- [x] 3.1 Add `invoice.receiptNumber` to `messages.properties` ("Invoice no. {0}"), `_de` ("Rechnungs-Nr. {0}"), `_fr` ("Facture n° {0}"), `_it` ("Fattura n. {0}"), and `_es` ("Factura n.º {0}") (design D3). Verify that `BundleConsistencyTest` passes.
- [x] 3.2 In `invoice/ReceiptRenderer.java`, print the invoice number row from `invoice.receiptNumber`: one large row if it fits, otherwise the wrapped label rows followed by the number as its own large row. The number is never split. Keep `invoice.title` for `InvoicePdf`. Verify with `ReceiptRenderingTest` cases for these scenarios: "Invoice number on 58 mm paper" ("Rechnungs-Nr." / "2026-0001") and "Invoice number on 80 mm paper" (one row). Update the expected text of `receiptOn80mmPaperIsUnchanged` for the new label.
- [x] 3.3 Replace the truncation of receipt lines with `amountRows()`. The first row holds the part of the name that fits plus the right-aligned amount, and the rest wraps with an indent of 4 spaces. Apply the same check to the large total row: if it does not fit, the label goes on its own row and the amount right-aligned on the next row (design D4). Replace `longNamesAreShortenedToKeepTheAmount` with tests for the scenarios "Long item name is not shortened" and "Four-digit total on 58 mm paper". Verify that `ReceiptRenderingTest` passes.
- [x] 3.4 Widen the VAT table's rate column on narrow paper to fit the longest header (design D5). Verify with a `ReceiptRenderingTest` case that renders an Italian VAT receipt on 58 mm: the header row "Aliquota…" and the value rows are at most 32 characters, and the amounts are right-aligned.
- [x] 3.5 Extend `receiptOn58mmPaperKeepsRowsWithin32CharactersAndPricesRightAligned` so that it loops over all 5 languages, a copy, and a cancelled invoice, with a numbered label for the printer "Kasse Terrasse". Assert that no row is too long and that the invoice number "2026-0001" appears whole on one row. Verify that it passes.

## 4. Integration checks

- [x] 4.1 Run `cd backend && ./mvnw test` and confirm that all tests pass, including `EscPosPrintingTest`, `EposClientTest`, `HostedPrintingTest`, and `TicketLanguageTest`.
- [ ] 4.2 Manual check on a real printer set to 58 mm in the app, with a printer name longer than 11 characters: issue an invoice with a long item name and a total of at least 1000.00, and send an order with a long item and note. Confirm that the ticket number, the invoice number ("Rechnungs-Nr." with the number on its own row), the item names, and the total all print in full. Verify with a photo of the prints.
