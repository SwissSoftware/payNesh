# Proposal

## Why

Today a business can only use paynesh after the operator has created its installation by hand with `tenant.sh create`
and passed on the one-time PIN. Interested businesses should be able to register themselves, try the product for a
limited time without the operator doing anything, and then request a licence.

## What Changes

- **Registration form**: a public web page on the hosting domain (`https://<domain>/register`) in the five supported
  languages. It asks for business name, desired business code, contact name, e-mail, optional phone, language, and
  acceptance of terms and privacy policy. The store app links to it from the business-code screen.
- **E-mail confirmation**: the registrant opens the link in the e-mail and sets the admin PIN there. Nothing is created
  before that. The PIN is never sent by e-mail.
- **Automatic provisioning**: after confirmation the installation is created without the operator, and the registrant
  gets an e-mail with web address, business code and username. Configurable limits protect the server; registrations
  above a limit wait, and the operator is told.
- **Trial**: the installation runs as a full-featured trial, 30 days by default. Admins see the remaining days in the
  app. Reminder e-mails go out 7 days and 1 day before the end.
- **End of trial**: without a licence the installation is suspended right after the last trial day, before opening
  hours. The data is kept.
- **Licence**: the admin requests a licence from the app or from a link in the e-mails, also after suspension. The
  operator sends the invoice and activates the licence with one command, which also ends a suspension.
- **Operator commands**: activate or extend a licence, extend a trial, list plan and end date, list registrations, and
  retry a failed provisioning.
- Existing hosted businesses count as licensed without an end date. On-site installations are not affected.

**Out of scope:** online payment, automatic invoicing, prices in the app, automatic suspension of paying customers when
a licence ends, automatic deletion of expired trial data, and a web interface for the operator.

## Capabilities

### New Capabilities

- `self-registration`: public registration form, e-mail confirmation with choice of the admin PIN, automatic
  provisioning with capacity limits, abuse protection, operator notifications, and retention of registration data.
- `trial-licensing`: plan and end date of a hosted business, trial duration, hints and reminders, suspension at the end
  of the trial, licence request, and licence activation by the operator.

### Modified Capabilities

- `hosted-installations`: the page of a suspended business names an ended trial; a business with an ended trial cannot
  simply be resumed; registration data is part of the daily backup.
- `app-business-connection`: the business-code screen offers registration; an ended trial is reported with its own
  message.

## Impact

- **New service** `portal/` (Spring Boot, own database) on the bare hosting domain: forms, e-mails, registration data.
  It has no access to Docker.
- **Hosting scripts** (`deploy/cloud`): new host-side worker that runs `tenant.sh`; `tenant.sh` gets plan and end date,
  a lock, resumable creation and new commands; Caddy, Compose, backup and self-test are extended.
- **Backend**: migration for the licence row, an admin endpoint for the licence status, initial language at creation.
- **App**: registration link, trial banner for admins, message for an ended trial, texts in five languages.
- **External**: an SMTP account for the hosting domain (with SPF and DKIM), and published terms and privacy policy.
- **Server capacity**: every trial uses a full backend (512 MB by default), so trials count against the about 20
  businesses per 16 GB server.
