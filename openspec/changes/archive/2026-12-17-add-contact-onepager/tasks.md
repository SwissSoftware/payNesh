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

## 5. French, Italian and Spanish

- [x] 5.1 Extend `website/check.sh` to the pages `fr/`, `it/` and `es/` (design D5); verify that it fails for a missing `fr` page, a wrong `lang` on the `it` page and different sections on the `es` page, and passes for the five pages
- [x] 5.2 Create `website/public/fr/index.html`, `it/index.html` and `es/index.html` with the same sections, and add the switch "DE | EN | FR | IT | ES" and `hreflang` links for all five languages to every page (design D2); verify with `website/check.sh` and in a browser at 360 and 1280 pixels width (no horizontal scrolling, all language links visible, switching between every pair works)
- [x] 5.3 Update `docs/website.md` (layout, upload of the folders `fr`, `it`, `es`, changing texts in all languages) and the `website/` row in `README.md`; verify that file names and folders match `website/public/`
- [ ] 5.4 With the operator: upload the new folders and the changed `index.html` and `en/index.html`, and verify `/fr/`, `/it/` and `/es/` on the real site with the language switch in both directions

## Workflow follow-up

- Archive the change after the page is live and reviewed.
