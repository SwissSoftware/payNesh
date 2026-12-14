# Design

## Context

`ApiClient._execute` (`app/lib/api/api_client.dart`) sets `Accept: application/json` on every request, after the caller has built it. `getBytes` goes through `_execute`, so file downloads ask for JSON too. `GET /invoices/{id}/pdf` declares `produces = application/pdf` and `GET /admin/reports/sales.xlsx` declares `produces = XLSX`, so Spring answers 406. The app's `_toError` then shows the problem detail "Acceptable representations: [...]". Backend errors are RFC 9457 problem details (`ApiExceptionHandler`, `ProblemErrorController`), which the app parses as JSON.

## Goals / Non-Goals

**Goals:**
- Every `getBytes` download works against endpoints with or without `produces`.
- Errors on download endpoints still come back as JSON problem details so `_toError` can show their messages.

**Non-Goals:**
- Changing backend endpoints or their `produces` declarations.
- Changing how files are saved (`FileSaver`).

## Decisions

**D1: Downloads send `Accept: */*`; JSON calls keep `application/json`.**
`_execute` only sets `Accept: application/json` when the request doesn't already have an `Accept` header. `getBytes` sets `Accept: */*` before calling it.
- Alternative: give `getBytes` an `accept` parameter and have each caller pass its exact type plus `application/problem+json`. That is more precise but touches four callers, and forgetting one causes the same bug again. `*/*` works for every current download, including the CSV and the JSON customer export.
- Alternative: remove `produces` from the backend endpoints. Rejected because `produces` documents the endpoints correctly in OpenAPI, and the bug is in the client.

**D2: Error bodies stay JSON.**
With `*/*`, Spring picks `application/problem+json` for `ProblemDetail` responses, so `_toError` keeps working. A backend test makes sure this holds (404 on a missing invoice PDF with the app's header returns a problem detail).

**D3: Regression tests at both ends.**
- App: a `MockClient` test checks that `getBytes` sends an `Accept` header other than plain `application/json`, and that normal JSON calls still send `application/json`.
- Backend: the PDF and Excel download tests send the same `Accept` header as the app (`*/*`). A separate test checks that `Accept: application/json` on these endpoints still gives 406. That documents why the client header matters.

## Risks / Trade-offs

- [`*/*` lets the server pick any representation] → Each download endpoint has exactly one representation, so the result is deterministic.
- [`fake_backend.dart` might check headers] → Today it doesn't look at `Accept`. If a test breaks, update the fake, not the client.
