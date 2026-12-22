# Cloud operations

How to run the installations of many businesses on one hosted server (change `cloud-hosting`). Each business gets
its own subdomain, its own database with its own role, and its own image directory. One backend serves all businesses
(change `share-hosted-backend`); it keeps their data apart by the subdomain the request came in on. For a server inside one restaurant, see [operations.md](operations.md) instead.

> **Printing:** a hosted installation does not reach network printers in the restaurant; their tickets stay queued.
> **USB printers** print: they are plugged into a PC, Mac, or Android tablet in the restaurant whose **Print bridge**
> screen fetches the tickets from the server over HTTPS (change `add-escpos-printers`; see "USB printers and the print
> bridge" in [printing.md](printing.md)). Nothing needs to be opened in the restaurant's network. Network printers on
> hosted installations wait for a later change.

```
  Server (Docker)
  +-------------------------------------------------------------------------+
  |  web (Caddy, ports 80/443, Let's Encrypt per subdomain)                 |
  |    baeren.<domain>  /api/* -> backend, X-Pos-Business: baeren  /* -> app |
  |    sonne.<domain>   /api/* -> backend, X-Pos-Business: sonne   /* -> app |
  |  backend:  one for all businesses; reads tenants/*.env                  |
  |            pool per business -> pos_baeren, pos_sonne, ...             |
  |            images in the volume "images": baeren/, sonne/, ...         |
  |  postgres: database + role pos_baeren, pos_sonne, ...                   |
  |  backup:   daily, per business, copied off the server                   |
  +-------------------------------------------------------------------------+
  networks: edge = web + backend; db = backend + postgres + backup;
            portal = web + registration service + postgres
```

Everything lives in `deploy/cloud/`. `tenants/<code>.env` is the list of businesses: the backend reads it, and
`tenant.sh` generates `caddy/<code>.caddy` from it. Do not edit the generated files. Caddy sets `X-Pos-Business` from
the subdomain and replaces any value a client sends. A business that is suspended, has an ended trial, or whose
database cannot be migrated or reached answers "not available"; the others are not affected.

## 1. Server

- A Linux VPS (e.g. Infomaniak) with Docker Engine and the Compose plugin, `git`, `curl`, `openssl`, `perl` and
  `flock` (the last two are part of every Debian and Ubuntu).
- Memory: about 1.5 GB for the system, PostgreSQL, Caddy and the registration service, plus the backend's limit
  `POS_BACKEND_MEMORY_SHARED` (default 1 GB), plus a few MB per database connection in PostgreSQL. See "Capacity"
  below.
- Open ports 80 and 443 only.

### Capacity

One backend serves all businesses. Two things limit how many fit on one server: the backend's memory, and
PostgreSQL's database connections (change `tune-hosted-backend-resources`).

Each running business has its own pool of at most `POS_BACKEND_DB_POOL` connections. A pool opens connections only
while the business works and closes them after 2 minutes without use, so idle businesses hold none. The connection
budget still counts every running business with its whole pool, so the server never runs out of connections when all
of them are busy at the same time.

| Server memory | Businesses (connections, defaults) |
|---|---|
| 8 GB | 93 |
| 16 GB | 93 |
| 32 GB | 93 (160 with `POS_PG_MAX_CONNECTIONS=500`) |

The memory the shared backend needs with 10, 50 and 200 businesses is measured on a trial server (change
`share-hosted-backend`, task 6.2); until then keep the default `POS_BACKEND_MEMORY_SHARED=1g` and watch
`docker stats paynesh-cloud-backend-1`. To measure a business of your own, use a trial business:
`./loadtest.sh https://<code>.<domain>/api <admin PIN>` (it changes its features, menu, tables and printers).

Settings in `.env` for the backend; `./tenant.sh update-all --no-pull` applies them:

- `POS_BACKEND_MEMORY_SHARED` (default `1g`): memory limit of the backend. A backend that runs out of memory is
  restarted by Docker; all businesses are unavailable for about half a minute.
- `POS_MIGRATION_THREADS` (default 4): businesses whose database is migrated at the same time after a start.
- `POS_BACKEND_DB_POOL` (default 3): database connections of each running business at most.
- `POS_BACKEND_JAVA_OPTS` (default
  `-XX:+UseSerialGC -Xss512k -XX:MaxMetaspaceSize=128m -XX:ReservedCodeCacheSize=48m`): JVM options for a small memory
  footprint. Empty: the JVM's defaults.
- `POS_TENANTS_GID`: the group that may read `tenants/*.env` besides you. The backend container joins it, and
  `tenant.sh` sets the group of every registry file. Leave it empty: the first `tenant.sh` command writes 10001 (as
  root) or your own group into `.env`.
- `POS_PG_MAX_CONNECTIONS` (default 300): connections of PostgreSQL in total. 20 of them stay free for backups,
  `tenant.sh` and the registration service; the rest is shared by the running businesses. With the defaults that is
  (300 − 20) / 3 = 93 businesses. Raise it when memory allows more businesses than that; each connection costs PostgreSQL
  a few MB. PostgreSQL takes a new value only when it is started again:

  ```sh
  docker compose --env-file .env -f compose.yml up -d postgres
  ```

  This interrupts all businesses for a few seconds; do it outside service hours. Any later `tenant.sh` command that
  starts the services does the same.

### Server full

When the running businesses would use more connections than the budget, `create` (and `resume`, `license` and
`extend-trial` for a business that does not run) stops before it changes anything:

```
tenant.sh: server full: no database connections left (raise POS_PG_MAX_CONNECTIONS or lower POS_BACKEND_DB_POOL); nothing was changed
```

Suspended businesses and ended trials do not count. Then either:

- suspend businesses that no longer need to run (`./tenant.sh suspend <code>`), or
- raise `POS_PG_MAX_CONNECTIONS` in `.env` and restart PostgreSQL as above, if the server has the memory (table above),
- or move businesses to a second server.

Registrations wait in this case too (section 3, "Limits").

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

Keep a copy of `.env` and of the `tenants/` directory outside the server: they contain the database passwords.

## 2. Businesses

### Create

```sh
./tenant.sh create baeren "Restaurant Bären"
```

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

shows code, state (`active`, `suspended`, `trial-ended`, or `creating`), health (`healthy`; `starting` while its
database is migrated; `failed` when the migration failed; `unavailable` when its database does not answer; `down` when
the backend does not answer; `stopped` when it does not run), plan (`trial` or `licensed`), last day (`-` without end) and name. The last line shows the
database connections in use and for how many more businesses there is room (section 1, "Capacity").

### Suspend and resume

```sh
./tenant.sh suspend baeren   # web and app show "not available"; all data is kept
./tenant.sh resume baeren
```

Neither restarts the backend: `tenant.sh` changes the registry and tells the backend to read it again. The other
businesses do not notice. The backend also reads the registry every minute by itself.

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
dc() { docker compose --env-file .env -f compose.yml "$@"; }
./tenant.sh list | grep '^tanne '           # must say trial-ended
rm tenants/tanne.env tenants/tanne.plan
./tenant.sh generate                        # the backend forgets tanne, Caddy no longer answers for it
dc exec postgres dropdb -U postgres pos_tanne   # in the database name, "-" of the code is "_"
dc exec -u root backend rm -rf /data/images/tanne
rm -r backups/tanne
```

Delete the folder `tanne/` in the backup bucket as well. The database role `pos_tanne` stays on purpose: it keeps the
code from being used by another business.

### Update all businesses

Take a backup first (`./tenant.sh backup`), then:

```sh
./tenant.sh update-all
```

It pulls the latest version, builds the images once, and restarts the shared backend, which then migrates every
business's database (`POS_MIGRATION_THREADS` at a time). It prints `healthy` or `FAILED` for every running business
and exits with an error if one failed. A failed business answers "not available"; the others run the new version.
Its log lines carry its code:

```sh
docker compose --env-file .env -f compose.yml logs backend | grep '\[baeren\]'
```

After fixing the cause, `./tenant.sh generate` makes the backend try the migration again (it also tries every minute by
itself). Use `--no-pull` to rebuild the checked-out version.

**Update outside opening hours:** all businesses are unavailable while the backend restarts, about half a minute plus
the migrations.

### Move to the shared backend

A server set up before change `share-hosted-backend` runs one backend container per business. `tenant.sh` refuses to
work on it until it is moved, once:

```sh
git pull
./tenant.sh migrate-to-shared
```

It backs up every business, copies each image volume `images-<code>` into the shared volume `images` (as `<code>/`),
stops the old backends, starts the shared one and checks every running business over HTTPS. All businesses are
unavailable for a few minutes, so do it outside opening hours. Logins, data and images stay; staff stay logged in
only until the old backends stop. The old image volumes and the old `compose.tenants.yml` (renamed to
`compose.tenants.yml.before-shared`) are kept. After checking the businesses, remove the old volumes:

```sh
./tenant.sh migrate-to-shared --cleanup
```

**Way back**, before `--cleanup` (images uploaded since the move are lost):

```sh
dc() { docker compose --env-file .env -f compose.yml "$@"; }
dc stop backend
git checkout <the version before>           # tenant.sh and compose.yml of the per-business setup
mv compose.tenants.yml.before-shared compose.tenants.yml
./tenant.sh generate
docker compose --env-file .env -f compose.yml -f compose.tenants.yml up -d --remove-orphans
```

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
the registrant get an e-mail. It also waits while the server has no database connections left for another business
(section 1, "Server full"). It continues by itself, oldest first, when there is room: the next day, after a business
was suspended or a trial ended, or after you raised the limit. Raise `POS_SIGNUP_MAX_ACTIVE` only if the server has the
memory (section 1, "Capacity").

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

Every day at `POS_BACKUP_TIME` the backup container writes, per business,
`backups/<code>/paynesh-<code>-<stamp>.dump` (database) and `...-images.tar.gz` (menu images), and copies both to
`POS_BACKUP_REMOTE/<code>/`. Files older than `POS_BACKUP_KEEP_DAYS` are deleted on both sides. A failing business is
logged as `BACKUP FAILED <code>`; the others are still backed up.

```sh
./tenant.sh backup            # all businesses now
./tenant.sh backup baeren     # one business now
docker compose --env-file .env -f compose.yml logs --tail 20 backup
```

Check once a week that new files arrive in the bucket.

### Restore one business

```sh
ls backups/baeren             # or list the bucket; pick the stamp, e.g. 2026-11-30_0330
./tenant.sh restore baeren 2026-11-30_0330
```

Only `baeren` answers "not available" while its database and images are replaced; the other businesses keep running,
also in the shared backend. A backup that is no longer on the server
is fetched from the bucket. If the restore fails, the database stays as it was.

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

Install as in section 1 with the saved `.env` and `tenants/` directory, run `./tenant.sh generate`, then for each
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

- The backend is not reachable from outside; only Caddy is, and only Caddy shares a network with it. The registration
  service cannot reach it. Each business's database role can connect to its own database only, and the backend
  connects to each database with that business's role.
- A request without `X-Pos-Business`, or for a business that does not run, gets "not available"; no request can
  touch two businesses. Management requests (`/internal/businesses`, used by `tenant.sh`) are answered only on port
  8091 inside the backend container, which no network reaches; over HTTPS `/api/internal/...` does not exist.
- `tenants/*.env` holds the database passwords. It is readable by you and the group `POS_TENANTS_GID` only, and
  mounted read-only into the backend.
- Logins: 5 wrong PINs lock an account for 5 minutes; 20 failed logins from one address within 15 minutes block that
  address for 15 minutes. A blocked address shows in the backend log as `Logins from <address> rejected`.
- The registration service has no access to Docker or to the businesses' databases. It stores the chosen PIN only as a
  hash and deletes it when the installation is ready. Unconfirmed registrations are deleted after 7 days.
- The API description (`/v3/api-docs`) is switched off on hosted backends.

## 7. Trial run

`./selftest.sh` checks the whole setup on a trial machine: two businesses, HTTPS, separation, the networks of the
shared backend, creating and restoring a business while another one takes orders, a failed migration during
`update-all`, suspend/resume, backup and restore, and registration from the form to the licence, with a local mail
server. It sets test values in `.env`.
It only runs with `POS_CLOUD_DOMAIN` ending in `.test` and `POS_CADDY_GLOBAL=local_certs`, and is what CI
runs. Never run it on a production server.
