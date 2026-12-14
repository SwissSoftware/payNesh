# Spec Delta

## ADDED Requirements

### Requirement: Navigation menus stay clear of the system bars on phones
On phones, the "More" navigation menu SHALL show each of its entries in the area that the system status bar and system navigation bar leave free, so every entry is fully visible and tappable. When the entries do not fit that area, the menu SHALL scroll instead of cutting entries off.

#### Scenario: Salon admin opens More above the Android navigation bar
- **WHEN** an admin in salon mode on a 390 × 800 pixel Android phone with a 48-pixel system navigation bar taps "More"
- **THEN** "Invoices", "Services", "Report", "Services setup", "Printers", "Staff" and "Settings" are each reachable in the menu, and no entry is drawn behind the system navigation bar

#### Scenario: Last entry reachable on a short phone
- **WHEN** an admin in salon mode on a 360 × 640 pixel phone opens "More" and the entries do not fit
- **THEN** the menu scrolls, and after scrolling "Settings" is fully visible above the system navigation bar and opens the settings when tapped

#### Scenario: Short menu stays compact
- **WHEN** an admin with fewer "More" entries than fit the screen opens "More"
- **THEN** the menu is only as tall as its entries plus the system navigation bar inset, and it does not scroll

#### Scenario: Menu stays below the status bar
- **WHEN** the "More" menu grows to the full available height
- **THEN** its top edge and drag handle stay below the system status bar
