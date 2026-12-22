# Spec Delta

## ADDED Requirements

### Requirement: Self-ordering document marks
Tickets of guest orders SHALL use these words per language (en / de / fr / it / es): paid self-order mark "SELFORDER PAID" / "SELFORDER BEZAHLT" / "SELFORDER PAYÉ" / "SELFORDER PAGATO" / "SELFORDER PAGADO"; counter pickup mark "PICKUP AT COUNTER" / "ABHOLUNG AN DER THEKE" / "À RETIRER AU COMPTOIR" / "RITIRO AL BANCO" / "RECOGER EN EL MOSTRADOR". "SELFORDER" SHALL be the same in every language.

#### Scenario: French self-order ticket
- **WHEN** a guest order is paid on an installation with business language `fr`
- **THEN** its production tickets are marked "SELFORDER PAYÉ"

#### Scenario: SELFORDER is never translated
- **WHEN** a guest order is paid on an installation with any business language
- **THEN** the paid mark starts with "SELFORDER", and only the word for paid follows the language

### Requirement: Messages to guests in the guest's language
All texts of the guest ordering page and the confirmation page, including error messages from the server shown to the guest, SHALL be available in all supported languages and SHALL be shown in the language the guest page currently uses, not in the business language.

#### Scenario: Sold-out message in Italian
- **WHEN** a guest uses the guest page in Italian on a business with language `de`, and an item in the cart sold out
- **THEN** the message that the item is no longer available is in Italian

#### Scenario: Not-available message in German
- **WHEN** a guest uses the guest page in German and the kitchen printer is offline
- **THEN** the guest sees "Selbstbestellung ist momentan nicht verfügbar, bitte bei unserem Personal bestellen"
