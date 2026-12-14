# Proposal

## Why

PayNesh is used by businesses in all language regions of Switzerland and by staff who do not all speak the same language, but its texts are fixed and mixed: the app is English, invoices, receipts, and the Excel report are German, and production tickets and server error messages are English. A business in Lausanne or Lugano cannot hand its customers an invoice in French or Italian, and its staff cannot use the app in their language. This change makes every text the system shows or produces follow one language chosen per business, starting with English, German, French, Italian, and Spanish.

## What Changes

- New business setting **language** (`en`, `de`, `fr`, `it`, `es`), maintained by admins in the settings screen and visible to all logged-in users. Existing and new installations start with `de`.
- The app shows all its own texts (screens, buttons, dialogs, hints, validation and status messages) in the business language. Before login, it uses the last business language known on the device, otherwise the device language if supported, otherwise English.
- The unauthenticated installation endpoint also returns the business language, so the login screen already appears in it.
- Error messages from the backend (problem `detail` and field errors) are written in the business language.
- Invoice PDF, receipt, production and STORNO tickets, test prints, and the Excel report are produced in the business language. An invoice keeps the language it was issued in, so its PDF and receipt copies never change language. **BREAKING** (for non-German businesses only after they switch the language): PDF file name, Excel file name, and Excel sheet names are localized; installations that keep `de` see no change in these documents.
- Template default terms (waiter role, items, send) exist in each language. Changing the language replaces terms that still equal the template defaults of the previous language; terms an admin renamed stay as they are.
- Not translated: data entered by users (menu items, categories, customer data, notes, renamed terms, business details), the CSV order export (machine-readable column names and values), the OpenAPI description, and server logs. Dates and amounts keep their current Swiss format in every language.

## Capabilities

### New Capabilities
- `localization`: Supported languages, the business language setting, which texts follow it (app, pre-login screens, error messages, generated documents), fallback rules, and what stays untranslated.

### Modified Capabilities
- `invoicing`: "Invoice content" and "A4 invoice as PDF" no longer require German; invoices are in the language they were issued in, including the PDF file name and the cancellation mark.
- `ticket-printing`: "Cancellation tickets" and "Receipt content" use the localized cancellation and copy marks instead of the fixed "STORNO" and "KOPIE".
- `sales-reporting`: "Excel export" uses localized file and sheet names instead of fixed German ones.
- `business-features`: "Configurable terms" gets template default terms per language and the rule for terms when the language changes.
- `hosted-installations`: "Business name for the app" also returns the business language.

## Impact

- **App (Flutter)**: adds `flutter_localizations` and `intl`, ARB files for five languages under `app/lib/l10n/`, generated localizations; every screen under `app/lib/` replaces literal strings (about 550) with localized ones; `MaterialApp` gets its locale from the settings; settings screen gets a language picker; `AppSettings`, `BusinessController`/installation API carry the language; widget tests and `fake_backend.dart` set the language explicitly.
- **Backend (Spring Boot)**: Flyway migration adding `settings.language` and `invoices.language`; `Settings`, `SettingsService`, `SettingsController`, `InstallationController`, `Template`/`Terms` extended; `MessageSource` with `messages_<lang>.properties`; `ApiException` sites, `FeatureGate`, validation messages, `InvoicePdf`, `ReceiptRenderer`, `TicketRenderer`, `SalesReportExcel` take texts from the message bundles; OpenAPI document (`docs/api/openapi.json`) updated.
- **Docs**: setup guides mention the language setting.
- No new external services; no change for the print bridge protocol or the CSV export.
