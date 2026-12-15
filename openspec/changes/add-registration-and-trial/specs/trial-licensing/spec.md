# Spec Delta

## Purpose

Defines how long a hosted business may use its installation: the free trial, its end, and the licence that the operator activates after an invoice outside the system.

## ADDED Requirements

### Requirement: Plan of a hosted business
Each hosted business SHALL have a plan, `trial` or `licensed`. A trial SHALL have a last day; a licence SHALL have a last day or be unlimited. Hosted businesses created before this change, and businesses the operator creates without choosing a trial, SHALL be licensed without a last day. On-site installations SHALL have no plan and no limits.

#### Scenario: Existing business after the update
- **WHEN** a server with the existing business `sonne` is updated
- **THEN** `sonne` is licensed without a last day and shows no trial hint

#### Scenario: On-site installation
- **WHEN** an admin logs in to an on-site installation
- **THEN** the app shows nothing about trial or licence

### Requirement: Trial period
A trial SHALL include all functions and SHALL start on the day the installation is ready. Its length SHALL be set by the operator and SHALL be 30 days by default. A later change of the length SHALL NOT affect running trials.

#### Scenario: Default length
- **WHEN** an installation becomes ready on 1 March with the default length
- **THEN** the last trial day is 31 March

### Requirement: Trial hint in the app
During a trial, the app SHALL show admins the remaining days and the last day on every section. Waiters and stations SHALL NOT see the hint. The hint SHALL NOT cover controls on phones.

#### Scenario: Admin during the trial
- **WHEN** an admin logs in 12 days before the last trial day
- **THEN** the app shows that 12 days remain, with the last day

#### Scenario: Waiter during the trial
- **WHEN** a waiter logs in during the trial
- **THEN** no trial hint is shown

### Requirement: Reminder e-mails
The system SHALL remind the registrant by e-mail 7 days and 1 day before the last trial day and SHALL inform them when the trial has ended. Each e-mail SHALL contain a link to request a licence and SHALL be sent once per last day. No reminder SHALL be sent for a licensed business.

#### Scenario: Reminder before the end
- **WHEN** 7 days remain in the trial of `baeren`
- **THEN** the registrant gets one e-mail with the last day and the licence link

#### Scenario: Trial extended
- **WHEN** the operator extends the trial after the 7-day reminder was sent
- **THEN** the registrant gets new reminders for the new last day

### Requirement: Suspension at the end of the trial
A trial SHALL be usable through its whole last day. On the following day at 05:00 local time, or as soon as possible afterwards, the business SHALL be suspended without operator action. All its data SHALL be kept. A licensed business SHALL NOT be suspended automatically.

#### Scenario: Service past midnight
- **WHEN** the last trial day is 31 March and a waiter sends an order on 1 April at 00:30
- **THEN** the order is accepted

#### Scenario: Trial ended
- **WHEN** it is 1 April at 05:10 and no licence was activated
- **THEN** the business is suspended and nobody can log in

#### Scenario: Server was off at 05:00
- **WHEN** the server starts again at 09:00 on the day after the last trial day
- **THEN** the business is suspended shortly afterwards

### Requirement: Licence request
The contact of a business SHALL be able to request a licence during the trial and after its end. The request page SHALL ask for billing name, billing address, contact and an optional message. Submitting SHALL inform the operator by e-mail and confirm the receipt to the contact. It SHALL NOT change plan or last day.

#### Scenario: Request during the trial
- **WHEN** an admin opens the licence request from the trial hint and submits the billing details
- **THEN** the operator gets an e-mail with business code and billing details, and the trial continues unchanged

#### Scenario: Request after suspension
- **WHEN** the contact opens the licence link from the e-mail about the ended trial
- **THEN** the request page works although the installation is suspended

#### Scenario: Submitted twice
- **WHEN** a request is already open and the contact submits again
- **THEN** the open request is updated and no second request exists

### Requirement: Access to the licence request
Only holders of the personal licence link SHALL be able to open the licence request of a business. The hosting domain SHALL offer to send the link again to the registered e-mail address, and its answer SHALL NOT reveal whether the business code and the address belong together.

#### Scenario: Link sent again
- **WHEN** someone enters the code `baeren` and the registered e-mail address
- **THEN** the link is sent to that address

#### Scenario: Wrong address
- **WHEN** someone enters the code `baeren` and another e-mail address
- **THEN** the page shows the same answer and no e-mail is sent

### Requirement: No licence offer in the iOS app
In the iOS app, the trial hint SHALL show only the remaining days and that details were sent by e-mail. It SHALL NOT offer a button or link to request a licence.

#### Scenario: Admin on an iPhone
- **WHEN** an admin opens the iOS app during the trial
- **THEN** the remaining days are shown without a licence button

### Requirement: Licence activation by the operator
The operator SHALL be able to activate or extend a licence with one command, given the business code and a last day or "unlimited". If the business is suspended, the command SHALL resume it. The contact SHALL get a confirmation by e-mail, an open licence request SHALL be closed, and the app SHALL stop showing the trial hint without interrupting a running installation.

#### Scenario: Licence during the trial
- **WHEN** the operator activates a licence for the running trial `baeren`
- **THEN** staff stay logged in and can keep sending orders, and the trial hint disappears when the app next loads the settings

#### Scenario: Licence after suspension
- **WHEN** the operator activates a licence for the suspended `baeren`
- **THEN** `baeren` is reachable again with all its data

#### Scenario: Last day in the past
- **WHEN** the operator enters a last day that has already passed
- **THEN** the command fails and nothing is changed

### Requirement: Trial extension by the operator
The operator SHALL be able to set a new last trial day with one command. If the business was suspended because its trial ended, the command SHALL resume it.

#### Scenario: Extend an ended trial
- **WHEN** the operator extends the ended trial of `baeren` by two weeks
- **THEN** `baeren` is reachable again and is suspended only after the new last day

### Requirement: End of a licence
The operator SHALL be informed by e-mail 30 days and 7 days before the last day of a licence and when it has passed. The business SHALL keep working until the operator suspends it.

#### Scenario: Licence not renewed in time
- **WHEN** the last day of the licence of `baeren` has passed
- **THEN** the operator has been informed and `baeren` still works

### Requirement: Overview for the operator
The operator SHALL be able to list all hosted businesses with plan, last day and state, and all open registrations and licence requests with their status.

#### Scenario: List businesses
- **WHEN** the operator lists the businesses
- **THEN** `baeren` appears with plan `trial` and its last day, and `sonne` with plan `licensed`
