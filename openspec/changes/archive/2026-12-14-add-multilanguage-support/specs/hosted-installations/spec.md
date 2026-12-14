# Spec Delta

## MODIFIED Requirements

### Requirement: Business name for the app
Each hosted installation SHALL answer an unauthenticated request for its business name, so that the app can confirm a business code before login. The answer SHALL contain only the business name and the business language, so that the app can show the login screen in that language.

#### Scenario: Business name without login
- **WHEN** a client without a session requests the business name of `baeren`
- **THEN** it receives "Restaurant Bären" and the business language `de`, and no other data
