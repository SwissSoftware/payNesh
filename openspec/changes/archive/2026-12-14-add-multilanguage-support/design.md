# Design

## Context

See proposal.md for motivation. Current state that shapes the approach:

- **App** (`app/lib/`, Flutter, ~15k lines): no localization infrastructure (`flutter_localizations`/`intl` not in `pubspec.yaml`), about 550 English string literals spread over every screen, and ~290 `find.text(...)` assertions in `app/test/` that depend on English. Dates are formatted by hand (`formatDate` in `orders/order_history_screen.dart`). Settings are loaded after login by `SettingsController` and on app resume. Before login, `BusinessController` calls `GET /installation` for the business name; the `#/bridge` kiosk route runs without login.
- **Backend** (Spring Boot): texts are hard-coded per class. `InvoicePdf`, `ReceiptRenderer`, and `SalesReportExcel` are German; `TicketRenderer` (production, STORNO, test print) is English; `ApiException` messages (21 call sites), `Feature.offMessage()`, `Settings.missingInvoiceDetails()`, bean-validation messages, `ApiExceptionHandler` and `Problems` defaults are English. Settings are a single row read through `SettingsService.get()`.
- Tickets are stored as rendered rows (`Ticket(List<Row>)`), so a reprint already repeats the original text. Invoices snapshot business details at issue time and are re-rendered on every PDF download or receipt copy.
- Printers use code page 850 (`EscPosEncoder`), which contains all letters needed for FR/IT/ES (é, è, à, ç, ñ, Ó, ¿, ¡). PDFs embed Liberation Sans, which covers them too.

## Goals / Non-Goals

**Goals:**
- One source of truth for the language (the settings row), read by the app and by every backend text producer.
- Compile-time-checked keys in the app and a test that every language has every key in app and backend.
- Existing tests keep working with minimal edits.

**Non-Goals:**
- Locale-dependent number/date formatting (specs keep the Swiss formats).
- Right-to-left languages, plural rules beyond what ICU messages give for free, per-user or per-device language override.
- Translating the OpenAPI description, log messages, or the CSV export.
- A translation-management tool or external translation service.

## Decisions

### D1 Language is a column of the settings row
`settings.language` (`varchar(2)`, `CHECK (language IN ('en','de','fr','it','es'))`, default `'de'`) mapped to a Java enum `Language` (`EN, DE, FR, IT, ES`, JSON value lower-case, `toLocale()`). Exposed in the settings GET/PUT payload and saved with the other settings by admins only (existing settings permission). *Alternative*: per-staff column — rejected by the user's choice of a business-wide language; it would also not decide the language of documents.

### D2 Invoices snapshot their language
`invoices.language` (`NOT NULL`, existing rows backfilled `'de'`, the language they were rendered in so far). Set from the settings when the invoice is issued, like the business details snapshot. `InvoicePdf` and `ReceiptRenderer` render with `invoice.language()`, never with the current setting. *Alternative*: render with the current language — rejected, an issued invoice must not change (spec invoicing, "Invoices are final").

### D3 Backend texts come from a `MessageSource` with the business locale
- Bundles `src/main/resources/i18n/messages.properties` (English, also the fallback) plus `messages_de/fr/it/es.properties`, UTF-8, `fallbackToSystemLocale=false`.
- A small `Texts` component wraps `MessageSource`: `texts.get(Language, key, args...)` for renderers, and `texts.current(key, args...)` using the business language.
- A `LocaleResolver` bean returns the business language for every request, so Spring's bean-validation messages (`{validation.xyz}` keys in annotations, resolved through `LocalValidatorFactoryBean` with the same `MessageSource`) come out localized without extra code.
- `ApiException` gets a key-based constructor (`ApiException.of(status, key, args...)`); the field-error map stores keys too. `ApiExceptionHandler` resolves them with the business locale. The existing text constructor stays during migration and is removed once all call sites use keys, so no English text slips through. `Feature.offMessage()`, `missingInvoiceDetails()`, `handleUnexpected`, `handleMaxUploadSizeExceededException`, and `Problems.write` (filters) use keys as well.
- *Alternative*: `Accept-Language` from the app — rejected; the business language is the rule, and bridges and filters have no app locale. *Alternative*: app-side translation of error codes — rejected; it needs a code for every message and duplicates server knowledge.

### D4 Renderers take the language explicitly
`TicketRenderer`, `ReceiptRenderer`, `InvoicePdf`, `SalesReportExcel` receive a `Language` argument (tickets and reports: current setting at creation; invoices: D2) and look up every label through `Texts`. File names (`Rechnung-`/`Invoice-`…, `Rapport_`/`Report_`…) and Excel sheet names, payment methods, and statuses are bundle keys. Excel sheet names are checked against Excel's 31-character limit and forbidden characters in a test.

### D5 Template default terms per language
`Template` holds a `Map<Language, Terms>` instead of one `Terms`; `Terms.DEFAULT` becomes `Terms.defaults(Language)`. Values:

| Template | en | de | fr | it | es |
|---|---|---|---|---|---|
| Event, Restaurant, (Custom reference) | Waiter / Menu / Send | Kellner / Menü / Senden | Serveur / Menu / Envoyer | Cameriere / Menu / Invia | Camarero / Menú / Enviar |
| Salon | Staff / Services / Confirm | Mitarbeiter / Leistungen / Bestätigen | Collaborateur / Prestations / Confirmer | Collaboratore / Servizi / Conferma | Personal / Servicios / Confirmar |
| Counter sales | Staff / Menu / Sell | Mitarbeiter / Menü / Verkaufen | Collaborateur / Menu / Vendre | Collaboratore / Menu / Vendi | Personal / Menú / Vender |

On a language change, `SettingsService` compares each term with the defaults of the active template in the old language (for Custom: the Event/Restaurant row) and replaces only equal terms (spec business-features, "Configurable terms"). Applying a template uses the current language.

### D6 Migration `V25__language.sql`
Adds `settings.language` (default `'de'`) and `invoices.language` (backfill `'de'`), and rewrites terms that equal the English defaults of the installation's template to the German defaults (the same rule as D5, expressed in SQL, so existing installations behave like a language change from English to German). `UpgradeMigrationTest` covers a restaurant, a salon with a renamed term, and a custom installation.

### D7 App uses Flutter's `gen_l10n`
- Add `flutter_localizations` (SDK) and `intl`; `l10n.yaml` with `arb-dir: lib/l10n`, template `app_en.arb`, output class `AppLocalizations`, `nullable-getter: false`. Files `app_en/de/fr/it/es.arb`. Keys are lowerCamelCase prefixed by area (`orderSendButton`, `invoicesEmpty`, `commonCancel`); messages with values use ICU placeholders (`"customerDeleteTitle": "Delete {name}?"`) and plurals where counts appear.
- Literals are replaced by `AppLocalizations.of(context).key` (via a `context.l10n` extension). Code without a `BuildContext` that produces user-visible text (e.g. labels in models such as `invoice_models.dart`, `order_models.dart`) takes an `AppLocalizations` parameter instead of returning English.
- Configurable terms are inserted as placeholders (`"orderSendTo": "{send} to {table}"`), so they keep working in every language.
- *Alternatives*: `easy_localization` / `slang` — rejected; `gen_l10n` is the official tooling, needs no runtime asset loading, and fails at compile time on missing keys.

### D8 App language resolution
A `LanguageController` (ChangeNotifier) created in `main.dart` and passed to `PosApp`, resolving in this order (spec localization, "Language before login"): settings language (logged in) → language from `GET /installation` → last language stored in `shared_preferences` (key per business code, or a single key for fixed-address builds) → device locale if supported → `en`. `MaterialApp` gets `locale`, `supportedLocales`, and `localizationsDelegates` (including `GlobalMaterialLocalizations`) inside a `ListenableBuilder` on the controller. A locale change rebuilds below `MaterialApp` without recreating the navigator, so the draft order and open screens stay. `SettingsController` pushes its language into the controller after each load and after the admin saves. The `#/bridge` route uses the same controller.

### D9 Formats stay hand-made
The existing `formatDate`/`formatTime`/money helpers are kept and not replaced by `intl`'s locale-aware `DateFormat`/`NumberFormat` (spec localization, "Formats stay the same in every language"). Only the Material date picker and other Flutter widgets get their localized chrome from `GlobalMaterialLocalizations`.

### D10 Tests
- **App**: `fake_backend.dart` and `fake_salon.dart` return `language: 'en'`, so the existing English `find.text` assertions stay valid. New tests: language resolution order (D8), switching language keeps the draft, one smoke test per language that pumps the main screens and fails on any `AppLocalizations` lookup error, and a test that all ARB files have exactly the keys and placeholders of `app_en.arb`.
- **Backend**: a test that each `messages_xx.properties` has exactly the keys of `messages.properties` and that `{n}` placeholders match; renderer tests per language for the marks named in the specs (STORNO/VOID/ANNULATION…, KOPIE/COPY…, STORNIERT/CANCELLED…, file names); settings tests for the term rule; existing German assertions in invoice/report tests stay valid because the test default language is `de`.
- CI's `flutter analyze` runs after `flutter gen-l10n` (generated code under `.dart_tool`, triggered by `generate: true`).

## Risks / Trade-offs

- [Translation quality: FR/IT/ES texts are written by the implementer, not native speakers] → Keep English as source of truth, mark the five ARB/properties files for review, and list a review by native speakers as a release step in tasks.
- [Existing installations switch from an English app to a German app on update] → Intended by the default (D6); mentioned in the release notes and in `docs/operations.md` with how to switch back to English in the settings.
- [Long translations overflow on phone layouts (French and Spanish run ~20–30% longer)] → Phone tests from `phone-usability` run in one long language (French) in addition to English; overflow is a test failure in Flutter.
- [A missed literal stays English] → Smoke tests per language, plus a grep-based check in tasks for remaining `Text('…')` literals with letters in `lib/`.
- [Big-bang edit of every screen causes merge conflicts with in-flight changes (`hardware-acceptance`, `self-ordering`)] → Convert screen by screen in separate commits; new screens from other changes add keys instead of literals.
- [Ticket text length on 58 mm paper] → Renderer tests render each language at 58 mm and assert no row exceeds the width.

## Migration Plan

1. Deploy backend with `V25__language.sql`; all installations get `de`, invoices keep rendering in German, terms move to the German defaults.
2. Deploy the app; it reads the language from settings/installation. An older app against the new backend ignores the new field; a new app against an older backend (field missing) falls back to the stored/device language.
3. Rollback: the app can be rolled back alone. Rolling back the backend requires a forward migration only if columns must be dropped; the old backend ignores the extra columns, so a plain redeploy of the previous version works.

## Open Questions

- Native-speaker reviewers for French, Italian, and Spanish (who, and before which release).
