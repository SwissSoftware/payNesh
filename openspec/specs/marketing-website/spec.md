# marketing-website Specification

## Purpose
Gives prospects a public page on `paynesh.com` that explains what paynesh offers and how to contact the operator, kept in the repository and published independently of the app.

## Requirements

### Requirement: Start page in German
`https://www.paynesh.com/` SHALL show a single page in German that says what paynesh offers, that prices are available on request, and how to contact the operator.

#### Scenario: Visitor opens the website
- **WHEN** a visitor opens `https://www.paynesh.com/`
- **THEN** the German page appears with the offer, the note "Preise auf Anfrage" and the contact section, without a certificate warning

### Requirement: English version
`https://www.paynesh.com/en/` SHALL show the same content in English. Each version SHALL link to all other versions with a visible language switch.

#### Scenario: Switching to English
- **WHEN** a visitor on the German page follows the language switch "EN"
- **THEN** the English page appears with the same sections

#### Scenario: Switching back to German
- **WHEN** a visitor on the English page follows the language switch "DE"
- **THEN** the German page appears

### Requirement: French, Italian and Spanish versions
`https://www.paynesh.com/fr/`, `https://www.paynesh.com/it/` and `https://www.paynesh.com/es/` SHALL show the same content in French, Italian and Spanish, with the same language switch as the other versions.

#### Scenario: Switching to French
- **WHEN** a visitor on the German page follows the language switch "FR"
- **THEN** the French page appears with the same sections

#### Scenario: Switching between the new languages
- **WHEN** a visitor on the Italian page follows the language switch "ES"
- **THEN** the Spanish page appears with the same sections

#### Scenario: Readable on a phone with five languages
- **WHEN** a visitor opens any version on a phone 360 pixels wide
- **THEN** the logo and all five language links are visible without scrolling sideways

### Requirement: Contact by e-mail
Each version SHALL show the operator's contact e-mail address as a link that opens a new e-mail. A phone number SHALL be shown only if the operator provides one.

#### Scenario: Visitor writes an e-mail
- **WHEN** a visitor selects the e-mail address in the contact section
- **THEN** the e-mail program opens with that address as recipient

### Requirement: Legal notice and privacy statement
Each version SHALL contain a legal notice with the operator's name, postal address and e-mail address, and a privacy statement saying that the page sets no cookies, uses no tracking, and which data the web host logs.

#### Scenario: Visitor looks for the legal notice
- **WHEN** a visitor follows the link "Impressum" in the footer of the German page
- **THEN** the page scrolls to the legal notice with name, postal address and e-mail address

### Requirement: Readable on phones and desktops
The page SHALL be readable on a screen 360 pixels wide without horizontal scrolling and SHALL use the paynesh logo and brand colour.

#### Scenario: Phone
- **WHEN** a visitor opens the page on a phone 360 pixels wide
- **THEN** all texts and the contact link are readable and reachable without scrolling sideways

#### Scenario: Desktop
- **WHEN** a visitor opens the page in a window 1280 pixels wide
- **THEN** the text stays in a readable column and the paynesh logo is shown at the top

### Requirement: No third parties and no cookies
The page SHALL NOT load any resource from another server, SHALL NOT run scripts and SHALL NOT set cookies.

#### Scenario: Network requests
- **WHEN** a visitor opens the page with the browser's developer tools open
- **THEN** every request goes to `www.paynesh.com` and no cookie is stored

### Requirement: One canonical address
`http://` addresses and the domain without `www` SHALL redirect permanently to the same path on `https://www.paynesh.com`.

#### Scenario: Domain without www
- **WHEN** a visitor opens `http://paynesh.com/en/`
- **THEN** the browser ends on `https://www.paynesh.com/en/`

### Requirement: Publishing from the repository
The operator SHALL be able to publish the files of the repository to the website with one command that needs no passwords in the repository. Files that are not part of the site SHALL NOT be published.

#### Scenario: Changed text
- **WHEN** the operator changes a text in the repository and runs the publish command
- **THEN** visitors see the new text after loading the page again

#### Scenario: Scripts stay private
- **WHEN** the operator has published the website
- **THEN** `https://www.paynesh.com/publish.sh` and `https://www.paynesh.com/check.sh` answer with "not found"
