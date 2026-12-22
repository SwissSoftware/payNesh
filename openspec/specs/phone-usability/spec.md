# phone-usability Specification

## Purpose

Guarantees that the app stays readable and easy to operate with one hand on phone-width screens: minimum text sizes, minimum touch-target sizes and spacing between adjacent controls, while wider screens keep their denser layout.

## Requirements

### Requirement: Phone layout applies below 720 pixels
The app SHALL use its phone sizing on screens narrower than 720 logical pixels and its regular sizing on wider screens. Resizing a window across the breakpoint SHALL switch the sizing without restarting the app or losing the order being built.

#### Scenario: Phone width uses phone sizing
- **WHEN** the app runs on a screen 390 pixels wide
- **THEN** text and controls use the phone sizes defined in this capability

#### Scenario: Tablet keeps regular sizing
- **WHEN** the app runs on a screen 1280 pixels wide
- **THEN** text and controls keep the sizes they had before this change

#### Scenario: Window resized during an order
- **WHEN** a waiter has 3 items in the draft order and the browser window is narrowed from 1000 to 400 pixels
- **THEN** the phone sizing is applied and the draft still holds the 3 items

### Requirement: Minimum text size on phones
On phones, no text that carries information (labels, prices, hints, statuses, errors, table names) SHALL be smaller than 14 logical pixels at the system's default text scale. The app SHALL honour the system text-scale setting.

#### Scenario: Item price readable
- **WHEN** a waiter on a 360-pixel phone views the "Cola" tile without image
- **THEN** its price "CHF 4.50" is shown at 14 pixels or larger

#### Scenario: Hint and error text readable
- **WHEN** an admin on a phone sees a printer address warning or a settings hint
- **THEN** the text is shown at 14 pixels or larger

#### Scenario: System text scale enlarges text
- **WHEN** the phone's text size is set to 130 %
- **THEN** the app's text is enlarged accordingly and the order screen remains usable without overlapping text

### Requirement: Key order information emphasised on phones
On phones, the item name on a menu tile, the order total and the table number SHALL be shown at least 16 logical pixels high, so the waiter can read them at arm's length. This SHALL also apply to the table number in the compact table chip of the collapsed order bar.

#### Scenario: Total and table readable
- **WHEN** a waiter on a phone has an order for table "12" with a total of 38.00 CHF and the lines are expanded
- **THEN** "Table 12" and "38.00 CHF" are each shown at 16 pixels or larger

#### Scenario: Table chip readable
- **WHEN** a waiter on a phone has an order for table "12" and the lines are collapsed
- **THEN** "12" in the table chip and the total are each shown at 16 pixels or larger, and the chip is at least 48 pixels high

#### Scenario: Long item name fits the tile
- **WHEN** a menu tile without image shows "Spaghetti Carbonara grande" on a 360-pixel phone
- **THEN** the name is shown on up to two lines at 16 pixels or larger, the price stays visible, and nothing overflows the tile

#### Scenario: Collapsed bar fits a narrow phone
- **WHEN** a waiter on a 360-pixel phone with `tables` and `customers` on has table "TERRACE10", a customer, 12 items, and a total of 1234.50 CHF, and the lines are collapsed
- **THEN** the table chip, customer button, total, and expand control are all visible, the item count may be shortened, and nothing overflows horizontally

### Requirement: Minimum touch target on phones
On phones, every tappable control SHALL have a touch area of at least 48 × 48 logical pixels, including icon buttons, chips, tabs, list rows, menu tiles and the send button.

#### Scenario: Quantity buttons on an order line
- **WHEN** a waiter on a 360-pixel phone expands the order lines
- **THEN** the "One less", "One more", note and remove buttons of each line each have a touch area of at least 48 × 48 pixels

#### Scenario: Table chips
- **WHEN** a waiter opens the table picker on a phone
- **THEN** every table chip and group tab is at least 48 pixels high

#### Scenario: Reprint a ticket
- **WHEN** a waiter views an order's tickets on a phone
- **THEN** each ticket row and its "Reprint" button are at least 48 pixels high

### Requirement: Spacing between adjacent controls on phones
On phones, the touch areas of adjacent tappable controls SHALL NOT overlap, and a tap SHALL trigger only the control under the finger.

#### Scenario: Tap between plus and note
- **WHEN** a waiter taps the "One more" button of an order line on a phone
- **THEN** the quantity increases by one and the note dialog does not open

### Requirement: Prominent send button on phones
On phones, the button that sends the order SHALL span the width of the order bar and be at least 48 logical pixels high, with its label at 16 logical pixels or larger.

#### Scenario: Send button size
- **WHEN** a waiter on a 390-pixel phone has a draft order with items
- **THEN** the send button spans the order bar and is at least 48 pixels high

#### Scenario: Collapsed order still sends
- **WHEN** the order lines are collapsed and the waiter taps the send button
- **THEN** the order is sent as before this change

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

### Requirement: Icon-only bottom navigation on phones
On phones, the bottom navigation bar SHALL show each destination, including "More", as an icon without a visible text label, whether it is selected or not. Each destination SHALL keep its localized name as a tooltip and as its accessibility label. The bar SHALL be lower than a labelled bar, and each destination SHALL keep a touch area of at least 48 × 48 logical pixels. Wider screens SHALL keep their labelled side navigation.

#### Scenario: No labels under the icons
- **WHEN** an admin in restaurant mode with German as the app language uses a 390-pixel phone
- **THEN** the bottom bar shows the icons of its three sections and the "More" icon, and no text such as "Bestellung" or "Mehr" is visible in the bar

#### Scenario: Selected destination without label
- **WHEN** a waiter on a phone taps the second destination in the bottom bar
- **THEN** that section opens, its destination is highlighted, and still no label is shown in the bar

#### Scenario: Name available on long press and to screen readers
- **WHEN** a waiter on a phone with English as the app language long-presses the "Order" destination, or a screen reader focuses it
- **THEN** the tooltip shows "Order" and the screen reader announces "Order"

#### Scenario: More content height
- **WHEN** a waiter opens the order screen on a 390 × 800 pixel phone
- **THEN** the bottom bar is lower than the 80-pixel labelled bar it replaces, and the section content above it is taller by the same amount

#### Scenario: Touch targets kept
- **WHEN** an admin on a 360-pixel phone sees four destinations in the bottom bar
- **THEN** each destination has a touch area of at least 48 × 48 pixels and the touch areas do not overlap

#### Scenario: Tablet side navigation unchanged
- **WHEN** the app runs on a screen 1280 pixels wide
- **THEN** the side navigation shows each section with its icon and text label as before this change
