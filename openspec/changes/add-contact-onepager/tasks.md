# Tasks

## 1. Check script and CI

- [x] 1.1 Write `website/check.sh` (design D5) and verify with temporary test files that it fails for: a missing page, wrong `lang`, a `<script>`, an external `src`/`url(`, an external `href` other than `paynesh.com`/`www.paynesh.com`/`paynesh.ch`, different section ids, and a left `TODO` or `{{…}}`; and that it passes for two matching pages
- [x] 1.2 Add a job or step `website` to `.github/workflows/ci.yml` that runs `website/check.sh`; verify by running the same command locally and checking the YAML with `actionlint` or a push to a branch

## 2. Pages

- [x] 2.1 Ask the operator for the contact e-mail address, name or company, postal address and an optional phone number (design, Open Questions); record the answers in the change before writing texts
- [x] 2.2 Create `website/public/index.html` (German), `style.css`, `paynesh-mark.svg` and `favicon.png` (copies from `app/assets/branding/` and `app/web/`) with the sections of design D2, `mailto:` contact (D3), "Preise auf Anfrage", legal notice and privacy statement; verify with `website/check.sh` and in a browser at 360 and 1280 pixels width (no horizontal scrolling, logo at the top, footer link "Impressum" jumps to the legal notice, mail link opens the e-mail program)
- [x] 2.3 Create `website/public/en/index.html` with the same sections in English, the `hreflang` links and the switch "DE | EN" on both pages; verify with `website/check.sh` and by switching languages in both directions in a browser
- [x] 2.4 Write `website/public/.htaccess` with the redirects and headers of design D4; verify locally with `docker run --rm -p 8080:80 -v "$PWD/website/public:/usr/local/apache2/htdocs" httpd` (with `mod_rewrite`, `mod_headers` and `AllowOverride All` turned on) that the pages load, the CSP header is present, the browser console shows no CSP violation, and no cookie is set

## 3. Publishing and documentation

- [x] 3.1 Write `website/publish.sh` (design D6); verify that it stops without `WEBSITE_TARGET`, stops for a target not ending in `paynesh.com`, stops when `check.sh` fails, and with `--dry-run` against a local folder (`WEBSITE_TARGET=/tmp/x/paynesh.com`) lists only files from `website/public/` and keeps `.well-known`
- [x] 3.2 Write `docs/website.md` in German: hosting and certificate at Infomaniak for `paynesh.com` and `www.paynesh.com`, SSH key, `publish.sh --dry-run` and `publish.sh`, fallback upload by file manager, rollback, how to change texts in both languages, and the link to `POS_WEBSITE` in `docs/cloud-operations.md`; add `website/` to the layout table in `README.md`; verify that the commands and file names in the guide match the scripts

## 4. Going live

- [ ] 4.1 With the operator: set up the hosting and certificate, publish, and verify the spec scenarios on the real site: `https://www.paynesh.com/` and `/en/` without certificate warning, `http://paynesh.com/en/` ends on `https://www.paynesh.com/en/`, `/publish.sh` and `/check.sh` answer 404, and in the developer tools all requests go to `www.paynesh.com` and no cookie is stored
- [x] 4.2 Update task 2.1 of the change `redirect-domain-to-website` so that it reuses `website/public/` instead of creating its own English page; verify with `openspec validate redirect-domain-to-website`

## Workflow follow-up

- Archive the change after the page is live and reviewed.
