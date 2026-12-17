# Design

## Context

All prints are built as a `Ticket`, a list of rows that are either large or normal. Each row is stored in `print_job.content` with a prefix: "# " for a large row, two spaces for a normal row, "@ " for an image. Epson ePOS (`EposClient`) and ESC/POS (`EscPosEncoder`) print each row 1:1. They do not wrap rows themselves. Large rows are double width, so a printer fits `paper.columns() / 2` characters per large row: 24 on 80 mm paper, 16 on 58 mm.

Observed in the code today:
- `PrintJobs.create()` puts `Ticket.numbered(printer.name(), no)` on top of every new print job, both tickets and receipts. The label is one large row and is never wrapped. `PrinterService.redirect()` replaces it through `relabeled()`, which overwrites row 0 only.
- `TicketRenderer.lines()` writes item lines and notes as large rows through `builder.large(...)` directly, so they are not wrapped. The header rows already wrap through the `Labels` helper.
- `ReceiptRenderer.columns()` shortens the left text with "." so that it fits beside the amount. The total row uses `columns(..., width / 2)`, so "Total CHF 1234.50" (17 characters) becomes "Total C.".
- The receipt VAT table on 58 mm uses a 5-character rate column. `pad()` never truncates, so the Italian header "Aliquota" makes the header row 35 characters wide.
- `invoice.title` ("Rechnung {0}") is used both on the receipt and in the PDF.

## Goals / Non-Goals

**Goals:**
- Every row fits its printer's paper. No text is cut off on 58 mm paper.
- Prints on 80 mm paper stay as they are today wherever the text already fits.
- Tickets stored before this change can still be reprinted and moved to another printer.

**Non-Goals:**
- A new paper width. The user's "52 mm" is the existing 58 mm setting.
- Changing `Ticket.label()` as shown in the app (station and ticket views). It stays one string.
- Font changes, for example the smaller Font B, so that more characters fit.

## Decisions

### D1: The label is split at numbering time, by paper width
`Ticket.numbered(printerName, no, paper)` and `relabeled(printerName, no, paper)` take the printer's paper width. If `label(name, no)` fits in `paper.columns() / 2`, the label is one large row. If not, the label is `Ticket.wrap(NAME, columns / 2)` rows, then the 4-digit number as its own row. The number is never wrapped or split. `PrintJobs.create()` passes `printer.paperWidth()`. `PrinterService.redirect()` passes the target printer's `paperWidth()`.

*Alternative:* always print two rows (name, then number). Rejected because it would change every 80 mm print and use paper even when the label fits.

### D2: Label rows get their own prefix so that a relabel finds them
`Row` gets a `label` flag, encoded as the prefix "N " and decoded as a large row with `label = true`. `relabeled()` removes all rows with `label = true` and inserts the new label rows where the first of them was. If no row has the flag, the ticket was stored before this change, and the current behavior applies: row 0 is the label. `asReprint()` keeps the label rows as they are, because a reprint keeps its number.

*Alternatives:* (a) Count the old label rows by re-rendering the label from the job's `printerName`. Rejected because the printer may have been renamed since, and the paper width may have changed. (b) Keep "# " and save the row count in a new database column. Rejected because it needs a schema migration for a presentation detail.

### D3: Receipt invoice number has its own key and its own row
New key `invoice.receiptNumber`: de "Rechnungs-Nr. {0}", en "Invoice no. {0}", fr "Facture n° {0}", it "Fattura n. {0}", es "Factura n.º {0}". All characters exist in CP850. The renderer formats the label without the number. If label and number fit together in `columns / 2`, they print as one large row. If not, the wrapped label prints first and the number as its own large row below it. The number therefore never breaks, even in a language whose label is longer. `invoice.title` stays as it is for the PDF.

### D4: Receipt lines wrap instead of shortening
A new helper `amountRows(left, right, width, indent)` returns the rows for a line. If `left` fits beside `right`, there is one row, as `columns()` makes it today. If not, the first row holds the part of `left` that fits in `width - right.length() - 1`, cut at a space, followed by the right-aligned amount. The rest wraps to `width - 4` characters with an indent of 4 spaces, the same indent as the unit price and note rows. The large total row uses the same check with `width / 2`. If the total does not fit, the label prints on its own row and the amount on the next row, right-aligned. `columns()` keeps its truncating form only as an internal fallback for a single word that is longer than the room.

### D5: The VAT table's rate column fits the longest rate header
On 58 mm, the first column is `max(5, header length)` wide, and the other three share the rest. For "Aliquota" that gives 8 + 8 + 8 + 8 = 32 characters. Amounts up to 7 characters ("1234.50") still have a space in front of them. On 80 mm the layout stays at 9/13/13/13.

### D6: Production ticket lines wrap through the existing helper
`TicketRenderer.lines()` uses the `Labels` wrapper's `large()` method instead of the raw builder, the same as the header rows do. STORNO tickets use the same `lines()`, so they are fixed too.

## Risks / Trade-offs

- [Rollback after new tickets were stored with "N " rows] → Old code decodes "N " as a normal row ("N" is not "# "). It still prints the label text, but in normal size and with the "N" prefix stripped, so nothing is lost. Rollback is acceptable without a data migration.
- [More rows on 58 mm, which uses more paper] → This only happens where text was cut before, which is the intended behavior.
- [Wrapped receipt lines change the expected text in existing tests] → `ReceiptRenderingTest.longNamesAreShortenedToKeepTheAmount` is replaced by a test for wrapping. The 80 mm receipt test stays unchanged because its line names fit.
- [Label prefix "N " collides with stored text] → Normal rows are stored with a two-space prefix and large rows with "# ". No existing row starts with "N ", so decoding stays unambiguous.

## Migration Plan

No schema or data migration. Deploy the backend. Existing pending tickets keep their one-row label and are handled by the fallback in D2.
