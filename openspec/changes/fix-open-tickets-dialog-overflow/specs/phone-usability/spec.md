# Spec Delta

## ADDED Requirements

### Requirement: Dialogs fit on phones
On phones as narrow as 360 logical pixels, the printer open-tickets dialog SHALL fit the screen without overflow. When its content is taller than the available height, the content SHALL scroll while the action buttons stay visible and never cover text. Long choices in its target list SHALL be shortened with an ellipsis.

#### Scenario: Deleting a printer with open tickets on a phone
- **WHEN** an admin on a 360 × 640 pixel phone with text scale 1.3 deletes "111 rakija", which has 5 open tickets, and other active printers exist
- **THEN** the dialog shows no overflow, its explanations can be scrolled into view, and "Cancel", "Discard" and "Redirect" are fully visible and tappable without overlapping text

#### Scenario: Long target printer name
- **WHEN** the suggested redirect target is a USB printer named "Kitchen downstairs main counter"
- **THEN** the "Redirect to" field shows the label shortened with an ellipsis within the dialog width, and the full list still lets the admin pick any active printer

#### Scenario: Tablet layout unchanged
- **WHEN** an admin on a 1280-pixel-wide screen deletes a printer with open tickets
- **THEN** the dialog has the same width and content as before this change and does not scroll
