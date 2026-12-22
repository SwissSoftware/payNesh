# Proposal

## Why

The floor plan is only visible in the app. Venues want to print it and hang it up (kitchen, bar, staff room, entrance), so that new staff and helpers find tables without a device. Today they would have to take screenshots, which print blurry and cut off large plans.

## What Changes

- New PDF export of the floor plan on A4, A3, or A2 paper chosen at export time, in portrait or landscape, whichever shows the plan larger (wide plans get a landscape page).
- The plan is drawn as vector graphics (sharp at any paper size), scaled to fill the printable area of the page while keeping its proportions, with a title line (business name and "Floor plan").
- The PDF shows what waiters see: active placed tables with number and name in their group color, group zones with their names, and decoration (wall, bar counter, entrance, text labels). Inactive tables are left out.
- An "Export PDF" button in the waiter "Floor plan" section and in the admin "Plan" view opens a paper size choice (A4 default) and downloads the file.
- Texts in the PDF (title, file name, entrance fallback label) follow the installation language.

## Capabilities

### New Capabilities

(none)

### Modified Capabilities

- `floor-plan`: new requirement "Floor plan PDF export" (who can export, paper sizes, page orientation and layout, content, feature switch).

## Impact

- Backend: new `GET /floor-plan.pdf?paper=A4|A3|A2` in `FloorPlanController`, new `FloorPlanPdf` renderer (OpenPDF, `PdfFonts`, like `QrCardPdf`), new message keys in `i18n/messages*.properties`, group color palette mirrored from the app; OpenAPI document gains the endpoint.
- App: `FloorPlanApi.downloadPdf(paper)` with `FileSaver`, export button and paper size dialog in `FloorPlanScreen` and the admin plan view in `tables_screen.dart`, new strings in the five `app_*.arb` files, fake backend and tests.
- No database change, no new dependency.
