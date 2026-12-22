# Spec Delta

## ADDED Requirements

### Requirement: Business logo in the top bar
When the business has uploaded a logo, the home screen's top bar SHALL show it after the compact PayNesh POS logo and before the section title, for every role and every section. The business logo SHALL keep its aspect ratio, SHALL NOT be taller than the PayNesh mark, and SHALL never replace the PayNesh POS logo. Without an uploaded logo the top bar SHALL look as before.

#### Scenario: Business with an uploaded logo
- **GIVEN** `baeren` has uploaded a logo
- **WHEN** a waiter is logged in and on "Orders"
- **THEN** the top bar shows the compact PayNesh POS logo, then the business logo, then the title "Orders"

#### Scenario: Station role
- **GIVEN** the business has uploaded a logo
- **WHEN** a kitchen station is logged in
- **THEN** its top bar shows the business logo next to the PayNesh POS logo

#### Scenario: Business without a logo
- **GIVEN** the business has not uploaded a logo
- **WHEN** any user is on the home screen
- **THEN** the top bar shows only the compact PayNesh POS logo and the section title, as before

#### Scenario: Wide logo on a phone
- **GIVEN** the business has uploaded a very wide logo (e.g. 1200 × 200 px)
- **WHEN** a waiter uses a 360 px wide phone
- **THEN** the logo is scaled down to fit a limited width without distortion, and the PayNesh mark, the user name and the logout button stay visible; the section title is shortened with an ellipsis if needed

#### Scenario: Logo cannot be loaded
- **GIVEN** the business has a logo, but the image cannot be loaded (e.g. no network)
- **WHEN** the home screen is shown
- **THEN** the top bar shows no business logo, no broken-image icon and no error, and works as before

#### Scenario: Settings still loading
- **WHEN** the home screen is shown before the settings have loaded
- **THEN** the top bar shows only the PayNesh POS logo

### Requirement: Business logo updates in the top bar
After an admin uploads, replaces or removes the business logo, the top bar on that device SHALL show the new state without a restart. Other devices SHALL show the new state after they next load the settings, at the latest when the app is started again or brought back to the foreground.

#### Scenario: Admin uploads a logo
- **GIVEN** the business has no logo
- **WHEN** an admin uploads a logo in the settings
- **THEN** the top bar on the admin's device shows the new logo right away

#### Scenario: Admin removes the logo
- **GIVEN** the business has a logo
- **WHEN** an admin removes it in the settings
- **THEN** the business logo disappears from the top bar on the admin's device right away

#### Scenario: Waiter device after a change
- **GIVEN** an admin has replaced the logo while a waiter's app was in the background
- **WHEN** the waiter brings the app back to the foreground
- **THEN** the waiter's top bar shows the new logo

### Requirement: Business logo accessibility
Screen readers SHALL announce the business logo once as the logo of the business, using the business name when one is set, in the app's current language, separately from the "PayNesh POS" announcement.

#### Scenario: Screen reader on the home screen
- **GIVEN** "Restaurant Bären" has uploaded a logo and the app language is German
- **WHEN** a screen reader reads the top bar
- **THEN** it announces "PayNesh POS" once and "Logo Restaurant Bären" once

## MODIFIED Requirements

### Requirement: Product logo separate from business logo
The product logo SHALL NOT replace or alter the business logo that admins upload for receipts and tickets, and SHALL NOT be printed on receipts or tickets. In the app, the business logo SHALL only be shown in addition to the product logo (see "Business logo in the top bar"), never instead of it.

#### Scenario: Business with its own logo
- **WHEN** a business has uploaded its own logo and logo printing on receipts is on
- **THEN** receipts print the business logo only, and the app screens still show the PayNesh POS logo, with the business logo next to it in the home top bar
