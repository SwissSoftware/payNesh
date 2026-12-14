# Tasks

## 1. App: download Accept header

- [x] 1.1 In `app/lib/api/api_client.dart`, make `_execute` set `Accept: application/json` only when the request has no `Accept` header yet (design D1). Verify that the existing JSON tests (`flutter test`) still pass.
- [x] 1.2 In `getBytes`, set `Accept: */*` on the request before `_execute`. Verify that a new `MockClient` test in `app/test/api_client_test.dart` sees `*/*` for `getBytes` and `application/json` for `get`.
- [x] 1.3 Add a test to `app/test/api_client_test.dart`: `getBytes` gets a 404 with an `application/problem+json` body and throws an `ApiError` with the problem's `detail` as message. Verify with `flutter test test/api_client_test.dart`.
- [x] 1.4 Run `flutter test` and `flutter analyze` in `app/`. Verify that `invoices_test.dart`, `report_test.dart`, and the export/customer tests pass, and update `test/support/fake_backend.dart` only if it rejects the new header.

## 2. Backend: regression tests with the app's header

- [x] 2.1 In `InvoicePdfTest.download`, send `Accept: */*`. Add a test that `Accept: application/json` on `/invoices/{id}/pdf` gives 406, and that `Accept: */*` on a missing invoice gives 404 with content type `application/problem+json` (design D2). Verify with `./mvnw test -Dtest=InvoicePdfTest` in `backend/`.
- [x] 2.2 In `SalesReportExcelTest`, send `Accept: */*` on `/admin/reports/sales.xlsx` and assert the XLSX content type and the `Rapport_…xlsx` file name. Verify with `./mvnw test -Dtest=SalesReportExcelTest`.

## 3. Integration check

- [x] 3.1 Run the app on the web against a local backend in salon mode. Download an invoice PDF and the sales report Excel, and check that both files open and that the snackbar shows the file name. Also check that the CSV order export still downloads.

## Workflow follow-up

- Archive the change once it is verified (`/opsx:archive`), which merges the new scenarios into `invoicing` and `sales-reporting`.
