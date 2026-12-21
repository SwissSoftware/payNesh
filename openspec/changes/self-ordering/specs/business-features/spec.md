# Spec Delta

## MODIFIED Requirements

### Requirement: Feature set
Each installation SHALL have a set of features that are each switched on or off: `tables` (tables and table administration), `stations` (station accounts and the station view), `customers` (customer management), `invoices` (invoices, receipts, and invoice PDFs), `sales-report` (sales report and Excel export), `inventory` (stock per item, stock checks when ordering, and the inventory screen), and `self-ordering` (guests order and pay on their own). Only admins SHALL change the features. All logged-in users SHALL see which features are on.

#### Scenario: Admin switches on invoices
- **WHEN** an admin of a restaurant with `tables` and `customers` on switches on `invoices`
- **THEN** the feature is stored, and every app shows the invoice functions after its next refresh

#### Scenario: Waiter cannot change features
- **WHEN** a waiter tries to switch a feature on or off
- **THEN** the system rejects the request as forbidden

#### Scenario: Admin switches on inventory
- **WHEN** an admin of a café switches on `inventory`
- **THEN** the feature is stored, and the admin app shows the inventory screen after its next refresh

#### Scenario: Inventory off after the update
- **WHEN** an installation is updated to the version with `inventory`
- **THEN** `inventory` is off, and ordering works as before

#### Scenario: Self-ordering off after the update
- **WHEN** an installation is updated to the version with `self-ordering`
- **THEN** `self-ordering` is off, and no guest can order

### Requirement: Business templates
Admins SHALL be able to apply a business template, which sets the features and the terms in one step: Event (`tables`, `stations`), Restaurant (`tables`, `stations`, `customers`, `invoices`, `sales-report`), Salon (`customers`, `invoices`, `sales-report`, salon terms), and Counter sales (no features). Applying a template SHALL NOT change `inventory`, `self-ordering`, or any other data. Changing features or terms afterwards SHALL keep the applied template. Custom SHALL mean that no template has been applied.

#### Scenario: Set up a café
- **WHEN** an admin applies the template Counter sales
- **THEN** all features except `inventory` and `self-ordering` are off, both keep their state, and staff sell items without picking a table or customer

#### Scenario: Adjust a template
- **WHEN** an admin applies Salon and then switches on `tables`
- **THEN** both changes are kept, and the installation still shows the template as Salon

#### Scenario: Rename a term after applying a template
- **WHEN** an admin applies Salon and then renames the menu items to "Leistungen"
- **THEN** the new term is kept, and the installation still shows the template as Salon

#### Scenario: Apply the active template again
- **WHEN** an admin of a salon that has switched on `tables` applies Salon again and confirms
- **THEN** the features and terms of Salon are set again, so `tables` is off, and no other data changes

#### Scenario: Custom cannot be applied
- **WHEN** an admin tries to apply the template Custom
- **THEN** the system rejects the request with a validation error

#### Scenario: Template keeps inventory
- **WHEN** a shop with `inventory` on applies the template Restaurant
- **THEN** `inventory` stays on, and all stock values stay unchanged


#### Scenario: Template keeps self-ordering
- **WHEN** a café with `self-ordering` on applies the template Counter sales
- **THEN** `self-ordering` stays on

## ADDED Requirements

### Requirement: Self-ordering only on hosted installations
`self-ordering` SHALL be switchable on only on hosted installations, because guests and the payment provider must reach the installation from the internet. On an on-site installation, the system SHALL reject switching it on, and the admin app SHALL show it as not available. `self-ordering` SHALL NOT require `tables`.

#### Scenario: On-site installation
- **WHEN** an admin of an on-site installation tries to switch on `self-ordering`
- **THEN** the system rejects the change with a message that self-ordering is only available on hosted installations

#### Scenario: Hosted café without tables
- **WHEN** an admin of a hosted installation with `tables` off switches on `self-ordering`
- **THEN** the feature is stored, and `tables` stays off
