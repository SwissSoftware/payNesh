# Spec Delta

## MODIFIED Requirements

### Requirement: No horizontal overflow on phones
On phones as narrow as 360 logical pixels, the order screen, menu, table picker, order history, order details, settings and the admin table list, including its selection mode, SHALL fit the screen width without horizontal clipping or overflow; long text SHALL wrap or be shortened with an ellipsis.

#### Scenario: Narrow phone order screen
- **WHEN** a waiter uses the order screen on a phone 360 pixels wide with an order line named "Spaghetti Carbonara grande" and quantity 12
- **THEN** the name, quantity and all line buttons are visible and nothing overflows horizontally

#### Scenario: Selecting tables on a narrow phone
- **WHEN** an admin starts selection mode on the admin table list on a phone 360 pixels wide at 130 % text size, in English or French, and selects 3 tables
- **THEN** the selection hint, the selected count, the cancel button and the delete button are fully visible, and nothing overflows horizontally

#### Scenario: Cancel selection on a phone
- **WHEN** an admin in selection mode on a phone taps the cancel button, labelled "Cancel"
- **THEN** selection mode ends and no table is deleted
