## MODIFIED Requirements

### Requirement: A4 invoice as PDF
Staff and admins SHALL be able to download any invoice as an A4 PDF with the same content as the receipt, laid out for printing or sending to the customer. Downloading SHALL NOT change the invoice. The PDF of a cancelled invoice SHALL be marked "STORNIERT".

#### Scenario: Download PDF
- **WHEN** a staff member downloads the PDF of invoice "2026-0042"
- **THEN** a PDF named "Rechnung-2026-0042.pdf" in A4 format with the invoice content is downloaded

#### Scenario: Same PDF later
- **WHEN** the PDF of an invoice is downloaded again a month later after the business address changed
- **THEN** it shows the business address that was valid when the invoice was issued

#### Scenario: Download from the app
- **WHEN** a staff member taps "Download PDF" on an invoice in the app (web, Android, or iOS)
- **THEN** the PDF is saved on the device and the app confirms it with the file name, without a "not acceptable" error

#### Scenario: Download error stays readable
- **WHEN** the PDF download from the app fails on the server, for example because the invoice does not exist
- **THEN** the app shows the server's error message
