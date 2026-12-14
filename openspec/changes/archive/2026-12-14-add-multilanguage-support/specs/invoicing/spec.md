# Spec Delta

## MODIFIED Requirements

### Requirement: Invoice content
An invoice SHALL show the business details, the invoice number, the invoice date, each line with quantity, service name, unit price, and amount, and the total in CHF. If the invoice has a customer, it SHALL also show the customer number, the customer name and (if known) address; without customer, it SHALL show no recipient. Cancelled lines SHALL NOT appear. Invoices SHALL be in the business language at the time of issuing and keep it for every later PDF and receipt copy (spec localization).

#### Scenario: Two services
- **WHEN** an invoice is issued for 1 × "Facial" at 120.00 and 2 × "Eyebrow tint" at 25.00
- **THEN** it shows both lines with the amounts 120.00 and 50.00 and the total 170.00

#### Scenario: Receipt without recipient
- **WHEN** an invoice without customer is printed as receipt and downloaded as PDF
- **THEN** both show the business details, number, date, lines, and total, and neither shows a customer number, name, or address

#### Scenario: Invoice in French
- **WHEN** an invoice is issued on an installation with business language `fr`
- **THEN** its PDF and receipt are in French, for example titled "Facture" with the column "Quantité"

#### Scenario: Language changed after issuing
- **WHEN** an invoice was issued in German, the business language is then changed to Italian, and the PDF is downloaded again
- **THEN** the PDF is still in German

### Requirement: A4 invoice as PDF
Staff and admins SHALL be able to download any invoice as an A4 PDF with the same content as the receipt, laid out for printing or sending to the customer. Downloading SHALL NOT change the invoice. The PDF SHALL be named `<prefix>-<number>.pdf` and the PDF of a cancelled invoice SHALL be marked as cancelled, both in the invoice language (spec localization, "Document marks and file names").

#### Scenario: Download PDF
- **WHEN** a staff member downloads the PDF of invoice "2026-0042" issued in German
- **THEN** a PDF named "Rechnung-2026-0042.pdf" in A4 format with the invoice content is downloaded

#### Scenario: Download PDF of an Italian invoice
- **WHEN** a staff member downloads the PDF of invoice "2026-0043" issued in Italian
- **THEN** a PDF named "Fattura-2026-0043.pdf" is downloaded

#### Scenario: Cancelled invoice in English
- **WHEN** a staff member downloads the PDF of a cancelled invoice issued in English
- **THEN** the PDF is marked "CANCELLED" with the cancellation date and reason

#### Scenario: Same PDF later
- **WHEN** the PDF of an invoice is downloaded again a month later after the business address changed
- **THEN** it shows the business address that was valid when the invoice was issued

#### Scenario: Download from the app
- **WHEN** a staff member taps "Download PDF" on an invoice in the app (web, Android, or iOS)
- **THEN** the PDF is saved on the device and the app confirms it with the file name, without a "not acceptable" error

#### Scenario: Download error stays readable
- **WHEN** the PDF download from the app fails on the server, for example because the invoice does not exist
- **THEN** the app shows the server's error message
