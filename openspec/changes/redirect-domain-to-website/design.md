# Design

## Context

See proposal.md for the motivation. What shapes the approach:

- The bare domain is a fixed block in `deploy/cloud/Caddyfile`. It imports `caddy/*.portal`, answers `/health`, and
  answers everything else with `paynesh`. `tenant.sh generate` writes the imported files.
- The app requests `https://<domain>/health` and `/signup-info` (`app/lib/auth/business.dart`).
- `*.<domain>` points to the server, but a subdomain without a site block gets no certificate. That includes `www`.
- `signup.sh` runs `tenant.sh` every minute, so a wrong setting must not stop it.
- `tenant.sh update-all` runs `git pull` in the repository on the server and then `generate`.
- The operator starts on their own hardware and moves to a cloud server with the first customers.

## Goals / Non-Goals

**Goals:**
- Switching between external and delivered website with one setting, in both directions.
- The website needs no build tool and no running portal.

**Non-Goals:**
- Serving a website from the on-site setup (`deploy/docker-compose.yml`), which is not public.
- Redirecting `paynesh.com`; its DNS and redirects are managed at Infomaniak.

## Decisions

### D1: Domains

| Name | External website | Delivered website |
|---|---|---|
| `paynesh.ch`, `*.paynesh.ch` | hosted server | hosted server |
| `paynesh.com`, `www.paynesh.com` | website at Infomaniak | forwarded to `https://paynesh.ch` at Infomaniak |

The website builder may manage all DNS records of `paynesh.com` without touching the server. Moving to a cloud server
changes only the records of `paynesh.ch`; the app keeps working because the name stays the same.

- *Alternative:* external website on `www.paynesh.ch`. It works (D4), but a wrong click in the website builder could
  redirect `paynesh.ch` and cut off the app and registration.

### D2: One setting with three values

`POS_WEBSITE` is empty, `local` or an address. One setting cannot contradict itself, unlike a switch plus an address.

### D3: Static files, mounted into Caddy

`website/` holds `index.html` and `style.css`. The service `web` mounts it read-only at `/website`. `update-all` already
pulls the repository, so a release brings the new page without further steps. `generate` writes `caddy/website.portal`:

- It serves only files that exist in the folder, plus the start page. Everything else falls through to the answers of
  today, so `/signup-info` and unknown addresses do not change. `signup.portal` is imported first and keeps precedence.
- Files are sent with `Cache-Control: no-cache`, so a new text appears at the next load, and with a
  Content-Security-Policy that allows only the site's own files.

Alternatives:

- *Page in the portal:* it runs only while registration is on, blocks images and search engines on purpose, and would
  need a build for each text.
- *Copy into the image of the web app:* its build context is `app/`, and a new text would rebuild the Flutter app.

### D4: Redirects

- External: `redir / <address> 302` in `website.portal`. In Caddy the matcher `/` matches only the start page. Redirecting
  everything unknown would send the app to the website for `/signup-info` while registration is off.
- `www.<domain>`: own block in `caddy/_website.caddy`, which redirects to the external address or to `https://<domain>/`.
  Business codes start with a letter, so the file name cannot collide. The block is left out when the external website is
  itself on `www.<domain>`, and when a business with the code `www` exists, because two blocks for one name would make
  Caddy reject the whole configuration.
- 302 instead of 301: browsers keep a 301 for a long time, which would hinder switching.

### D5: Validation with a warning instead of an abort

A function `website` in `lib.sh` prints `local`, or the address if it matches
`^https://[A-Za-z0-9.-]+(/[A-Za-z0-9._~/-]*)?$` and its host, in lower case, is not `<domain>`; otherwise nothing. The
pattern also keeps braces, spaces and quotes out of the Caddy file. `cmd_generate` warns when the setting has a value but
the function prints nothing. Aborting would let a typing error stop automatic provisioning and the end of trials.

### D6: Link to the trial only while registration is on

The link is hidden in the HTML. A small script `site.js` requests `/signup-info`, as the app does, and shows the link if
the answer is JSON with `"enabled":true`. Without JavaScript, the e-mail contact remains.

- *Alternative:* `generate` writes the page. Then the served page would differ from the one in the repository.

## Risks / Trade-offs

- [With `local`, the website is down when the server is, which is more likely on own hardware at home] → Start with the
  external page and switch to `local` later; both ways stay available.
- [Own hardware may not be reachable from the internet: no public IPv4, changing address, closed ports 80 and 443] → The
  guide lists this as a condition for the hosted setup. Without it, only the external website is possible.
- [The free page at Infomaniak may not allow an own domain; its documentation is contradictory] → The setting accepts any
  https address, also `https://<name>.infomaniak.site`.
- [The e-mail address attracts spam] → Accepted for the start; a contact form can follow as its own change.

## Migration Plan

1. Update the server; without `POS_WEBSITE` nothing changes.
2. External start: publish the page, set `POS_WEBSITE=https://www.paynesh.com`, run `sudo ./tenant.sh generate`.
3. Later, if wanted: set `POS_WEBSITE=local`, run `generate`, then forward `paynesh.com` to `https://paynesh.ch`.
4. Rollback: set the previous value and run `generate` again.

## Open Questions

- Contact address, name and postal address shown on the delivered page. The operator provides them in task 2.1; they do
  not change the structure.
