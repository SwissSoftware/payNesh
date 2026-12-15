# Proposal

## Why

Anyone who types the hosting domain without a business code currently sees only the word "paynesh", and
`www.<domain>` does not answer at all. Both should lead to the public website. The website may start as a page at
Infomaniak, but the operator wants to be able to keep it in this repository and deploy it with each release instead.

## What Changes

- New optional setting `POS_WEBSITE` in `deploy/cloud/.env` with three possibilities:
  - empty (default): nothing changes;
  - an `https://` address: `https://<domain>/` and `www.<domain>` redirect to that external website;
  - `local`: the hosted server itself shows the website from the new folder `website/` at `https://<domain>/`, and
    `www.<domain>` redirects there.
- New folder `website/` with a simple one-page site in English: what paynesh does, price on request, contact by e-mail,
  and a link to the trial. `tenant.sh update-all` brings changes to it onto the server together with the release.
- The registration and licence pages, the addresses the app asks, and the subdomains of the businesses stay as they are.
- An unusable value is ignored with a warning.
- The operations guide describes both ways, the two domains, and switching between them.

Out of scope: other languages of the website, a contact form, the texts of terms and privacy policy, a CMS, and changes
to the portal or its languages.

## Capabilities

### New Capabilities

- `public-website`: which website visitors of the hosting domain get: none, an external one, or the one delivered with
  the release.

### Modified Capabilities

None. The requirements of `hosted-installations` stay unchanged.

## Impact

- **New**: `website/` (static HTML and CSS, no build step).
- **Deployment**: `deploy/cloud/tenant.sh` (generated Caddy files), `lib.sh`, `compose.yml` (read-only mount),
  `.env.example`, comment in `Caddyfile`.
- **Tests**: `deploy/cloud/selftest.sh`, which runs in the CI job `cloud`.
- **Docs**: `docs/cloud-operations.md`, layout table in `README.md`.
- **External**: DNS of `paynesh.ch` and `paynesh.com` at Infomaniak.
- No change to `app/`, `backend/`, `portal/` or any database.
