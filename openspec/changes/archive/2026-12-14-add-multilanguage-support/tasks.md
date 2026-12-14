# Tasks

## 1. Backend: language setting and migration (design D1, D2, D6)

- [x] 1.1 Add enum `Language` (`EN, DE, FR, IT, ES`, lower-case JSON value, `toLocale()`) in `backend/src/main/java/ch/paynesh/pos/settings/`; verify with a unit test that JSON round-trips `"fr"` and rejects `"pt"`
- [x] 1.2 Write `V25__language.sql`: `settings.language` (default `'de'`, CHECK on the five codes), `invoices.language` (NOT NULL, backfill `'de'`), and the term rewrite from English to German defaults per template (D5 table); verify in `UpgradeMigrationTest` that a restaurant with "Waiter/Menu/Send" gets "Kellner/Menü/Senden", a salon with menu items renamed to "Behandlungen" keeps that term and gets "Mitarbeiter"/"Bestätigen", and existing invoices have `de`
- [x] 1.3 Add `language` to `Settings`, `SettingsRepository`, the settings GET/PUT payload in `SettingsController`, and admin-only saving in `SettingsService`; verify in the settings controller test that an admin saves `fr`, a waiter gets 403, and `pt` is rejected with a field error
- [x] 1.4 Add `language` to `Invoice`/`InvoiceRepository`, set from the settings in `InvoiceService` when issuing; verify in an invoice test that an invoice issued under `it` keeps `it` after the setting changes to `en`
- [x] 1.5 Return `language` from `InstallationController` (`InstallationView(businessName, language)`); verify in its test that the answer contains exactly `businessName` and `language`
- [x] 1.6 Regenerate the OpenAPI document and copy it to `docs/api/openapi.json`; verify `OpenApiTest` passes and the diff shows only the new `language` fields

## 2. Backend: message bundles and localized errors (design D3)

- [x] 2.1 Create `src/main/resources/i18n/messages.properties` (English) and `messages_de/fr/it/es.properties`, configure the `MessageSource` (UTF-8, no system-locale fallback) and the `Texts` component; verify with a unit test that `texts.get(FR, key)` returns the French text and a missing key fails the test
- [x] 2.2 Add a bundle consistency test: every `messages_xx.properties` has exactly the keys of `messages.properties` and the same `{n}` placeholders per key; verify it fails when a key is removed from one file
- [x] 2.3 Add the business-language `LocaleResolver` and wire `LocalValidatorFactoryBean` to the `MessageSource`; move bean-validation messages (about 40 annotations) to `{validation.*}` keys; verify a validation test under `fr` returns a French field error
- [x] 2.4 Add key-based `ApiException.of(status, key, args...)` with keys in field errors, resolve them in `ApiExceptionHandler`; convert all 21 `ApiException` call sites, `Feature.offMessage()`, `Settings.missingInvoiceDetails()`, `handleUnexpected`, `handleMaxUploadSizeExceededException`, and `Problems.write`; then remove the text constructor; verify `AuthControllerTest` gets "Invalid credentials" under `en` and the German text under `de`, and `./mvnw compile` shows no remaining text-based `new ApiException(`

## 3. Backend: templates and terms per language (design D5)

- [x] 3.1 Change `Template` to hold `Map<Language, Terms>` with the values of the D5 table and replace `Terms.DEFAULT` with `Terms.defaults(Language)`; applying a template uses the current language; verify in a settings test that applying Salon under `de` sets "Mitarbeiter/Leistungen/Bestätigen"
- [x] 3.2 Implement the term rule on language change in `SettingsService` (compare with the active template's defaults in the old language, Custom uses the Event row); verify the scenarios "Default terms follow a language change" and "Renamed term kept on a language change" from the business-features delta as tests

## 4. Backend: documents (design D4)

- [x] 4.1 `TicketRenderer`: take a `Language` and use bundle keys for production, cancellation (VOID/STORNO/ANNULATION/STORNO/ANULACIÓN), and test-print labels; callers pass the current setting; verify renderer tests per language for the cancellation mark, that a reprint returns the stored rows unchanged, and that no row exceeds 58 mm width in any language
- [x] 4.2 `ReceiptRenderer`: render with `invoice.language()` including copy mark (COPY/KOPIE/COPIE/COPIA/COPIA) and cancellation mark; verify the scenario "Copy keeps the invoice language" and the existing German receipt tests pass unchanged
- [x] 4.3 `InvoicePdf`: render with `invoice.language()`, localized file name (Invoice-/Rechnung-/Facture-/Fattura-/Factura-) and cancelled mark (CANCELLED/STORNIERT/ANNULÉE/STORNATA/ANULADA); verify tests for "Download PDF of an Italian invoice", "Cancelled invoice in English", and "Language changed after issuing" (PDF text extracted and checked)
- [x] 4.4 `SalesReportExcel` and `ReportController`: render in the current language (file name prefix, sheet names, headers, payment methods, statuses); verify the scenario "Export October in English", that the German export is unchanged, and that all sheet names in all languages are ≤ 31 characters without `[]:*?/\`
- [x] 4.5 Check that `OrderExportController` (CSV) stays language-independent; verify an export test under `it` produces the unchanged header and `cancelled` status
- [x] 4.6 Run `cd backend && ./mvnw test` and the lint step (`javac -Xlint:all -Werror` as in CI); verify both pass

## 5. App: localization infrastructure (design D7, D8)

- [x] 5.1 Add `flutter_localizations` (SDK) and `intl` to `app/pubspec.yaml`, set `generate: true`, add `app/l10n.yaml` (arb-dir `lib/l10n`, template `app_en.arb`, class `AppLocalizations`, `nullable-getter: false`) and empty-start ARB files for en/de/fr/it/es plus a `context.l10n` extension; verify `flutter gen-l10n` and `flutter analyze` succeed
- [x] 5.2 Add `language` to `AppSettings` (`settings_models.dart`) and to the settings payload, and to the installation response in `BusinessController`; update `fake_backend.dart` and `fake_salon.dart` to return `language: 'en'`; verify existing `settings_test.dart` and `business_connection_test.dart` pass
- [x] 5.3 Implement `LanguageController` with the resolution order of D8 (settings → installation → stored per business → device → `en`), persisting the last language in `shared_preferences`; verify unit tests for each step of the order, including "First start on a Spanish phone" and "First start on an unsupported device language"
- [x] 5.4 Wire the controller into `main.dart`/`PosApp` (`locale`, `supportedLocales`, `localizationsDelegates` with `GlobalMaterialLocalizations`), feed it from `SettingsController` after load/save and from the installation lookup before login, and use it on the `#/bridge` route; verify a widget test that the login screen of an `fr` installation uses the French locale and that a language change with 2 draft items keeps the draft
- [x] 5.5 Add an ARB consistency test (every ARB has exactly the keys and placeholders of `app_en.arb`); verify it fails when a key is missing in `app_it.arb`

## 6. App: translate screens (design D7)

Each task moves the literals of its files into `app_en.arb`, adds the de/fr/it/es translations, inserts configurable terms as placeholders, and keeps the area's existing tests green (`flutter test test/<area>_test.dart`).

- [x] 6.1 Auth and connection: `auth/*.dart`, `main.dart`, `home/home_shell.dart`; verify `login_test.dart` and `business_connection_test.dart` pass
- [x] 6.2 Orders and menu: `orders/*.dart`, `menu/*.dart` (including `formatDate` callers' surrounding text such as "Today", "Sent … by …"); verify `orders_test.dart`, `salon_orders_test.dart`, `menu_view_test.dart`, `tables_test.dart`, `draft_store_test.dart` pass
- [x] 6.3 Customers and invoices: `customers/*.dart`, `invoices/*.dart` (labels built in `invoice_models.dart` take `AppLocalizations`); verify `customers_test.dart` and `invoices_test.dart` pass
- [x] 6.4 Report and export: `report/*.dart`, `export/*.dart`; verify `report_test.dart` and `export_test.dart` pass
- [x] 6.5 Settings, including the new language picker (names shown in their own language: English, Deutsch, Français, Italiano, Español; admin only): `settings/*.dart`; verify `settings_test.dart` covers that an admin picks "Français", saves, and the screen switches to French, and that a waiter sees the language without a picker
- [x] 6.6 Admin screens: `admin/*.dart` (menu, printers, staff, tables); verify `menu_admin_test.dart`, `printers_api_test.dart`, `staff_admin_test.dart`, `tables_api_test.dart`, `printing_test.dart` pass
- [x] 6.7 Station and bridge: `station/*.dart`, `bridge/*.dart` (user-visible texts only, not protocol strings); verify `station_test.dart`, `bridge_screen_test.dart`, `bridge_controller_test.dart`, `usb_pairing_test.dart` pass
- [x] 6.8 Sweep for leftovers: grep `app/lib` for `Text('`, `label: '`, `title: '`, `tooltip: '`, `hintText: '`, `SnackBar` and string interpolations with letters outside `l10n/`; verify the remaining hits are only non-user-visible strings (keys, routes, protocol values), and list any exceptions in a comment of the commit

## 7. App: language-wide checks

- [x] 7.1 Add a smoke test that pumps login, order screen, order history, invoices, report, settings, and printers screens in each of the five languages and fails on exceptions; verify it passes
- [x] 7.2 Run the phone tests of `phone_usability_test.dart` additionally in French (longest texts); verify no overflow and min font size 14 still hold
- [x] 7.3 Run `cd app && flutter analyze && flutter test`; verify no warnings and all tests pass

## 8. Documentation and integration

- [x] 8.1 Document the language setting and its effect on documents in `docs/operations.md` (including "existing installations switch to German, switch back in Settings") and in the setup guides (`docs/event-setup.md`, `docs/salon-setup.md`, `docs/counter-setup.md`); verify the guides name the setting as it appears in the app
- [x] 8.2 End-to-end check with the local stack (`docker-compose -f deploy/docker-compose.dev.yml up -d`, backend, `flutter run -d chrome --web-port 5173`): switch the language to each of the five, and verify the app, an error message (wrong PIN), a test print, a production and STORNO ticket, an invoice PDF and receipt copy, and the Excel export appear in that language, and that an invoice issued before the switch keeps its language
- [x] 8.3 Have native speakers review the French, Italian, and Spanish texts in the ARB and properties files; verify their corrections are applied and the consistency tests (2.2, 5.5) still pass

## Workflow follow-up

- Run `/opsx:verify` and archive the change after review.
