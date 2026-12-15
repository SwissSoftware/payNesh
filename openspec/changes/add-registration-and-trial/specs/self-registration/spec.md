# Spec Delta

## Purpose

Lets a business register itself for paynesh and receive its own hosted trial installation without work by the operator, while protecting the server against abuse and overload.

## ADDED Requirements

### Requirement: Public registration form
The hosting domain SHALL offer a registration form without login. It SHALL ask for business name, business code, contact name, e-mail address, language, an optional phone number, and acceptance of the terms and the privacy policy, both linked. Invalid fields SHALL be reported next to the field, and the other entries SHALL be kept.

#### Scenario: Complete registration
- **WHEN** a visitor fills in all required fields, accepts the terms and submits the form
- **THEN** a page says that a confirmation e-mail was sent, and no installation exists yet

#### Scenario: Terms not accepted
- **WHEN** a visitor submits the form without accepting the terms
- **THEN** the form reports the missing acceptance, keeps the other entries, and sends no e-mail

#### Scenario: Unsafe business name
- **WHEN** a visitor enters a business name with a line break, `$`, a backslash or a quotation mark
- **THEN** the form rejects the name and describes the allowed characters

### Requirement: Choice of the business code
The form SHALL suggest a business code from the business name, and the visitor SHALL be able to change it. The code SHALL follow the rules for business codes. A code that is in use, was used before, is reserved by an open registration, or is on the list of reserved names SHALL be rejected.

#### Scenario: Suggested code
- **WHEN** a visitor enters the business name "Restaurant Bären"
- **THEN** the form suggests the code `restaurant-baeren`

#### Scenario: Code taken
- **WHEN** a visitor submits the code `baeren` and a business with that code exists
- **THEN** the form says that the code is not available and keeps the other entries

#### Scenario: Reserved name
- **WHEN** a visitor submits the code `www`
- **THEN** the form says that the code is not available

### Requirement: Language of the registration
The registration pages SHALL be available in German, English, French, Italian and Spanish. They SHALL start in the browser language if supported, otherwise in English, and the visitor SHALL be able to switch. The chosen language SHALL be used for all e-mails to the registrant and SHALL become the business language of the new installation.

#### Scenario: French registration
- **WHEN** a visitor registers with the language French and the installation is created
- **THEN** the e-mails are in French and the installation has the business language `fr` with the French default terms

### Requirement: E-mail confirmation
The system SHALL create an installation only after the registrant has confirmed the e-mail address through a link that is valid for 48 hours and usable once. Opening the link alone SHALL NOT confirm the registration, because mail scanners open links too.

#### Scenario: Link opened by a mail scanner
- **WHEN** the confirmation link is opened but the form on the page is not submitted
- **THEN** no installation is created and the link stays usable

#### Scenario: Expired link
- **WHEN** a registrant opens the link after 48 hours
- **THEN** the page says that the link has expired and offers to register again, and the business code is free again

### Requirement: Admin PIN chosen by the registrant
When confirming, the registrant SHALL set the PIN of the first admin, with 6 to 8 digits, entered twice. The PIN SHALL be stored only as a hash, SHALL NOT appear in any e-mail or log, and the hash SHALL be removed from the registration data once the installation is ready.

#### Scenario: Login with the chosen PIN
- **WHEN** a registrant sets the PIN "482913" and the installation is ready
- **THEN** logging in as `admin` with "482913" works, and no e-mail contains the PIN

#### Scenario: PINs differ
- **WHEN** the two PIN entries differ
- **THEN** the page reports it and the registration is not confirmed

### Requirement: Automatic provisioning
After confirmation the system SHALL create the installation as a trial without any action by the operator, one installation at a time. The confirmation page SHALL show the progress. When the installation is reachable, the registrant SHALL get an e-mail with web address, business code, username, trial end date, and how to connect the app.

#### Scenario: Installation ready
- **WHEN** a registrant confirms a registration for `baeren` and the limits are not reached
- **THEN** `https://baeren.<domain>/` becomes reachable without operator action, the page shows that it is ready, and the access e-mail is sent

#### Scenario: Two confirmations at the same time
- **WHEN** two registrants confirm within the same minute
- **THEN** both installations are created one after the other and both work

### Requirement: Capacity limits
The operator SHALL be able to limit the number of active hosted businesses and the number of installations created per day. A confirmed registration above a limit SHALL wait in order of confirmation and SHALL be provisioned when the limit allows it. The registrant and the operator SHALL be informed about the waiting.

#### Scenario: Server full
- **WHEN** the limit of active businesses is reached and a registrant confirms
- **THEN** no installation is created, the page says that the installation follows later, and the operator gets an e-mail

#### Scenario: Space becomes free
- **WHEN** a registration is waiting and an expired trial is suspended
- **THEN** the waiting registration is provisioned without operator action

### Requirement: Failed provisioning
If creating an installation fails, the system SHALL retry once. If it fails again, the operator SHALL get an e-mail with business code and reason, the registrant SHALL be told that the setup takes longer, and other registrations SHALL continue. The operator SHALL be able to retry with one command.

#### Scenario: Provisioning fails twice
- **WHEN** creating `baeren` fails twice
- **THEN** the operator gets an e-mail naming `baeren` and the reason, and the next registration is still provisioned

#### Scenario: Retry after repair
- **WHEN** the operator has fixed the cause and retries `baeren`
- **THEN** the installation is completed with the PIN chosen by the registrant and the access e-mail is sent

### Requirement: One trial per e-mail address
Each e-mail address SHALL get at most one trial. The form SHALL show the same page whether or not the address is known. If the address already has a business, the e-mail SHALL name that business instead of offering a confirmation link.

#### Scenario: Second registration with the same address
- **WHEN** someone registers again with an address that already has the trial `baeren`
- **THEN** the page is the same as for a new registration, the e-mail refers to `baeren`, and no second trial is created

### Requirement: Protection against automated registrations
The system SHALL accept at most 5 registrations per client address per hour and SHALL discard submissions that fill in a hidden field which people do not see. The limits SHALL also apply to requests for licence links.

#### Scenario: Too many registrations
- **WHEN** a client address submits a sixth registration within an hour
- **THEN** it is rejected with a message to try again later, and no e-mail is sent

### Requirement: Registration can be switched off
The operator SHALL be able to switch registration on and off. It SHALL be off by default, and it SHALL NOT be possible to switch it on without addresses for terms, privacy policy, operator e-mail and a mail server. While off, all existing businesses SHALL keep working.

#### Scenario: Update of an existing server
- **WHEN** an existing hosted server is updated and nothing is configured
- **THEN** the hosting domain offers no registration form and all businesses work as before

### Requirement: Retention of registration data
Unconfirmed registrations SHALL be deleted 7 days after they were submitted. Confirmed registrations SHALL be kept with the time and version of the accepted terms as long as the business exists.

#### Scenario: Never confirmed
- **WHEN** a registration has not been confirmed for 7 days
- **THEN** its name, e-mail address and phone number are no longer stored
