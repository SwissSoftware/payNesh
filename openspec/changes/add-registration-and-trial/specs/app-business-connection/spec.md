# Spec Delta

## MODIFIED Requirements

### Requirement: Confirm the business before connecting
Before saving a business code, the app SHALL fetch the business name of that code and ask the user to confirm it. An unknown code, a suspended business, a business whose trial has ended, or a missing connection SHALL each be reported with its own message, and no business SHALL be saved.

#### Scenario: Correct code
- **WHEN** the user enters `baeren` and confirms "Restaurant Bären"
- **THEN** the app saves the business and shows the login screen with "Restaurant Bären"

#### Scenario: Unknown code
- **WHEN** the user enters a code that belongs to no business
- **THEN** the app shows "Business code not found" and keeps asking for the code

#### Scenario: No internet
- **WHEN** the user enters a code while the device has no connection
- **THEN** the app shows that there is no connection, saves nothing, and lets the user try again

#### Scenario: Trial ended
- **WHEN** the user enters the code of a business whose trial has ended
- **THEN** the app shows that the trial has ended and that the contact person has received an e-mail, and saves nothing

## ADDED Requirements

### Requirement: Registration from the app
The business-code screen of a store build SHALL offer to register a new business when the hosting server has registration switched on. It SHALL open the registration form in the browser in the app language. If registration is off or cannot be checked, the screen SHALL work without the offer.

#### Scenario: Open the registration
- **WHEN** a user without a business code taps "Register a new business"
- **THEN** the registration form opens in the browser in the app language

#### Scenario: Registration switched off
- **WHEN** the hosting server has registration switched off
- **THEN** the business-code screen shows only the code entry

### Requirement: Ended trial on a connected device
On a device already connected to a business, the app SHALL show that the trial has ended when the business is suspended for that reason. The chosen business SHALL stay saved, so the device works again after activation.

#### Scenario: Waiter opens the app after the trial
- **WHEN** a waiter tries to log in on a device connected to `baeren` after its trial has ended
- **THEN** the app shows that the trial has ended, and after a licence is activated the waiter can log in without entering the code again
