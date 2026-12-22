# Design

## Context

- The floor plan (archived change `add-floor-plan`) is a grid of `width × height` cells (10–100 each). The app draws it with widgets at 40 px per cell (`planCellSize`) and scales it to the screen; texts are sized relative to the cell (table number 18, table name / zone / decoration text 14, label 16).
- Group colors exist only in the app: `planGroupColor` picks `itemFillColors[groupId % 10]` (`menu/menu_browser.dart`); ungrouped tables use the theme's neutral color. Wall `#455A64`, bar counter `#BCAAA4` (border `#6D4C41`), entrance outlined in the primary color.
- The backend already renders PDFs with OpenPDF and the bundled Liberation Sans fonts (`PdfFonts`): QR cards (`QrCardPdf`) and invoices. The app downloads them with `ApiClient.getBytes` + `FileSaver` and shows the saved file name in a snack bar.
- `GET /floor-plan` (waiter view, active tables only) lives in `FloorPlanController` with `@RequiresFeature(TABLES)`.

## Goals / Non-Goals

**Goals:**
- One page per export, portrait or landscape, that looks like the plan in the app and prints sharp up to A2.
- Wide plans use the paper well: the page orientation follows the plan.
- Same layout on every paper size: only the scale changes.

**Non-Goals:**
- Rotating the plan on the page (the page turns instead, D7), a manual orientation choice, or splitting a plan over several sheets (tiling).
- Paper sizes other than A4/A3/A2 (Letter, A1, A0) and custom margins.
- Exporting unsaved editor changes; showing a grid, a legend, or table states (occupied, open orders).
- PNG/SVG export.

## Decisions

### D1 Render on the server with OpenPDF
New `FloorPlanPdf.render(FloorPlan plan, Paper paper, String title, Labels labels)` in package `floorplan`, drawing with `PdfContentByte` like `QrCardPdf`.
- Why: no new dependency, same fonts and download path as the QR cards, vector output, and testable in the backend integration tests.
- Alternative: client-side with the Dart `pdf` package, reusing the widget layout. Rejected: new dependency, and Flutter widgets cannot be turned into vector PDF content, so the drawing code would be written anew anyway.

### D2 Endpoint `GET /floor-plan.pdf?paper=A4|A3|A2`
In `FloorPlanController` (so it inherits `@RequiresFeature(TABLES)` and is readable by waiters and admins), using `service.forWaiters()`, so inactive tables are left out in both views. `paper` defaults to `A4`; an unknown value is a 400 validation error (enum `Paper` with the OpenPDF page sizes; map the conversion failure to the project's validation error format). Response like `QrCodeController.pdf(...)`: `application/pdf`, `no-store`, attachment with the localized file name (`floorPlan.fileName`, e.g. "Tischplan.pdf"). The business name falls back to the business code as in `QrCodeController`; extract that small helper to `SettingsService` (or a shared static) instead of copying it.

### D3 Layout scales with the page
All sizes are fractions of the short page side `W` (the width in portrait, the height in landscape), so A3 is exactly √2 × A4 and A2 exactly 2 × A4 (spec "Larger paper gives a larger plan"):
- margin `m = 0.05 W` on all sides; title line in bold at `0.035 W`, followed by a gap of `0.02 W`;
- available box `aw = page width − 2m`, `ah = page height − 2m − title − gap`; cell size `s = min(aw / width, ah / height)`;
- plan origin: horizontally centered, top aligned below the title; PDF y-axis flipped from the grid's top-left origin;
- texts use the app's ratios to the cell: number `0.45 s`, name / zone / decoration `0.35 s`, label `0.4 s`; a text wider than its box shrinks down to 60 % of that size, then is cut with "…".
- A thin outline around the plan area like the app's border.

### D4 Colors mirrored in the backend
`FloorPlanColors` holds the 10 group colors copied from `itemFillColors` with a comment pointing to `menu_browser.dart` (and vice versa), the neutral color `#E6E0E9` (light theme `surfaceContainerHighest`), wall, bar, and the entrance color (the app's light-theme primary). Zones get their fill premixed with white (45 % color) instead of transparency, and a border 35 % toward black, as in `PlanZoneBox`; text dark (`itemTextColor`). Premixed colors print the same on every printer and keep the PDF simple.
- Alternative: let the app send its colors as parameters. Rejected: more API surface for a fixed palette.

### D5 Drawing order and shapes
Zones, then decoration, then tables, like `FloorPlanCanvas`. Round tables as ellipses inside their cell box, rectangular ones as rounded rectangles; number bold and name below it, centered. Entrance: outlined box with its text or the localized fallback `floorPlan.entrance`; label: text only.

### D7 Orientation follows the plan
`FloorPlanPdf.layout` computes the cell size `s` of D3 for the portrait and the landscape page of the chosen paper and takes the orientation with the larger `s`; on a tie portrait. The page is landscape by its media box (a `Rectangle` of height × width, not `Rectangle.rotate()`, which writes a `/Rotate` entry), so viewers show it upright and the plan is never turned on the page. Margins and texts stay fractions of the short side, so A2 is still exactly 2 × A4 in both orientations.
- Why automatic: the user picks only the paper size; the better orientation is always the one with the larger plan, so a choice would only add a step.
- Alternative: rotate the plan by 90° on a portrait page. Rejected: same print result, but sideways on screen and in the file preview.

### D6 App: button and paper dialog
- `FloorPlanApi.downloadPdf(String paper)` → `getBytes('/floor-plan.pdf?paper=$paper')`, saved with `FileSaver` (file name fallback `Floor-plan.pdf`), returns the name.
- Shared widget `FloorPlanExportButton` (icon `Icons.picture_as_pdf`, tooltip "Export PDF") opens a dialog with A4 / A3 / A2 radio choices (A4 preselected) and "Export" / "Cancel", then shows the saved file name (`invoiceSaved`) or the API error in a snack bar, like `_downloadQrCodes`.
- `FloorPlanScreen`: next to the refresh button, only when the plan is not empty.
- Admin "Plan" view (`tables_screen.dart`, wide editor and read-only phone view): shown when the plan is not empty, disabled while `_draft.dirty` with the tooltip "Save the plan first".
- New strings in all five `app_*.arb` files; new backend keys `floorPlan.title`, `floorPlan.fileName`, `floorPlan.entrance` in all five `messages*.properties`.

## Risks / Trade-offs

- [Palette in two places drifts apart] → cross-reference comments on both lists and a backend test that pins the 10 values; a change of the app palette is rare.
- [Very long plans (e.g. 100 × 10) stay narrow even in landscape] → accepted; they use the full long side, and A2 doubles the size.
- [Landscape pages print sideways on some setups] → printers and viewers rotate landscape PDF pages automatically; the page is landscape in its media box, not by a /Rotate entry.
- [Long names in small tables] → shrink then ellipsis (D3), same as the app cutting text.
- [Neutral color differs from the dark theme] → the PDF is always light, which is what prints well.

## Migration Plan

No data migration. Deployed with the next backend and app release; the OpenAPI document (`docs/api/openapi.json`) is regenerated with the new endpoint. Rollback: remove the button; the endpoint is read-only.
