## MODIFIED Requirements

### Requirement: Excel export
Admins SHALL be able to export the report of the chosen period as an Excel file (.xlsx) named `Rapport_<start>_<end>.xlsx`. It SHALL contain the sheets "Übersicht", "Tage", "Dienstleistungen", "Kunden", "Rechnungen" (every invoice of the period, including cancelled ones, with number, date, customer, total, VAT, status, payment method, and payment date), and "Positionen" (every invoiced line).

#### Scenario: Export October
- **WHEN** an admin exports the October 2026 report
- **THEN** the file "Rapport_2026-10-01_2026-10-31.xlsx" is downloaded with the six sheets

#### Scenario: Cancelled invoice in the export
- **WHEN** the period contains a cancelled invoice
- **THEN** it appears on the sheet "Rechnungen" with the status "storniert" and is not included in any total

#### Scenario: Export from the app
- **WHEN** an admin taps the Excel export on the report screen in the app (web, Android, or iOS)
- **THEN** the .xlsx file is saved on the device and the app confirms it with the file name, without a "not acceptable" error
