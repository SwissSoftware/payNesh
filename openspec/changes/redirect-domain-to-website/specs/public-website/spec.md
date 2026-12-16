# Spec Delta

## Purpose

Leads visitors of the hosting domain to the public website of paynesh, which is either hosted elsewhere or delivered with the release, without affecting businesses, registration or the app.

## ADDED Requirements

### Requirement: Choice of the website
The operator SHALL be able to choose between no website, an external website and the website delivered with the release by one setting. The default SHALL be no website. The choice SHALL be changeable at any time without affecting the data or the availability of the businesses.

#### Scenario: No website
- **WHEN** no website is set
- **THEN** `https://<domain>/` answers with the text "paynesh" and `www.<domain>` does not answer

#### Scenario: Change from external to delivered website
- **WHEN** the operator changes the setting from an external address to the delivered website and applies the settings
- **THEN** `https://<domain>/` shows the delivered website without a redirect, also to visitors who were redirected before

### Requirement: External website
While an external address is set, the start page of the hosting domain and every address under `www.<domain>` SHALL redirect temporarily to exactly that address.

#### Scenario: Start page of the hosting domain
- **WHEN** the external address is `https://www.paynesh.com` and a visitor opens `https://<domain>/`
- **THEN** the browser is redirected to `https://www.paynesh.com`

#### Scenario: Address with www
- **WHEN** an external address is set and a visitor opens `https://www.<domain>/` or any page below it
- **THEN** the browser is redirected to the external website without a certificate warning

#### Scenario: External website under www of the hosting domain
- **WHEN** the external address is `https://www.<domain>`
- **THEN** `https://<domain>/` redirects there and the server does not answer for `www.<domain>` itself

### Requirement: Website delivered with the release
While the delivered website is chosen, the start page of the hosting domain SHALL show it, and every address under `www.<domain>` SHALL redirect to `https://<domain>/`. Updating all businesses to a new version SHALL also publish the website of that version.

#### Scenario: Visitor opens the website
- **WHEN** the delivered website is chosen and a visitor opens `https://<domain>/`
- **THEN** the English website appears, also while registration is off

#### Scenario: New text with a release
- **WHEN** a release changes a text of the website and the operator updates all businesses
- **THEN** visitors see the new text after loading the page again

### Requirement: Content of the delivered website
The delivered website SHALL be one page in English that works on phones and desktops. It SHALL say what paynesh offers and that prices are available on request, SHALL show an e-mail address for contact, and SHALL link to the registration form in English. It SHALL NOT load anything from other servers and SHALL NOT set cookies.

#### Scenario: Phone
- **WHEN** a visitor opens the website on a phone 360 pixels wide
- **THEN** all texts are readable without scrolling sideways

#### Scenario: Link to the trial
- **WHEN** registration is on and the visitor follows the link to the trial
- **THEN** the registration form appears in English

#### Scenario: Registration is off
- **WHEN** registration is off and the visitor opens the website
- **THEN** the page offers contact by e-mail and shows no link to the trial

### Requirement: Other addresses stay unchanged
With every choice of the website, the addresses used by the app, the registration and licence pages, and the subdomains of the businesses SHALL answer as without a website.

#### Scenario: App finds the server
- **WHEN** a website is set and the app requests `https://<domain>/health`
- **THEN** it receives `{"status":"UP"}` and no redirect

#### Scenario: Registration stays reachable
- **WHEN** a website is set, registration is on and a visitor opens `https://<domain>/register`
- **THEN** the registration form appears

### Requirement: Unusable setting is ignored
A value that is neither the choice of the delivered website nor a plain address starting with `https://`, or an address on the hosting domain itself, SHALL be treated as no website. Applying the settings SHALL then show a warning that names the setting, and all businesses SHALL stay reachable.

#### Scenario: Address without https
- **WHEN** the operator sets `www.paynesh.com` and applies the settings
- **THEN** a warning names the setting, `https://<domain>/` does not redirect, and all businesses stay reachable

#### Scenario: Address that would redirect to itself
- **WHEN** the operator sets `https://<domain>/` and applies the settings
- **THEN** a warning names the setting and `https://<domain>/` does not redirect
