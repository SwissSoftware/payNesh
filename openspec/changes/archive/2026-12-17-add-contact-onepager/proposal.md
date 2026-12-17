# Proposal

## Why

The app runs on `paynesh.ch`, but there is no public page where prospects can see what paynesh is and get in touch.
Before a full website exists, `paynesh.com` should show one page for customer contact, in German, English, French, Italian and Spanish, that the
operator keeps in this repository and publishes to Infomaniak web hosting independently of the app server.

The request named "paymash.com"; the operator confirmed that `paynesh.com` is meant (Paymash is a competitor).

## What Changes

- New folder `website/` with a static one-page site in five languages: German at `https://www.paynesh.com/`, English
  at `/en/`, French at `/fr/`, Italian at `/it/` and Spanish at `/es/`, each linking to all others. French, Italian
  and Spanish were added at the operator's request on 2026-12-17, after German and English were live.
- Content: what paynesh offers (POS for restaurants, events, salons and counter sales; app on phones, ticket printing,
  invoicing), prices on request, contact by e-mail (and phone if the operator wants one), legal notice and a short
  privacy statement.
- No contact form, no JavaScript, no cookies, no tracking, nothing loaded from other servers.
- A publish script that copies `website/` to the Infomaniak web hosting of `paynesh.com`, plus a check script that CI
  runs against the files.
- A short guide for publishing, HTTPS, and the `paynesh.com` to `www.paynesh.com` redirect at Infomaniak.

Out of scope: a full website with several pages, a contact form, a link to the trial registration, languages beyond these five, and
any change to `app/`, `backend/`, `portal/` or the hosted server.

## Capabilities

### New Capabilities

- `marketing-website`: the public company website on `paynesh.com`: its content, languages, contact options, privacy
  properties and how it is published.

### Modified Capabilities

None.

## Impact

- **New**: `website/public/` (HTML, CSS, logo, `.htaccess`), `website/publish.sh`, `website/check.sh`,
  `docs/website.md`.
- **CI**: one step in `.github/workflows/ci.yml` that runs `website/check.sh`.
- **Docs**: layout table in `README.md`.
- **External**: Infomaniak web hosting, certificate and DNS for `paynesh.com` and `www.paynesh.com`.
- **Related change**: `redirect-domain-to-website` also plans a `website/` folder (English only, served by the hosted
  server with `POS_WEBSITE=local`). With this change, the external value `POS_WEBSITE=https://www.paynesh.com` of that
  change points to this page. Its task 2.1 should be updated to reuse these files instead of creating its own.
