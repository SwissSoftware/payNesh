# Proposal

## Why

On an Android phone (screenshot `openspec/changes/addPrinters.jpeg`), the "Find printers" dialog shows the "Add" ("Hinzufügen") button beside each printer found. The button takes most of the row, so the IP address and state are squeezed into a column of one to three characters per line, and an admin can't tell which printer they are adding.

## What Changes

- In the "Find printers" dialog, the "Add" button moves below the address and state of its printer, so these details use the full width of the row.
- The "Open setup" button, shown for printers with ePOS-Print off, sits in the same place and moves below the details too.
- The layout is the same on phones and wider screens.
- No change to the search, the texts, or what the buttons do.

Out of scope: the rows on the Printers screen itself ("Add" for USB printers on this device, "Test print" for configured printers).

## Capabilities

### New Capabilities

_None._

### Modified Capabilities

- `ticket-printing`: adds a requirement that the search result shows each printer's details in full, with its action below them.

## Impact

- `app/lib/admin/printers_screen.dart`: `_SearchDialogState._row`.
- `app/test/printing_test.dart`: new widget test in the `search` group.
- No API, backend, data, or translation changes.
