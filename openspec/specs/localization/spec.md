# localization Specification

## Purpose
Lets each business run paynesh in its own language: one business language decides the language of the app, the server's messages, and every document the system produces, while data entered by users stays as entered.

## Requirements

### Requirement: Supported languages
The system SHALL support the languages English (`en`), German (`de`), French (`fr`), Italian (`it`), and Spanish (`es`). Every text the system itself shows or produces SHALL exist in each of these languages.

#### Scenario: All languages complete
- **WHEN** the app or a document is shown in any of the five languages
- **THEN** no text of the system appears in another language or as a missing-text placeholder

### Requirement: Business language
Each installation SHALL have one business language, one of the supported languages. Only admins SHALL change it, in the settings. All logged-in users SHALL see it as part of the settings. Saving an unsupported language SHALL be rejected with a validation error.

#### Scenario: Admin switches to French
- **WHEN** an admin selects "Français" in the settings and saves
- **THEN** the business language is `fr`

#### Scenario: Waiter cannot change the language
- **WHEN** a waiter tries to change the business language
- **THEN** the system rejects the request as forbidden

#### Scenario: Unsupported language rejected
- **WHEN** an admin saves the language `pt`
- **THEN** the system rejects it with a validation error and the language stays unchanged

### Requirement: Default business language
New installations SHALL start with the business language German. Installations updated to this version SHALL get German, so their invoices, receipts, and Excel reports keep their current language. Their terms SHALL be treated as a change from English to German (spec business-features, "Configurable terms").

#### Scenario: Existing salon after the update
- **WHEN** a salon installation with issued invoices is updated to this version
- **THEN** its business language is German and its invoice PDFs are unchanged

#### Scenario: Default terms of an existing restaurant
- **WHEN** a restaurant with the terms "Waiter", "Menu", and "Send" is updated to this version
- **THEN** its terms are "Kellner", "Menü", and "Senden"

### Requirement: App follows the business language
After login, the app SHALL show all its own texts (titles, buttons, labels, hints, dialogs, status and error messages) in the business language. When an admin changes the language, the admin's device SHALL switch at once, and other devices SHALL switch the next time they load the settings, without logging out and without losing the order being built.

#### Scenario: Italian business
- **WHEN** a waiter logs in to an installation with business language `it`
- **THEN** the order screen, dialogs, and messages are in Italian

#### Scenario: Language changed during service
- **WHEN** a waiter has 2 items in the draft order and an admin changes the language from German to French
- **THEN** the waiter's app shows French after it next loads the settings, and the draft still holds the 2 items

### Requirement: Language before login
Before login, the app SHALL use the language of the business it connects to as soon as it knows it. While it does not know it, it SHALL use the business language last seen on the device, otherwise the device language if supported, otherwise English.

#### Scenario: Login screen of a known business
- **WHEN** the app opens the login screen of an installation with business language `fr`
- **THEN** the login screen is in French

#### Scenario: First start on a Spanish phone
- **WHEN** the app starts for the first time on a phone set to Spanish and asks for the business code
- **THEN** the business code screen is in Spanish

#### Scenario: First start on an unsupported device language
- **WHEN** the app starts for the first time on a phone set to Portuguese
- **THEN** the business code screen is in English

### Requirement: Server messages in the business language
Error messages the server returns to the app, including validation messages for single fields, SHALL be in the business language.

#### Scenario: Wrong PIN in German
- **WHEN** a user logs in with a wrong PIN on an installation with business language `de`
- **THEN** the app shows the server's error message in German

#### Scenario: Validation error in French
- **WHEN** an admin of an installation with business language `fr` saves an invalid IBAN
- **THEN** the error shown next to the IBAN field is in French

### Requirement: Documents in the business language
Production tickets, cancellation tickets, test prints, and Excel reports SHALL be produced in the business language at the time they are created. Invoices SHALL be issued in the business language at the time of issuing. A ticket that is printed again SHALL keep the language it was created in.

#### Scenario: Kitchen ticket in Italian
- **WHEN** an order is sent on an installation with business language `it`
- **THEN** the production ticket's labels (for example table and order) are in Italian

#### Scenario: Reprint after a language change
- **WHEN** a ticket created in German is reprinted after the language was changed to English
- **THEN** the reprinted ticket is still in German

#### Scenario: Excel report in Spanish
- **WHEN** an admin of an installation with business language `es` exports the sales report
- **THEN** the file name, sheet names, column headers, payment methods, and statuses are in Spanish

### Requirement: Document marks and file names
Documents SHALL use these words per language (en / de / fr / it / es): cancellation ticket mark "VOID" / "STORNO" / "ANNULATION" / "STORNO" / "ANULACIÓN"; receipt copy mark "COPY" / "KOPIE" / "COPIE" / "COPIA" / "COPIA"; cancelled invoice mark "CANCELLED" / "STORNIERT" / "ANNULÉE" / "STORNATA" / "ANULADA"; invoice PDF prefix "Invoice" / "Rechnung" / "Facture" / "Fattura" / "Factura"; Excel file prefix "Report" / "Rapport" / "Rapport" / "Rapporto" / "Informe".

#### Scenario: Spanish cancellation ticket
- **WHEN** a sent line is cancelled on an installation with business language `es`
- **THEN** the cancellation ticket is marked "ANULACIÓN"

#### Scenario: English receipt copy
- **WHEN** a copy of an invoice issued in English is printed
- **THEN** the receipt is marked "COPY"

### Requirement: User data is not translated
Data entered by users SHALL appear exactly as entered in every language: menu items and categories, notes, customer data, business details, table labels, staff names, and terms an admin renamed.

#### Scenario: Menu item in a French business
- **WHEN** the business language is `fr` and the menu contains "Bratwurst mit Rösti"
- **THEN** the app, the ticket, and the invoice show "Bratwurst mit Rösti"

### Requirement: Formats stay the same in every language
Dates SHALL be shown as `dd.MM.yyyy`, times as `HH:mm`, and amounts with a dot as decimal separator and two decimals in every language. The CSV order export SHALL keep its column names and values in every language.

#### Scenario: Date on an English invoice
- **WHEN** an invoice dated 3 November 2026 is issued in English
- **THEN** it shows the date 03.11.2026 and amounts such as 120.00

#### Scenario: CSV export of an Italian business
- **WHEN** an admin of an installation with business language `it` exports orders as CSV
- **THEN** the header is `order_id,table,waiter,...` and a cancelled line has `line_status` cancelled
