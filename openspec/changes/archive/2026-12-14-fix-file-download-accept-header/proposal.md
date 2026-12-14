# Proposal

## Why

In salon mode the "Download PDF" button on an invoice and the Excel export of the sales report both fail. Users see "Acceptable representations: [application/pdf]" or "Acceptable representations: [application/vnd.openxmlformats-officedocument.spreadsheetml.sheet]". The app's API client sends `Accept: application/json` on every request, including file downloads. The PDF and Excel endpoints declare only their file type in `produces`, so Spring rejects the request with 406 Not Acceptable. The CSV order export and the customer data export still work only because their endpoints declare no `produces`. The backend tests don't catch this because they send no `Accept` header.

## What Changes

- File downloads from the app (`ApiClient.getBytes`) send an `Accept` header that allows the file's media type, not only `application/json`. Error responses (problem details) are still JSON so the app can show their messages.
- JSON calls keep sending `Accept: application/json`, unchanged.
- Regression tests: an app test checks the `Accept` header sent for downloads, and backend tests request the PDF and Excel endpoints with the header the app sends.
- No backend endpoint or API contract changes.

## Capabilities

### New Capabilities

_None._

### Modified Capabilities

- `invoicing`: "A4 invoice as PDF" gets a scenario saying the download must work from the app.
- `sales-reporting`: "Excel export" gets a scenario saying the export must work from the app.

## Impact

- App: `app/lib/api/api_client.dart` (`getBytes`, `_execute`). This also covers the callers `invoice_api.dart`, `report_api.dart`, `export_api.dart`, and `customer_api.dart`.
- App tests: new or extended test for `ApiClient.getBytes`. `app/test/support/fake_backend.dart` may need to accept the new header.
- Backend tests: `InvoicePdfTest`, `SalesReportExcelTest` (send a realistic `Accept` header).
- Event mode is affected the same way, but it has no PDF or Excel downloads today. The CSV export keeps working.
