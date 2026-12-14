# Proposal

## Why

On an Android phone (screenshot `openspec/changes/overflowUsbPrintDeletiion.jpeg`), deleting a printer that has open tickets ("Delete 111 rakija … has 5 open tickets") opens a dialog that breaks: the "Redirect to" dropdown overflows to the right by 109 px, the dialog body overflows at the bottom by 110 px, and the explanatory text runs under the "Cancel" / "Discard" buttons. Admins can't read the options or reliably tap the right button when deciding what happens to open tickets, which is a one-way decision.

## What Changes

- The open-tickets dialog (shown when deactivating or deleting a printer with open tickets) scrolls its body when it is taller than the space available on screen, so no text is clipped and the action buttons never cover the content.
- The "Redirect to" dropdown fills the dialog width, and long target labels (printer name · USB/address) are shortened with an ellipsis instead of overflowing.
- No change to the redirect or discard behavior, the server suggestion, or the button rules (Redirect disabled with no target, Discard blocked for unclear tickets on delete).

## Capabilities

### New Capabilities

_None._

### Modified Capabilities

- `phone-usability`: adds a requirement that dialogs fit on phones (scroll instead of overflowing, long choices shortened). The first dialog covered is the printer open-tickets dialog.

## Impact

- `app/lib/admin/printers_screen.dart`: `_OpenTicketsDialogState.build` (content layout and dropdown).
- `app/test/printing_test.dart`: new widget test on a phone-sized view with enlarged text and a long USB printer name.
- No API, backend, or data changes.
