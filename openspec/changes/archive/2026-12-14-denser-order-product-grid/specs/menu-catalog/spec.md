## MODIFIED Requirements

### Requirement: Waiter menu view
The waiter app SHALL show active items grouped by category, ordered by display order, with image, name, and price, except as stated in "Image tiles without price on the order screen". Tiles SHALL NOT show a type badge; the image identifies the item. Each tile's border SHALL have the colour of its category, picked automatically from a fixed palette by the category's position in the menu, so the same category has the same colour with or without a filter. Users SHALL be able to filter by category.

#### Scenario: Browse by category
- **WHEN** a waiter selects the category "Pizzas"
- **THEN** only the active items in "Pizzas" are shown as tiles with their name, with image where one was uploaded, and with price where no image was uploaded or outside the order screen

#### Scenario: No type badge
- **WHEN** a waiter views the tiles "Cola" and "Margherita"
- **THEN** both tiles show their name, and no food or drink badge

#### Scenario: Border colour per category
- **WHEN** a waiter views "All", and "Cola" and "Fanta" are in "Soft drinks" and "Margherita" is in "Pizza"
- **THEN** "Cola" and "Fanta" have the same border colour, "Margherita" has a different one, and filtering by "Pizza" keeps the colour of "Margherita"

## ADDED Requirements

### Requirement: Image tiles without price on the order screen
On the order screen, the tile of an item with an uploaded image SHALL show the image and the item's name, and SHALL NOT show the price. A duration, if set, SHALL stay on the tile. Compact tiles of items without an image SHALL keep showing name and price. The read-only menu view SHALL keep showing the price on every tile.

#### Scenario: Image tile hides the price
- **WHEN** "Cola" has an image and the price 4.50, and a waiter opens the order screen
- **THEN** the "Cola" tile shows the image and "Cola", and no "4.50"

#### Scenario: Compact tile keeps the price
- **WHEN** "Fanta" has no image and the price 4.50, and a waiter opens the order screen
- **THEN** the "Fanta" tile shows "Fanta" and "4.50 CHF"

#### Scenario: Image cannot be loaded
- **WHEN** the image of "Cola" cannot be loaded on the order screen
- **THEN** the tile shows the neutral placeholder and "Cola", and still no price

#### Scenario: Duration stays on an image tile
- **WHEN** "Facial" has an image, the price 120.00, and a duration of 60 minutes, and staff open the order screen
- **THEN** the tile shows "Facial" and "60 min", and no "120.00"

#### Scenario: Menu view keeps the price
- **WHEN** a waiter opens the read-only menu view and "Cola" has an image
- **THEN** the "Cola" tile shows its price

### Requirement: Tight product grid
The product tiles SHALL be separated by a gap of at most 4 logical pixels, and the grid SHALL have at most 8 logical pixels of padding to the screen edges. With "Auto", the number of columns SHALL stay the same as before this change, so each tile becomes slightly larger. Tiles SHALL keep their category border colour and a touch target of at least 48 × 48 logical pixels.

#### Scenario: More of the tile, less of the gap
- **WHEN** a waiter opens the order screen on a 360-pixel phone with "Auto"
- **THEN** the menu shows 2 columns, the tiles are 4 pixels or less apart, and each tile is wider than before this change

#### Scenario: Fixed columns
- **WHEN** a waiter has chosen 3 products per row on a 360-pixel phone
- **THEN** 3 tiles fit in each row with gaps of 4 pixels or less, and nothing overflows

### Requirement: Products per row behind an icon
The choice of products per row (Auto, 1, 2, 3, 4) SHALL be offered from a single icon button at the end of the category filter row, and SHALL NOT take a row of its own. Tapping the icon SHALL show the choices with the current one marked. The choice SHALL be stored on the device and restored as before.

#### Scenario: No extra row
- **WHEN** a waiter opens the order screen
- **THEN** no "Products per row" row is shown between the category filter and the tiles, and the category filter row ends with a grid icon

#### Scenario: Choose three per row
- **WHEN** the waiter taps the grid icon and chooses "3"
- **THEN** the menu shows 3 tiles per row, and after an app restart it still shows 3 per row

#### Scenario: Back to automatic
- **WHEN** the waiter taps the grid icon and chooses "Auto"
- **THEN** the number of columns follows the screen width again
