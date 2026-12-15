# Tasks

## 1. Setting and external website

- [ ] 1.1 Add `website` to `deploy/cloud/lib.sh` (design D5) and `POS_WEBSITE` with a comment to `.env.example`; verify that it prints `local`, `https://www.paynesh.com` and `https://x.infomaniak.site/`, and nothing for an empty value, `www.paynesh.com`, `http://www.paynesh.com`, `https://<domain>/`, `https://<DOMAIN>` and an address with `{`, `"` or a space
- [ ] 1.2 Write the redirects for an external address in `generate` of `tenant.sh`, with the exceptions of design D4, and update the comment in `Caddyfile`; verify with `caddy validate` for: empty, an external address, an address on `www.<domain>`, and an existing business `www`
- [ ] 1.3 Warn in `cmd_generate` about an ignored value; verify that `tenant.sh generate` with `www.paynesh.com` names `POS_WEBSITE` and ends with exit code 0
- [ ] 1.4 Extend `deploy/cloud/selftest.sh`: redirect of `/` and `www.<domain>/any`, unchanged `/health`, `/signup-info`, `/register` and a business, ignored values, and the old answer after emptying the value; verify that the self-test passes locally or in the CI job `cloud`

## 2. Website delivered with the release

- [ ] 2.1 Create `website/` with `index.html`, `style.css` and `site.js` (design D3, D6) in English, after asking the operator for contact address, name and postal address; verify in a browser at 360 and 1280 pixels width, that nothing is loaded from other servers, and that the trial link appears only with `"enabled":true`
- [ ] 2.2 Mount `website/` in `compose.yml` and serve it for `local` in `generate`, with the redirect of `www.<domain>`; extend `selftest.sh` with: page at `/`, its style sheet, unchanged `/health` and `/signup-info` with registration on and off, switching from external to `local`, and a changed file visible without a restart; verify that the self-test passes

## 3. Documentation

- [ ] 3.1 Describe in `docs/cloud-operations.md` the three values of `POS_WEBSITE`, both domains and their DNS records, switching, the warning not to let the website builder change the records of the hosting domain, and the conditions for own hardware (public address, ports 80 and 443); add `website/` to the layout table in `README.md`; verify that commands and setting names match the scripts
