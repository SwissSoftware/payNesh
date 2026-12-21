# Spec Delta

## ADDED Requirements

### Requirement: Section headers of the admin table list on phones
On phones, a section header of the admin table list SHALL show the table count on the same line as the group name, directly after it, and its actions in a row below the name. Tapping the header and the layout on larger screens SHALL stay unchanged.

#### Scenario: Count next to the group name
- **WHEN** the group "Terrace" has 2 tables and an admin opens the table list on a phone 360 pixels wide at 130 % text size
- **THEN** "2 tables" is shown on one line, on the same line as "Terrace" and directly after it

#### Scenario: Actions below the name
- **WHEN** an admin opens the table list on a phone and the group "Terrace" is not the first or last group
- **THEN** the collapse, move up, move down, and delete buttons of "Terrace" are shown in a row below the name "Terrace"

#### Scenario: "No group" and selection mode
- **WHEN** an admin on a phone views the "No group" section, or any section in selection mode
- **THEN** the collapse button is shown below the name, in the same place as for group sections

#### Scenario: Long group name
- **WHEN** a group is named "Terrace by the lake, south side" and an admin opens the table list on a phone 360 pixels wide
- **THEN** the name is cut off and its table count is still fully visible on the same line

#### Scenario: Tapping the header on a phone
- **WHEN** an admin on a phone taps the name of the group "Terrace" outside selection mode
- **THEN** the rename dialog for "Terrace" opens

#### Scenario: Tablet layout unchanged
- **WHEN** an admin opens the table list on a screen 1280 pixels wide
- **THEN** the count is shown below the group name and the actions on the right of the header, as before
