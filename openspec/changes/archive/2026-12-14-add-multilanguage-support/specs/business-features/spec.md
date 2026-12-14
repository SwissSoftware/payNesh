# Spec Delta

## MODIFIED Requirements

### Requirement: Configurable terms
Admins SHALL be able to name three terms: the `waiter` role (e.g. "Waiter", "Staff"), menu items (e.g. "Items", "Services"), and sending an order (e.g. "Send", "Confirm"), each 1 to 30 characters. Templates SHALL set default terms in the business language; on a language change, terms still equal to the old defaults SHALL get the new defaults. The apps SHALL use the terms, while stored roles and states stay the same.

#### Scenario: Salon terms
- **WHEN** the terms are "Staff", "Services", and "Confirm"
- **THEN** the staff administration shows accounts with the role `waiter` as "Staff", and the order screen's button reads "Confirm"

#### Scenario: Empty term rejected
- **WHEN** an admin saves an empty name for menu items
- **THEN** the system rejects it with a validation error

#### Scenario: Template applied in German
- **WHEN** an admin of an installation with business language `de` applies the template Salon
- **THEN** the terms are "Mitarbeiter", "Leistungen", and "Bestätigen"

#### Scenario: Default terms follow a language change
- **WHEN** a restaurant with the German default terms changes the business language to French
- **THEN** the terms become "Serveur", "Menu", and "Envoyer"

#### Scenario: Renamed term kept on a language change
- **WHEN** a salon renamed its menu items to "Behandlungen", keeps the other German defaults, and changes the business language to Italian
- **THEN** the menu items stay "Behandlungen", and the other two terms become "Collaboratore" and "Conferma"
