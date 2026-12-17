# Spec Delta

## ADDED Requirements

### Requirement: Found printers are shown in full
In the printer search result, each printer's address, state and hint SHALL use the full width of the row beside the printer icon, wrapping instead of being cut off. The action for a printer ("Add" or the link to its web configuration) SHALL be shown below that printer's details and above the next printer, never beside the details.

#### Scenario: Add button below the printer on a phone
- **WHEN** an admin on a 390-pixel-wide phone at the default text size searches and 192.168.1.133 is found ready
- **THEN** "192.168.1.133" is shown on one line, its state is shown below it, and "Add" is shown below the state

#### Scenario: Enlarged text
- **WHEN** an admin on a 360-pixel-wide phone with text scale 1.3 searches and a ready printer with a hint is found
- **THEN** the address, state and hint are completely visible, "Add" is below them, and nothing overflows

#### Scenario: Several printers found
- **WHEN** the search finds two ready printers
- **THEN** each "Add" button is below its own printer and above the next one, and tapping it opens the printer form with the address of its own printer

#### Scenario: Printer with ePOS-Print off
- **WHEN** the search finds a printer with ePOS-Print off
- **THEN** the link to its web configuration is shown below its address and state

#### Scenario: Printer without an action
- **WHEN** the search finds a printer that is already added
- **THEN** its address and state are shown without a button and without an empty gap for one

#### Scenario: Wide screen
- **WHEN** an admin on a 1280-pixel-wide screen searches and a ready printer is found
- **THEN** "Add" is shown below the printer's details, as on a phone
