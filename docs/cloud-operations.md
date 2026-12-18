# Cloud operations

How to run the installations of many businesses on one hosted server (change `cloud-hosting`). Each business gets
its own subdomain and its own database. Its backend is either the **shared backend**, one container that serves many
businesses, or a **dedicated** backend container of its own (change `shared-backend-for-hosted-businesses`). New
businesses go to the shared backend unless you choose otherwise. For a server inside one restaurant, see
[operations.md](operations.md) instead.

> **Printing:** a hosted installation does not reach network printers in the restaurant; their tickets stay queued.
> **USB printers** print: they are plugged into a PC, Mac, or Android tablet in the restaurant whose **Print bridge**
> screen fetches the tickets from the server over HTTPS (change `add-escpos-printers`; see "USB printers and the print
> bridge" in [printing.md](printing.md)). Nothing needs to be opened in the restaurant's network. Network printers on
> hosted installations wait for a later change.

```
  Server (Docker)
  +----------------------------------------------------------------------------------+
  |  web (Caddy, ports 80/443, Let's Encrypt per subdomain)                          |
  |    baeren.<domain>  /api/* -> backend-shared  (X-Paynesh-Business: baeren)       |
  |    sonne.<domain>   /api/* -> backend-shared  (X-Paynesh-Business: sonne)        |
  |    linde.<domain>   /api/* -> backend-linde   (dedicated)                        |
  |                     /*     -> web app                                            |
  |  backend-shared: one JVM, one connection pool per business, tenants/shared.json  |
  |  postgres: database + role pos_baeren, pos_sonne, pos_linde, ...                 |
  |  backup:   daily, per business, copied off the server                            |
  +----------------------------------------------------------------------------------+
```

Caddy tells the shared backend which business a request is for; whatever a client sends in that header is replaced.
Each business still has its own database and role, and the shared backend connects to each with that role.

Everything lives in `deploy/cloud/`. `tenants/<code>.env` is the list of businesses; `tenant.sh` generates
`compose.tenants.yml`, `caddy/<code>.caddy` and `tenants/shared.json` (the businesses the shared backend serves, with
their database passwords; mode 0600) from it. Do not edit the generated files. The shared backend reads
`tenants/shared.json` every 5 seconds, so businesses come and go without restarting it.

**Shared or dedicated?** The shared backend needs a fraction of the memory (see section 1), so far more businesses fit
on a server. The price: its businesses share one process. A restart or an update interrupts all of them together, and
one business with very heavy use (large reports, many PDFs at once) slows the others down. A failing database
migration, on the other hand, only stops that business. Give a business a dedicated backend when it needs to be
isolated, e.g. a large customer or one you want to update separately. `move` changes it later (section 2).

## 1. Server

- A Linux VPS (e.g. Infomaniak) with Docker Engine and the Compose plugin, `git`, `curl`, `openssl`, `perl` and
  `flock` (the last two are part of every Debian and Ubuntu).
- Memory: about 1 GB for PostgreSQL and Caddy, plus
  - for the shared backend `POS_SHARED_BACKEND_MEMORY`: `1536m` (the default) for up to 30 businesses, `3g` for up to
    80. These are starting points from an estimate of about 250 MB plus 15–30 MB per business in use; watch
    `docker stats` and raise the value if the shared backend comes close to it;
  - for each dedicated business `POS_BACKEND_MEMORY` (default 512 MB). A dedicated backend uses about 200–260 MB of it
    in normal operation; the move to Java 25 with Compact Object Headers did not change that measurably.

  16 GB hold about 20 dedicated businesses.
- PostgreSQL connections: PostgreSQL accepts 300. A dedicated backend keeps up to 10, the shared backend up to 4 per
  business, and backup and registration about 10. Keep `10 × dedicated + 4 × shared + 10` below 300.
- Open ports 80 and 443 only.

### DNS

At the DNS provider of your domain (here `paynesh.example.ch`), point both of these to the server's public IPv4 (A)
and, if it has one, IPv6 (AAAA) address:

| Name | Type | Value |
|---|---|---|
| `paynesh.example.ch` | A / AAAA | server address |
| `*.paynesh.example.ch` | A / AAAA | server address |

Caddy then gets a certificate from Let's Encrypt for each business when the business is created. Nothing has to be
installed on phones or PCs.

### Backup storage

Create a bucket on S3-compatible storage outside the server (e.g. Infomaniak Swiss Backup or Object Storage) and an
access key for it.

### Install

```sh
git clone https://github.com/SwissSoftware/paynesh.git
cd paynesh/deploy/cloud
cp .env.example .env
```

Edit `.env`:

- `POS_CLOUD_DOMAIN`: the domain from above, e.g. `paynesh.example.ch`.
- `POS_ACME_EMAIL`: your address; Let's Encrypt writes to it before certificates expire.
- `POS_CADDY_GLOBAL`: leave empty.
- `POS_PG_ADMIN_PASSWORD`: `openssl rand -hex 24`. Keep it with your notes.
- `POS_BACKUP_REMOTE`: `backup:<bucket>/<path>`, and `POS_BACKUP_S3_*` with endpoint, region and key of the bucket.
- `POS_DEFAULT_BACKEND`: `shared` (the default) or `dedicated`, the backend of new businesses, also of registrations.
- `POS_SHARED_BACKEND_MEMORY`: see section 1.

Keep a copy of `.env` and of the `tenants/` directory outside the server: they contain the database passwords.

## 2. Businesses

### Create

```sh
./tenant.sh create baeren "Restaurant Bären"               # backend from POS_DEFAULT_BACKEND (shared)
./tenant.sh create linde "Linde" --dedicated              # a backend of its own
```

`--shared` and `--dedicated` choose the backend; without them `POS_DEFAULT_BACKEND` from `.env` applies. Creating a
shared business does not interrupt the others: the shared backend loads it while it keeps serving them.

The code (`baeren`) becomes the subdomain and is what staff type in the app. It has 3 to 30 lower-case letters,
digits or hyphens and starts with a letter. A code cannot be used twice, also not after a business was removed.

The name has at most 80 characters: letters, digits, spaces and `& ' . , - ( ) / + !`. Other characters are rejected
because the name is stored in an env file. The admin can set any name later in the app's settings.

The first run builds the images and takes several minutes. At the end the command prints:

```
Business 'baeren' (Restaurant Bären) is ready at https://baeren.paynesh.example.ch/
First admin: username admin, one-time PIN 123456 (shown only now; set a new PIN after logging in)
```

If the command stops half-way (no disk space, no DNS entry yet, server restarted), it says so and `list` shows the
business as `creating`. Fix the cause and continue; every step can be repeated:

```sh
./tenant.sh create --continue baeren
```

Give the address and the one-time PIN to the business's admin. They log in, set a new PIN under **Staff** with
**Reset PIN** for `admin`, and create their staff.

### One command at a time

All commands that change something wait for each other: a second one starts when the first has finished. After 15
minutes of waiting it fails with "another tenant.sh command is still running" and has changed nothing. `list` never
waits.

### List

```sh
./tenant.sh list
```

shows code, state (`active`, `suspended`, `trial-ended`, `creating`, or `moving`), backend (`shared` or `dedicated`),
health of the business in its backend (`healthy`, `starting`, `unhealthy`, `stopped`), plan (`trial` or `licensed`),
last day (`-` without end) and name. Businesses created before the shared backend existed are `dedicated`.

### Suspend and resume

```sh
./tenant.sh suspend baeren   # web and app show "not available"; all data is kept
./tenant.sh resume baeren
```

For a shared business these, and the trial and licence commands below, never restart the shared backend: it drops or
loads just that business.

### Move between shared and dedicated

```sh
./tenant.sh move baeren dedicated   # a backend of its own
./tenant.sh move baeren shared      # back to the shared backend
```

The business is unavailable while it moves, usually a minute or two; the others are not affected. `move` takes a backup first, stops
serving the business, copies its images, and starts it on the new backend. The database is not touched, so data,
logins, PINs, plan and paired print bridges stay as they are. If the business does not become healthy on the new
backend, `move` puts it back on the old one and says so. A move that stopped half-way leaves the business `moving`;
run the same command again.

The images on the old side stay, so a move back is quick. `move` prints the command to remove them once you no longer
need them.
### Trial and licence

A business has the plan `trial` or `licensed`. Without a plan file it is licensed without a last day; this covers every
business created before plans existed and every `create` without `--trial`. `tenants/<code>.plan` holds plan and last
day; change it only with these commands:

```sh
./tenant.sh create tanne "Café Tanne" --trial 30 --language fr   # trial, 30 days from today, business language French
./tenant.sh extend-trial tanne 2027-04-30   # new last trial day
./tenant.sh license tanne 2027-12-31        # licence until this day, inclusive
./tenant.sh license tanne unlimited         # licence without end
./tenant.sh end-trial tanne                 # suspend a trial whose last day has passed
```

- A licence for a running business does not interrupt it: staff stay logged in, and the trial hint disappears when the
  app next loads the settings.
- `license` also runs a suspended business again. `extend-trial` does so only if the trial had ended, not if you
  suspended the business yourself.
- Dates that have passed are rejected. `resume` is refused after the end of a trial; use `license` or `extend-trial`.
- After `end-trial`, the subdomain shows in the business language that the trial has ended, and all data is kept.
- When the last day of a **licence** passes, nothing is suspended. Decide yourself and use `suspend`.
- Restoring a backup does not change plan and last day.

### Delete an old trial

Ended trials are kept until you delete them. Data protection law asks you not to keep them for longer than needed, so
check `./tenant.sh list` for `trial-ended` from time to time. **This cannot be undone.** For the business `tanne`:

```sh
dc() { docker compose --env-file .env -f compose.yml -f compose.tenants.yml "$@"; }
./tenant.sh list | grep '^tanne '           # must say trial-ended, and shared or dedicated
dc exec postgres dropdb -U postgres pos_tanne   # in the database name, "-" of the code is "_"
rm tenants/tanne.env tenants/tanne.plan
./tenant.sh generate
dc up -d backup
dc exec web caddy reload --config /etc/caddy/Caddyfile --adapter caddyfile
rm -r backups/tanne
```

Then its images: for a **dedicated** business

```sh
docker volume rm paynesh-cloud_images-tanne
```

and for a **shared** one (the volume holds the images of all shared businesses; remove only its folder)

```sh
docker run --rm -v paynesh-cloud_images-shared:/images alpine rm -rf /images/tanne
```

Delete the folder `tanne/` in the backup bucket as well. The database role `pos_tanne` stays on purpose: it keeps the
code from being used by another business.

### Update all businesses

Take a backup first (`./tenant.sh backup`), then:

```sh
./tenant.sh update-all
```

It pulls the latest version and builds the images once. Then it restarts the shared backend, which migrates the
databases of its businesses one after another while it loads them, and then the dedicated backends one after another.
It lists every business that does not become healthy and then exits with an error; the others run the new version.

A shared business whose migration fails answers "not available" while the other shared businesses run. Check it with
`docker compose --env-file .env -f compose.yml -f compose.tenants.yml logs backend-shared` (each line names its
business) or `logs backend-<code>` for a dedicated one. After fixing the cause, `./tenant.sh suspend <code>` and
`./tenant.sh resume <code>` load a shared business again. Use `--no-pull` to rebuild the checked-out version.

Update outside service hours: a dedicated backend is unavailable for about half a minute, the shared businesses
together until the shared backend has loaded them all.

## 3. Registration

Businesses can register themselves at `https://<domain>/register`: they fill in the form, confirm their e-mail address,
choose the admin PIN, and get a trial installation a few minutes later. It is off until you set it up, and everything
in section 2 keeps working by hand. Two parts do the work:

- the registration service (container `portal`) shows the pages and sends the e-mails; it cannot touch the server;
- `signup.sh run`, started every minute by a systemd timer, creates confirmed registrations with `tenant.sh` and ends
  trials. It creates one business at a time.

### Prepare the mail domain

The e-mails contain links that people must trust, so they must not end up as spam. For the domain of `POS_SMTP_FROM`
set these DNS records; your mail provider shows the exact values:

| Record | Purpose | Example |
|---|---|---|
| SPF (`TXT` on the domain) | which servers may send for the domain | `v=spf1 include:<your provider> -all` |
| DKIM (`TXT` on `<selector>._domainkey`) | signature of the provider | `v=DKIM1; k=rsa; p=...` |
| DMARC (`TXT` on `_dmarc`) | what receivers do with other mail | `v=DMARC1; p=quarantine; rua=mailto:ops@example.ch` |

A domain has only one SPF record: add the provider to an existing one. Check the result by registering with an address
at a large provider and looking at the message source: `spf`, `dkim` and `dmarc` must all say `pass`.

### Set up

Publish your terms and your privacy policy first; registrants must accept them. Then fill in the registration part of
`.env`:

- `POS_SIGNUP_OPERATOR_EMAIL`: your address, for new, waiting and failed registrations and licence requests.
- `POS_SIGNUP_TERMS_URL`, `POS_SIGNUP_PRIVACY_URL`, and `POS_SIGNUP_TERMS_VERSION`, a name such as `2027-01` that is
  stored with each registration. Change it whenever the texts change.
- `POS_SIGNUP_SECRET` and `POS_PORTAL_DB_PASSWORD`: `openssl rand -hex 24` each. Changing the secret later makes all
  licence links sent so far invalid.
- `POS_SMTP_HOST`, `POS_SMTP_PORT`, `POS_SMTP_USER`, `POS_SMTP_PASSWORD`, `POS_SMTP_FROM`: the mail server (STARTTLS).
- Optional: `POS_SIGNUP_TRIAL_DAYS` (30), `POS_SIGNUP_RESERVED_CODES`, `POS_PRICING_URL`, and the limits below.

```sh
sudo ./signup.sh setup
```

It names every missing value and changes nothing until all are set. Then it creates the registration database, starts
the service, sets `POS_SIGNUP_ENABLED=true` and installs the timer. Register a business of your own as a test.

The timer runs as root, so from now on run `tenant.sh` and `signup.sh` with `sudo` as well. Check the timer with:

```sh
systemctl list-timers paynesh-signup.timer
journalctl -u paynesh-signup --since today
```

After changing values in `.env`, run `sudo ./tenant.sh generate`.

### Limits

A confirmed registration waits while `POS_SIGNUP_MAX_ACTIVE` businesses (default 15; active ones, also those you
created by hand) are running, or after `POS_SIGNUP_MAX_PER_DAY` installations (default 5) were created today. You and
the registrant get an e-mail. It continues by itself, oldest first, when there is room: the next day, after a business
was suspended or a trial ended, or after you raised the limit. Raise `POS_SIGNUP_MAX_ACTIVE` only if the server has the
memory (section 1).

### See what is open

```sh
sudo ./signup.sh list
```

shows registrations that are not finished, open licence requests and ended trials.

### When a registration fails

A failed creation is tried once more. If that fails too, you get an e-mail with the reason, the registrant is told that
it takes longer, and the next registrations continue. The output is in `deploy/cloud/.signup-<code>.log`. Fix the
cause, then:

```sh
sudo ./signup.sh retry tanne
```

### Trials and licences of registered businesses

- The contact gets an e-mail 7 days and 1 day before the last day, and one after the end. A trial ends at 05:00 on the
  day after its last day. Admins see the remaining days in the app.
- A licence request arrives by e-mail with the billing details. Send the invoice, then run
  `sudo ./tenant.sh license <code> <last day>`. The request closes, and the contact gets a confirmation.
- 30 and 7 days before a licence ends, and once after it, you get a reminder. The business keeps running.

### Switch off

Set `POS_SIGNUP_ENABLED=false` in `.env` and run `sudo ./tenant.sh generate`. The form disappears; all businesses keep
running and trials still end. As long as it is off, no reminders are sent, the personal licence links do not open, and
registrations already confirmed wait. `sudo ./signup.sh setup` switches it on again.

## 4. Backup and restore

Every day at `POS_BACKUP_TIME` the backup container writes, per business, shared or dedicated,
`backups/<code>/paynesh-<code>-<stamp>.dump` (database) and `...-images.tar.gz` (menu images), and copies both to
`POS_BACKUP_REMOTE/<code>/`. Files older than `POS_BACKUP_KEEP_DAYS` are deleted on both sides. A failing business is
logged as `BACKUP FAILED <code>`; the others are still backed up.

```sh
./tenant.sh backup            # all businesses now
./tenant.sh backup baeren     # one business now
docker compose --env-file .env -f compose.yml -f compose.tenants.yml logs --tail 20 backup
```

Check once a week that new files arrive in the bucket.

### Restore one business

```sh
ls backups/baeren             # or list the bucket; pick the stamp, e.g. 2026-11-30_0330
./tenant.sh restore baeren 2026-11-30_0330
```

Only `baeren` is stopped and replaced; the other businesses keep running, also those in the shared backend, which
drops `baeren` for the restore and loads it again afterwards. A backup restores into either kind of backend, also
after a `move`. A backup that is no longer on the server is fetched from the bucket. If the restore fails, the
database stays as it was.

### Restore the registration data

The daily backup also writes `backups/_signup/paynesh-signup-<stamp>.dump` (registrations, licence requests, e-mails)
and `...-plans.tar.gz` (plan and last day of every business).

```sh
sudo ./signup.sh restore 2026-11-30_0330
```

Plan files that still exist are kept, because they are newer than the backup.

### Move an on-site installation to the cloud

1. On the on-site server, take a backup (`docker compose exec backup /scripts/backup.sh`, see
   [operations.md](operations.md#5-backup-and-restore)).
2. On the hosted server, create the business: `./tenant.sh create baeren "Restaurant Bären"`.
3. Copy the two files to `backups/baeren/`, renamed to `paynesh-baeren-<stamp>.dump` and
   `paynesh-baeren-<stamp>-images.tar.gz`.
4. `./tenant.sh restore baeren <stamp>`. Staff log in with their existing PINs.
5. Switch the devices to the store app (next section) and enter the code `baeren`.

### Rebuild a lost server

Install as in section 1 with the saved `.env` and `tenants/` directory (`tenants/shared.json` is generated again),
run `./tenant.sh generate`, then for each
business copy its newest backup from the bucket and run `./tenant.sh restore <code> <stamp>`.

With registration, delete the saved plan files before `generate`, so that the newer ones from the backup are used:
`rm tenants/*.plan`. Before anything else is done with trials, run `sudo ./signup.sh setup`, then `sudo ./signup.sh
restore <stamp>` and `sudo ./tenant.sh generate`.

## 5. Apps

The store app is one build for all businesses. Build it from `app/` with the domain and **without** `API_BASE_URL`:

```sh
flutter build appbundle --dart-define=POS_CLOUD_DOMAIN=paynesh.example.ch
flutter build ipa --dart-define=POS_CLOUD_DOMAIN=paynesh.example.ch
```

On first start the app asks for the business code, shows the business name to confirm, and remembers it. **Change
business** on the login screen connects to another one. The web app needs no code: open
`https://<code>.paynesh.example.ch/`.

Apps built with `API_BASE_URL` (on-site installations) keep connecting to that address only.

## 6. Security notes

- The backends are not reachable from outside; only Caddy is. Each business's database role can connect to its own
  database only.
- The shared backend takes the business from Caddy's `X-Paynesh-Business` header only, and only from a proxy in the
  server's own network; Caddy replaces any value a client sends. A request without a known business gets 404. Every
  request runs with the database, images, caches and logins of its business only, and log lines name the business.
- `tenants/shared.json` contains the database passwords of all shared businesses: keep it with the same care as
  `tenants/*.env`. It is readable only by root and the shared backend.
- Logins: 5 wrong PINs lock an account for 5 minutes; 20 failed logins from one address within 15 minutes block that
  address for 15 minutes. A blocked address shows in the backend log as `Logins from <address> rejected`.
- The registration service has no access to Docker or to the businesses' databases. It stores the chosen PIN only as a
  hash and deletes it when the installation is ready. Unconfirmed registrations are deleted after 7 days.
- The API description (`/v3/api-docs`) is switched off on hosted backends.

## 7. Trial run

`./selftest.sh` checks the whole setup on a trial machine: shared and dedicated businesses, HTTPS, separation,
suspend/resume, backup and restore, updates with a failing migration, moves in both directions, and registration from
the form to the licence, with a local mail server. It sets test values in `.env`.
It only runs with `POS_CLOUD_DOMAIN` ending in `.test` and `POS_CADDY_GLOBAL=local_certs`, and is what CI
runs. Never run it on a production server.
