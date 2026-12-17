# Proposal

## Why

When a printer is set to 58 mm paper, texts at the top of the print are cut off. The ticket number row, for example "KASSE TERRASSE 0142", prints in large size, so only 16 characters fit on a row, and this row is never wrapped. The ticket number then disappears on receipts and production tickets. Some other rows also lose text on 58 mm: production ticket lines and notes, which are large and unwrapped; receipt item names, which are shortened to "…."; and the receipt total when the amount has four digits before the decimal point. The user calls this paper "52 mm". In the app it is the existing "58 mm (32 Zeichen)" setting, so no new paper width is added.

## What Changes

- **Ticket number row**: if "PRINTERNAME 0142" does not fit on one large row, the printer name prints on its own large row or rows, wrapped at spaces, and the 4-digit number prints on its own large row below. On 80 mm paper, or when the label fits, it stays one row as today. This applies to every numbered print: production tickets, STORNO tickets, and receipts.
- **Moving tickets to another printer**: when open tickets are moved, all rows of the old number label are replaced, including a label split over several rows. Stored tickets from before this change, with a one-row label, are still relabeled correctly.
- **Receipt invoice number**: the receipt shows the invoice number as "Rechnungs-Nr. 2026-0001" (localized). On 58 mm it wraps so that the number "2026-0001" is on its own large row and is never split. The PDF title "Rechnung 2026-0001" stays unchanged.
- **Receipt lines**: item names that do not fit beside the amount continue on the next rows instead of being shortened with ".". The amount stays right-aligned on the first row. This applies to both paper widths, so the existing "long names are shortened" behaviour on 80 mm is replaced.
- **Receipt total**: if "Total CHF" and the amount do not fit on one large row, the amount goes right-aligned on a second large row.
- **Production and STORNO ticket lines and notes**: these large rows wrap at the paper width, like the header rows already do.
- No row of any ticket, receipt, or test print is longer than the paper allows: 16 large or 32 normal characters on 58 mm, and 24 or 48 on 80 mm. No text is lost.

## Capabilities

### New Capabilities

_None._

### Modified Capabilities

- `ticket-printing`: "Running ticket number per printer" adds how the label is split on narrow paper. A new requirement "Receipt rows fit the paper" adds the labelled invoice number, and lines and total that wrap instead of being cut. "Ticket content" adds that lines and notes wrap. "ESC/POS ticket content" changes its 58 mm scenario to cover tickets and the number row.

## Impact

- `backend/.../printing/Ticket.java`: the label rows in `numbered()`, `relabeled()`, and `label()`, which needs the paper width. The row encoding marks number-label rows so that `relabeled()` can find them.
- `backend/.../printing/PrintJobs.java` (`create`) and `PrinterService.java` (`redirect`): pass the printer's paper width.
- `backend/.../printing/TicketRenderer.java`: `lines()` wraps large rows.
- `backend/.../invoice/ReceiptRenderer.java`: the invoice number row, line wrapping instead of `columns()` truncation, and the total row.
- `backend/src/main/resources/i18n/messages*.properties`: a new key `invoice.receiptNumber` in all 5 bundles, which `BundleConsistencyTest` checks.
- Tests: `TicketTest`, `TicketRenderingTest`, and `ReceiptRenderingTest` (the expected receipt text and `longNamesAreShortenedToKeepTheAmount` change), plus `PrinterAdminTest` or the redirect tests.
- No changes to the API, the database schema, or the app. `Ticket.label()`, as used for the station and ticket views in the UI, stays a one-line string.
