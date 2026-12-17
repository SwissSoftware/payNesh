# Design

## Context

See proposal.md for the motivation. What shapes the approach:

- `paynesh.ch` belongs to the app and the hosted server; `paynesh.com` is managed at Infomaniak
  (`redirect-domain-to-website`, design D1). This change puts the page on Infomaniak web hosting, so it stays up when
  the operator's own server is down or moves.
- Infomaniak web hosting runs Apache, reads `.htaccess`, offers free Let's Encrypt certificates, and gives SFTP and SSH
  access with keys.
- The brand assets exist: `app/assets/branding/paynesh_mark.svg` and the brand colour `#1C6585`
  (`app/web/manifest.json`).
- The repository has no web build tooling outside Flutter, and the page needs none.

## Goals / Non-Goals

**Goals:**
- Plain HTML and CSS that anyone can edit without tools; the future full website can replace the folder.
- Publishing and rollback from the repository with one command.

**Non-Goals:**
- Automatic deployment from CI: it would need hosting credentials in GitHub, which is not worth it for a page that
  rarely changes.
- Choosing the language from the browser setting.

## Decisions

### D1: Layout

```
website/
  public/              ← exactly what is published
    index.html         German
    en/index.html      English
    fr/index.html      French
    it/index.html      Italian
    es/index.html      Spanish
    style.css
    paynesh-mark.svg   copy of app/assets/branding/paynesh_mark.svg
    favicon.png        copy of app/web/favicon.png
    .htaccess
  publish.sh
  check.sh
```

Only `public/` is uploaded, so the scripts can never be reached on the website (spec: scripts stay private).

- *Alternative:* one `index.html` with all languages and a switch by script. Rejected: needs JavaScript, and search
  engines index one language badly.
- *Alternative:* a generator (one template, two languages). Rejected for five short pages; it adds a build step.
  `check.sh` keeps the pages in step instead (D5). Reconsider a generator if more languages or pages follow.

### D2: One page per language, German first

German at `/` (Swiss market), English at `/en/`, French at `/fr/`, Italian at `/it/`, Spanish at `/es/`. Each page
carries `<html lang>`, `<link rel="alternate" hreflang>` for all five and `x-default` pointing to German, and a visible
switch "DE | EN | FR | IT | ES" at the top that wraps below the logo on narrow screens. Sections, in this order: header with logo and switch; what paynesh is;
features (phones and tablets, kitchen and bar tickets, tables, invoices, reports, setups for restaurant, event, salon,
counter); "Preise auf Anfrage"; contact; footer with legal notice and privacy statement. Fonts are the system font
stack; nothing is loaded from elsewhere.

### D3: Contact by `mailto:` only

A form needs a server-side script, spam protection and data processing on the hosting. A `mailto:` link needs none of
this. The address is shown in plain text, so it can also be copied.

- *Alternative:* contact form with PHP at Infomaniak. Deferred to the full website.

### D4: Redirects and headers in `.htaccess`

- `mod_rewrite`: `http://` and `paynesh.com` go with 301 to `https://www.paynesh.com` with the same path. The
  canonical host is `www.paynesh.com`, matching `POS_WEBSITE=https://www.paynesh.com` in `redirect-domain-to-website`.
- Headers: `Content-Security-Policy: default-src 'self'; script-src 'none'; object-src 'none'; base-uri 'none';
  frame-ancestors 'none'`, `X-Content-Type-Options: nosniff`, `Referrer-Policy: no-referrer`, and
  `Cache-Control: no-cache` for HTML, so a new text appears on the next load.
- No HSTS yet: it would be hard to undo while the hosting is still being set up.

Keeping this in the repository documents it and survives a move to another Apache host. The Infomaniak option "force
HTTPS" does the same for `http://` and may be turned on in addition.

### D5: `check.sh`, run in CI

A POSIX shell script, no dependencies, that fails when:

- one of `public/index.html`, `public/en/`, `public/fr/`, `public/it/` or `public/es/index.html` is missing, or its
  `lang` is not `de`, `en`, `fr`, `it` or `es` respectively;
- a page contains `<script`, `<iframe`, or a `src=`, `href=` or `url(` pointing to `http://` or `https://`, except
  `href` links to `paynesh.com`, `www.paynesh.com` and `paynesh.ch`;
- a page does not have the same section `id`s in the same order as the German page;
- a page still contains `TODO` or a placeholder in the form `{{…}}`.

CI runs it as a step in `.github/workflows/ci.yml`. Checking with a browser stays a manual task.

### D6: `publish.sh` with rsync over SSH

```
WEBSITE_TARGET=user@host:path/to/paynesh.com ./website/publish.sh [--dry-run]
```

It runs `check.sh`, then `rsync -rlvz --delete --exclude .well-known website/public/ "$WEBSITE_TARGET/"`. It stops if
`WEBSITE_TARGET` is unset or if the target does not end with the site's folder name `paynesh.com`, so a typo cannot
empty another site. Credentials stay in the operator's SSH key and `~/.ssh/config`, not in the repository. Rollback:
check out the previous commit and publish again.

- *Alternative:* upload by hand in the Infomaniak file manager. Documented as a fallback when SSH is not available.

## Risks / Trade-offs

- [`--delete` removes files in the target folder that are not in the repository] → Dedicated folder for `paynesh.com`,
  name check in the script, `--dry-run` documented as the first step, `.well-known` excluded for certificate checks.
- [The e-mail address attracts spam] → Accepted; an address only for the website can be filtered or replaced.
- [The legal notice and privacy statement are written without a lawyer] → The text stays short and states only facts
  (operator, no cookies, logs of the host); the operator reviews it before publishing.
- [The languages drift apart] → `check.sh` compares the sections; texts are changed in all languages in the same pull
  request.
- [French, Italian and Spanish texts, including the legal notice and privacy statement, are not written by a native
  speaker] → Short, factual texts; the operator has them read by a native speaker before or soon after publishing.
- [SSH may not be included in the chosen Infomaniak hosting offer] → Fallback by file manager or SFTP in the guide.

## Migration Plan

1. Order or choose the web hosting for `paynesh.com` at Infomaniak, link `paynesh.com` and `www.paynesh.com`, turn on
   the Let's Encrypt certificate for both.
2. Add the SSH key, then `./website/publish.sh --dry-run`, then `./website/publish.sh`.
3. Check the page and the redirects (spec scenarios).
4. Optional, in `redirect-domain-to-website`: set `POS_WEBSITE=https://www.paynesh.com`.
5. Rollback: publish an earlier commit, or turn off the site in the Infomaniak Manager.

## Open Questions

Resolved by the operator on 2026-12-17 (task 2.1):

- Operator: Nenad Jevdjenic (private person, no company), Bucheggweg 10, 4500 Solothurn, Switzerland.
- Phone: +41 79 909 72 72, shown in the contact section and the legal notice.
- E-mail: `info@paynesh.com`.
