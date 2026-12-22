# Spec Delta

## ADDED Requirements

### Requirement: Export the floor plan as PDF
A logged-in waiter or admin SHALL be able to export the floor plan as a PDF from the "Floor plan" section and from the admin "Plan" view. Before the download the user SHALL choose the paper size A4, A3, or A2, with A4 preselected. The export SHALL NOT be offered while no table, zone, or decoration is placed. The export follows the access rules of the floor plan.

#### Scenario: Waiter exports on A4
- **WHEN** a waiter opens "Floor plan", taps "Export PDF", and confirms the preselected A4
- **THEN** a PDF file with one A4 page is downloaded

#### Scenario: Admin exports on A2
- **WHEN** an admin in the "Plan" view taps "Export PDF" and chooses A2
- **THEN** a PDF file with one A2 page is downloaded

#### Scenario: Nothing placed yet
- **WHEN** no table, zone, or decoration is placed
- **THEN** the "Export PDF" button is not shown

#### Scenario: Unsaved changes in the editor
- **WHEN** an admin moved a table in the "Plan" view without saving
- **THEN** "Export PDF" is disabled with the hint to save the plan first, and after saving it exports the saved plan

#### Scenario: Unknown paper size rejected
- **WHEN** the PDF is requested with a paper size other than A4, A3, or A2
- **THEN** the system rejects the request with a validation error

#### Scenario: Tables off
- **WHEN** the `tables` feature is off and the floor plan PDF is requested
- **THEN** the system rejects the request with the message that tables are switched off

#### Scenario: Not logged in
- **WHEN** the floor plan PDF is requested without a valid session
- **THEN** the system rejects it with 401 Unauthorized

### Requirement: Floor plan PDF layout
The PDF SHALL have exactly one page of the chosen size, in portrait or landscape orientation, whichever shows the plan larger; on a tie portrait. The plan SHALL keep its proportions and orientation (it is not rotated on the page), SHALL be scaled to the largest size that fits the page inside a margin below a title line, and SHALL be centered horizontally. Texts SHALL scale with the plan. The plan SHALL be drawn as vector graphics so it stays sharp at every paper size.

#### Scenario: Wide plan on a landscape page
- **WHEN** a plan of 30 × 20 cells is exported on A4
- **THEN** the page is landscape A4, and the plan fills the height below the title line with its 3 : 2 proportion, centered horizontally, larger than it would be on a portrait page

#### Scenario: Tall plan on a portrait page
- **WHEN** a plan of 20 × 40 cells is exported on A3
- **THEN** the page is portrait A3, and the plan fills the height below the title line with its 1 : 2 proportion, centered horizontally

#### Scenario: Square plan stays portrait
- **WHEN** a plan of 30 × 30 cells is exported on A4
- **THEN** the page is portrait A4, and the plan fills the width inside the margin

#### Scenario: Larger paper gives a larger plan
- **WHEN** the same plan is exported on A4 and on A2
- **THEN** both PDFs show the same layout, and on A2 the plan and its texts are twice as large in each direction

### Requirement: Floor plan PDF content
The PDF SHALL show the title line with the business name and the word "Floor plan" in the installation language, and the same plan the waiters see: the active placed tables with their number and their name if set, round or rectangular, in their group color or the neutral color; the group zones with their names; and the decoration with its text. Inactive tables SHALL be left out. An entrance without text SHALL be labeled with the word "Entrance" in the installation language.

#### Scenario: Plan content in the PDF
- **WHEN** table "12" (group "Terrace", round) and table "5" (no group) are placed, "Terrace" has a zone, a bar counter "Bar" is placed, and the plan is exported
- **THEN** the PDF shows "12" round in the color of "Terrace", "5" in the neutral color, the zone labeled "Terrace", and the bar counter labeled "Bar", each at its place on the plan

#### Scenario: Inactive table left out
- **WHEN** table "T1" is placed and inactive and an admin exports the plan from the "Plan" view
- **THEN** the PDF does not show "T1"

#### Scenario: Title in the installation language
- **WHEN** the installation language is German, the business is named "Café Nesh", and the plan is exported
- **THEN** the title line reads "Café Nesh – Tischplan" and the downloaded file is named "Tischplan.pdf"

#### Scenario: Entrance without text
- **WHEN** an entrance without text is placed, the installation language is French, and the plan is exported
- **THEN** the entrance is labeled "Entrée" in the PDF
