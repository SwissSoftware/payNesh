# Spec Delta

## ADDED Requirements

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
