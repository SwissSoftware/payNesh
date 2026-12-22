# floor-plan Specification

## Purpose

Gives the venue one floor plan on which the admin places tables, table group zones, and decoration, so that waiters can see where each table is.

## Requirements

### Requirement: One floor plan per installation
Each installation SHALL have exactly one floor plan, a grid with a width and height of 10 to 100 cells set by the admin. A new installation SHALL start with an empty plan of 30 × 20 cells.

#### Scenario: Empty plan at start
- **WHEN** an admin opens the plan of an installation where nothing was placed yet
- **THEN** an empty grid of 30 × 20 cells is shown and all tables are listed as not placed

#### Scenario: Change the plan size
- **WHEN** an admin sets the plan size to 40 × 25 and saves
- **THEN** the admin and the waiters see a plan of 40 × 25 cells

#### Scenario: Size out of range rejected
- **WHEN** an admin saves a plan width of 9 or 101 cells
- **THEN** the system rejects it with a validation error and the plan stays unchanged

#### Scenario: Shrinking cuts off placed items
- **WHEN** table "12" is placed at column 35 and an admin saves a plan width of 30
- **THEN** the system rejects it with a validation error naming table "12" and the plan stays unchanged

### Requirement: Place tables on the plan
An admin SHALL be able to place any table on the plan with a position, a width and height of 1 to 10 cells, and a shape, round or rectangular, and to move, resize, or remove it. Each table SHALL be placed at most once and SHALL lie fully inside the plan. Placing a table SHALL NOT change its number, name, group, or state.

#### Scenario: Place a table
- **WHEN** an admin places table "12" at column 4, row 2 as a rectangle of 2 × 1 cells and saves
- **THEN** the plan shows table "12" there with that size and shape, and table "12" is no longer listed as not placed

#### Scenario: Move and reshape a table
- **WHEN** table "12" is placed and an admin moves it to column 10, row 6, makes it round, and saves
- **THEN** the plan shows table "12" round at column 10, row 6

#### Scenario: Remove a table from the plan
- **WHEN** an admin removes table "12" from the plan and saves
- **THEN** table "12" is not shown on the plan, is listed as not placed again, and still exists in the table list

#### Scenario: Table outside the plan rejected
- **WHEN** an admin saves table "12" at column 29 with width 3 on a plan 30 cells wide
- **THEN** the system rejects it with a validation error and the plan stays unchanged

#### Scenario: Unknown table rejected
- **WHEN** a plan is saved with a table that does not exist
- **THEN** the system rejects it with a validation error and the plan stays unchanged

### Requirement: Group zones on the plan
An admin SHALL be able to draw at most one rectangular zone per table group, inside the plan, and to move, resize, or remove it. A zone SHALL be labeled with the group name. Each group SHALL have a color, used for its zone and for its tables on the plan. Tables without group SHALL be shown in a neutral color.

#### Scenario: Draw a zone for a group
- **WHEN** an admin draws the zone of the group "Terrace" from column 20, row 0 to column 29, row 9 and saves
- **THEN** the plan shows a rectangle labeled "Terrace" there in the color of "Terrace"

#### Scenario: Tables shown in their group color
- **WHEN** table "T1" is in "Terrace" and table "5" has no group
- **THEN** "T1" is shown in the color of "Terrace" and "5" in the neutral color

#### Scenario: Renamed group
- **WHEN** an admin renames the group "Terrace" to "Garden"
- **THEN** its zone is labeled "Garden" without changing the plan

#### Scenario: Table outside its group's zone
- **WHEN** table "T1" is in "Terrace" but placed outside the zone of "Terrace"
- **THEN** the plan saves and shows it there; its color still shows its group

### Requirement: Decoration on the plan
An admin SHALL be able to add, move, resize, and remove decoration elements: wall, bar counter, entrance, and text label. Each element SHALL lie inside the plan and MAY have a text of at most 40 characters; a text label SHALL have a text. Decoration SHALL NOT be a table and SHALL NOT be selectable when taking an order.

#### Scenario: Add a bar counter
- **WHEN** an admin adds a bar counter of 6 × 1 cells at column 0, row 19 with text "Bar" and saves
- **THEN** the plan shows the bar counter labeled "Bar" there

#### Scenario: Text label without text rejected
- **WHEN** an admin saves a text label with an empty text
- **THEN** the system rejects it with a validation error and the plan stays unchanged

#### Scenario: Text too long rejected
- **WHEN** an admin saves an element with a text of 41 characters
- **THEN** the system rejects it with a validation error and the plan stays unchanged

### Requirement: Save the plan as a whole
The admin SHALL edit the plan locally and save it with one action. Saving SHALL replace the whole plan (size, table placements, zones, decoration) at once or change nothing. Tables not in the saved plan SHALL be not placed. Leaving the editor with unsaved changes SHALL ask before discarding them.

#### Scenario: Save several changes at once
- **WHEN** an admin moves two tables, adds a wall, and saves
- **THEN** all three changes are stored together

#### Scenario: Invalid item keeps the plan
- **WHEN** an admin saves a plan in which one of five tables lies outside the plan
- **THEN** nothing is stored and the admin sees which table is invalid

#### Scenario: Leave with unsaved changes
- **WHEN** an admin moved a table without saving and switches to the list view
- **THEN** the app asks whether to discard the changes, and staying keeps them

#### Scenario: Table deleted meanwhile
- **WHEN** another admin deleted table "8" while this admin edited the plan with "8" placed, and this admin saves
- **THEN** the system rejects it with a validation error, and after reloading the plan "8" is gone

### Requirement: Plan editing needs a wide screen
The plan editor SHALL be available on screens at least 720 px wide. On narrower screens the admin SHALL see the plan read-only with a hint to edit it on a tablet or computer.

#### Scenario: Admin on a phone
- **WHEN** an admin opens the plan on a screen 400 px wide
- **THEN** the plan is shown read-only with the hint, and no edit controls are shown

#### Scenario: Admin on a tablet
- **WHEN** an admin opens the plan on a screen 1024 px wide
- **THEN** the editor with the list of tables not placed and the decoration elements is shown

### Requirement: Floor plan for waiters
A logged-in waiter or admin SHALL be able to open a read-only "Floor plan" section that shows the plan with the active placed tables, each with its number and its name if set, the group zones with their names, and the decoration. The plan SHALL fit the screen at first and SHALL be zoomable and movable. Tapping a table SHALL do nothing.

#### Scenario: Waiter looks up a table
- **WHEN** tables "12" and "T1" are placed and a waiter opens "Floor plan"
- **THEN** the waiter sees the whole plan with "12" and "T1" at their places, the zones, and the decoration

#### Scenario: Inactive table hidden
- **WHEN** table "T1" is placed and inactive
- **THEN** the waiter does not see "T1", and the admin editor shows it marked as inactive at its place

#### Scenario: Reactivated table returns to its place
- **WHEN** table "T1" was placed, deactivated, and reactivated
- **THEN** the waiter sees "T1" again at its former place

#### Scenario: Nothing placed yet
- **WHEN** no table, zone, or decoration is placed and a waiter opens "Floor plan"
- **THEN** a message says that no floor plan was set up yet

#### Scenario: Plan changed by an admin
- **WHEN** an admin saves a changed plan while a waiter has "Floor plan" open
- **THEN** the waiter sees the changed plan after reopening the section or refreshing it

### Requirement: Plan follows tables and groups
Deleting a table SHALL remove it from the plan. Deleting a group SHALL remove its zone; its tables stay placed and are shown in the neutral color. Changing a table's number or name SHALL show the new values on the plan.

#### Scenario: Delete a placed table
- **WHEN** table "8" is placed and an admin deletes it
- **THEN** "8" is no longer on the plan, and a new table "8" starts not placed

#### Scenario: Delete a group with a zone
- **WHEN** the group "Terrace" has a zone and placed tables "T1", "T2", and an admin deletes the group
- **THEN** the zone is gone and "T1" and "T2" stay at their places in the neutral color

#### Scenario: Renumber a placed table
- **WHEN** placed table "12" is renumbered to "14"
- **THEN** the plan shows "14" at the same place

### Requirement: Floor plan access
Only admins SHALL be able to change the floor plan. Waiters SHALL only be able to read it. The plan SHALL be available only while the `tables` feature is on.

#### Scenario: Waiter cannot change the plan
- **WHEN** a waiter tries to save the floor plan
- **THEN** the system rejects the request with 403 Forbidden and nothing changes

#### Scenario: Not logged in
- **WHEN** a request for the floor plan has no valid session
- **THEN** the system rejects it with 401 Unauthorized

#### Scenario: Tables off
- **WHEN** the `tables` feature is off
- **THEN** the "Floor plan" section and the "Plan" view are not shown, and floor plan requests are rejected with a message that tables are switched off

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
