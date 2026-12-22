# Tasks

## 1. Backend: PDF renderer

- [x] 1.1 Add `floorPlan.title` ("{0} – Floor plan" / "{0} – Tischplan" / "{0} – Plan de salle" / "{0} – Pianta dei tavoli" / "{0} – Plano de mesas"), `floorPlan.fileName` ("Floor-plan.pdf", "Tischplan.pdf", "Plan-de-salle.pdf", "Pianta-tavoli.pdf", "Plano-mesas.pdf") and `floorPlan.entrance` ("Entrance", "Eingang", "Entrée", "Ingresso", "Entrada") to all five `backend/src/main/resources/i18n/messages*.properties`. Verify that the existing message key completeness test (if any) passes, or `Texts` returns the German and French values in a small unit test.
- [x] 1.2 Create `floorplan/FloorPlanColors.java` with the 10 group colors copied from `itemFillColors`, neutral, wall, bar, bar border, entrance color, and zone premix/border helpers (design D4); add a cross-reference comment to `app/lib/menu/menu_browser.dart`. Verify with a unit test that pins the 10 values and `groupColor(id)` = `colors[id % 10]`, `null` → neutral.
- [x] 1.3 Create `floorplan/Paper.java` (enum `A4`, `A3`, `A2` → OpenPDF page sizes, portrait) and `floorplan/FloorPlanPdf.java` with `render(FloorPlan, Paper, String title, String entranceLabel)` implementing the layout of design D3 and the drawing of D5 with `PdfFonts`. Verify with `FloorPlanPdfTest`: one page; page size equals portrait A4/A3/A2; extracted text (OpenPDF `PdfTextExtractor`) contains the title, table numbers and names, zone names, decoration texts, and the entrance fallback; and for a 30 × 20 plan on A4 the plan width equals `0.9 W` and on A2 all coordinates are 2 × those of A4 (compare a rendered table rectangle via a small layout helper exposed package-private, e.g. `FloorPlanPdf.layout(plan, paper)`).
- [x] 1.4 Verify visually: render a sample plan (zones, round and rect tables, wall, bar, entrance, label, long table name) on A4 and A2 to `target/` from the test and open it; numbers and names are legible and inside their tables, long names shrink or end with "…".

## 2. Backend: endpoint

- [x] 2.1 Move the business name fallback of `QrCodeController.businessName` to a shared place (design D2) and use it from both controllers; verify the existing QR code tests still pass.
- [x] 2.2 Add `GET /floor-plan.pdf?paper=` (default `A4`) to `FloorPlanController` using `service.forWaiters()`, the localized title and file name, and the PDF response headers of `QrCodeController.pdf` (extract a shared helper rather than copying). An unknown `paper` returns 400 in the project's validation error format. Verify in `FloorPlanApiTest`: a waiter gets `application/pdf` with attachment name "Tischplan.pdf" (German) and one A4 page; `paper=A2` gives an A2 page; `paper=A5` → 400; without session → 401; `tables` off → the tables-off error; an inactive placed table's number is not in the extracted text while active ones are.
- [x] 2.3 Run `cd backend && ./mvnw test` (OpenApiTest included) and copy the regenerated OpenAPI document to `docs/api/openapi.json` the way the project does it; verify the new endpoint with the `paper` enum is in the document and the build is green, including `javac -Xlint:all` without warnings.

## 3. App: API and export button

- [x] 3.1 Add the strings `floorPlanExport` ("Export PDF"), `floorPlanExportTitle` ("Export floor plan"), `floorPlanExportPaper` ("Paper size"), `floorPlanExportConfirm` ("Export"), and `floorPlanExportSaveFirst` ("Save the plan first") to all five `app/lib/l10n/app_*.arb` files, then run `flutter gen-l10n`. Verify that `l10n_smoke_test.dart` and `admin_l10n_test.dart` pass.
- [x] 3.2 Add `FloorPlanApi.downloadPdf(String paper)` (design D6) and support `GET /floor-plan.pdf` in `app/test/support/fake_backend.dart` (records the requested paper, returns bytes with a file name). Verify in `floor_plan_api_test.dart` that `paper=A3` is sent and the returned name is the server's file name, with fallback `Floor-plan.pdf`.
- [x] 3.3 Create `app/lib/floorplan/floor_plan_export.dart` with `FloorPlanExportButton` (key `plan-export`) and the paper dialog (A4 preselected, keys `plan-export-a4|a3|a2`, `plan-export-confirm`), showing the saved name or the API error in a snack bar. Verify with widget tests: confirming without change requests A4; choosing A2 requests A2; cancelling requests nothing; an API error shows its message.

## 4. App: wiring into the views

- [x] 4.1 Show `FloorPlanExportButton` next to the refresh button in `FloorPlanScreen` only when the loaded plan is not empty. Verify in `floor_plan_test.dart` for the scenarios "Waiter exports on A4" and "Nothing placed yet" (no `plan-export` key).
- [x] 4.2 Show `FloorPlanExportButton` in the admin "Plan" view of `app/lib/admin/tables_screen.dart` (wide editor and phone read-only view) when the plan is not empty, disabled with the tooltip `floorPlanExportSaveFirst` while `_draft.dirty`. Verify with widget tests for "Admin exports on A2" (1024 px), the phone read-only view (400 px, button present, no overflow), and "Unsaved changes in the editor" (disabled after moving a table, enabled after saving).
- [x] 4.3 Run `flutter analyze` and the full `flutter test` in `app/`; both must be clean and green.

## 5. Integration check

- [x] 5.1 Manual check against the local backend in the Chrome build: as waiter and as admin export the plan on A4, A3 and A2, open the PDFs, and confirm a landscape page for a wide plan and portrait for a tall one, the plan centered at the top below the title, group colors matching the app, inactive tables missing, and a sharp print preview at 100 % zoom on A2.

## 6. Orientation follows the plan

- [x] 6.1 In `FloorPlanPdf.layout` compute the cell size for the portrait and the landscape page and take the larger (tie: portrait, design D7); base margin, title, and gap on the short page side; render on the chosen page. Verify in `FloorPlanPdfTest`: 30 × 20 on A4 is landscape and its plan fills the height below the title, centered horizontally, with a larger cell than portrait; 20 × 40 on A3 and 30 × 30 on A4 stay portrait; A2 is still 2 × A4 in landscape; and re-render the samples in `target/` for a look.
- [x] 6.2 Update the endpoint and app texts that say "portrait" (OpenAPI description, `Paper`, `floor_plan_export.dart`) and the page size checks in `FloorPlanApiTest` (the 40 × 25 plan now comes as landscape A4 / A2); run `cd backend && ./mvnw test`, copy the OpenAPI document to `docs/api/openapi.json`, and run `flutter analyze` and `flutter test` in `app/`.
