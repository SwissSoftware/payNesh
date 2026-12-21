# Spec Delta

## ADDED Requirements

### Requirement: Collapse groups in the admin table list
An admin SHALL be able to collapse and expand each section of the admin table list, including "No group", from its header. A collapsed section SHALL show only its header with the group name and table count and SHALL hide its tables. Group actions in the header SHALL work the same in both states.

#### Scenario: Collapse a group
- **WHEN** the group "Terrace" has tables "T1" and "T2" and the admin collapses "Terrace"
- **THEN** the header "Terrace" with "2 tables" is still shown, and "T1" and "T2" are hidden

#### Scenario: Expand a group
- **WHEN** the group "Terrace" is collapsed and the admin expands it
- **THEN** "T1" and "T2" are shown again under "Terrace"

#### Scenario: Collapse "No group"
- **WHEN** table "X1" has no group and the admin collapses "No group"
- **THEN** only the header "No group" is shown and "X1" is hidden

#### Scenario: Move a collapsed group
- **WHEN** "Row 2" is collapsed and the admin moves it above "Row 1"
- **THEN** "Row 2" is shown before "Row 1" and stays collapsed

#### Scenario: Rename a collapsed group
- **WHEN** "Row 2" is collapsed and the admin renames it to "Window row"
- **THEN** the header shows "Window row" and the section stays collapsed

### Requirement: Collapse or expand all groups
The admin table list SHALL offer one control that collapses all sections. When all sections are collapsed, the same control SHALL expand all sections.

#### Scenario: Collapse all
- **WHEN** groups "Row 1", "Row 2", and "Terrace" exist, "Row 1" is collapsed, and the admin uses "Collapse all"
- **THEN** all three sections and "No group", if shown, are collapsed

#### Scenario: Expand all
- **WHEN** all sections are collapsed and the admin uses "Expand all"
- **THEN** all sections are expanded and all tables are shown

### Requirement: Collapsed groups remembered on the device
The collapsed sections SHALL be remembered on the device for each logged-in user and applied when the admin opens the table list again. New groups SHALL start expanded. A remembered group that no longer exists SHALL be ignored.

#### Scenario: Reopen the table list
- **WHEN** the admin collapses "Terrace", leaves the Tables screen, and opens it again
- **THEN** "Terrace" is still collapsed and the other sections are expanded

#### Scenario: New group starts expanded
- **WHEN** all sections are collapsed and the admin creates the group "Garden"
- **THEN** "Garden" is shown expanded

#### Scenario: Another user on the same device
- **WHEN** admin A collapsed "Terrace" and admin B logs in on the same device
- **THEN** admin B sees "Terrace" expanded

### Requirement: Selecting tables of a collapsed group
In selection mode, the checkbox of a collapsed section SHALL select or clear all its tables without expanding it, and the selected count SHALL include them.

#### Scenario: Select all tables of a collapsed group
- **WHEN** "Terrace" with tables "T1", "T2", "T3" is collapsed and the admin, in selection mode, ticks the "Terrace" checkbox
- **THEN** the selected count shows 3, "Terrace" stays collapsed, and deleting deletes "T1", "T2", and "T3"
