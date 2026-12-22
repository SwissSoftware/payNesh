# Spec Delta

## Purpose

Lets guests pay their self-orders online with an external payment provider through the installation's own merchant account, so that only orders with a captured payment are printed.

## ADDED Requirements

### Requirement: Payment provider settings
Admins SHALL be able to save the payment provider credentials of the installation: provider (Payrexx), instance name and API secret. The API secret SHALL never be returned by the system; the settings SHALL only show whether a secret is saved. Admins SHALL be able to test the credentials. Other roles SHALL NOT see or change them.

#### Scenario: Save credentials
- **WHEN** an admin saves the instance "baeren" and an API secret
- **THEN** the settings show the instance "baeren" and "secret saved", but not the secret

#### Scenario: Test credentials
- **WHEN** an admin tests saved credentials with a wrong secret
- **THEN** the system reports that the provider rejected the credentials

#### Scenario: Waiter cannot read credentials
- **WHEN** a waiter requests the payment provider settings
- **THEN** the system rejects the request as forbidden

### Requirement: Payment session
Submitting a guest cart SHALL create one payment at the provider for the order total in the installation's currency, valid for as long as the order waits for payment, and SHALL send the guest to it. The payment SHALL reference the order, so a payment always belongs to exactly one order.

#### Scenario: Pay a cart
- **WHEN** a guest submits a cart of 12.50 and the currency is CHF
- **THEN** the guest is sent to the provider's payment page for 12.50 CHF

### Requirement: Payment methods
The payment page SHALL offer card payment. It SHALL offer TWINT only while the installation's currency is CHF.

#### Scenario: Swiss café
- **WHEN** the currency is CHF and a guest reaches the payment page
- **THEN** TWINT and card payment are offered

#### Scenario: Euro business
- **WHEN** the currency is EUR and a guest reaches the payment page
- **THEN** only card payment is offered

### Requirement: Immediate capture
Payments SHALL be captured immediately when the guest pays. An order SHALL become sent only when the provider confirms a captured payment for the full order total in the installation's currency.

#### Scenario: Wrong amount
- **WHEN** the provider reports a captured payment of 10.00 for an order of 12.50
- **THEN** the order is not sent, and the mismatch is logged for the admin

### Requirement: Verified payment notifications
The system SHALL accept payment notifications from the provider without login, but SHALL only act on a notification after confirming the payment's status directly with the provider using the installation's credentials. Notifications that cannot be confirmed SHALL change nothing.

#### Scenario: Forged notification
- **WHEN** someone posts a notification claiming order 42 was paid, and the provider does not confirm it
- **THEN** order 42 stays waiting for payment, and nothing is printed

#### Scenario: Guest returns before the notification
- **WHEN** the guest returns from the payment page before the provider's notification arrived
- **THEN** the system asks the provider for the payment status, and the order becomes sent if the payment is captured

### Requirement: Idempotent payment confirmation
A captured payment SHALL make its order sent exactly once, however often the provider notifies or the guest returns. Its tickets SHALL be printed once.

#### Scenario: Notification repeated
- **WHEN** the provider sends the notification for the captured payment of order 42 three times
- **THEN** order 42 is sent once and each ticket is printed once

### Requirement: No automatic refund
The system SHALL NOT refund payments. Voiding a paid guest order or cancelling its lines SHALL work as for staff orders and SHALL NOT start a refund; refunds SHALL be made by the business in the provider's dashboard.

#### Scenario: Void a paid guest order
- **WHEN** an admin voids a paid guest order with the reason "kitchen closed"
- **THEN** the order is voided and cancellation tickets are printed, and the payment at the provider is unchanged

### Requirement: Provider is replaceable
The payment provider SHALL be used only through a provider-independent interface, so that another provider can be added without changing the guest ordering page or order handling. Payrexx SHALL be the first provider.

#### Scenario: Only Payrexx selectable
- **WHEN** an admin opens the payment provider settings
- **THEN** Payrexx is the only provider that can be chosen
