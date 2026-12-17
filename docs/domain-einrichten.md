# Instanz unter eigener Domain veröffentlichen

Anleitung, um eine PayNesh-Instanz auf dem eigenen Linux-Rechner (Setup aus `deploy/`) über das Internet erreichbar zu
machen und eine passende APK zu bauen. So eingerichtet am 17.12.2026 für `kasse.paynesh.ch`.

```
Handy -> kasse.paynesh.ch -> Router (öffentliche IP) -> 192.168.1.41 (Linux) -> Caddy -> App und Backend
         DNS bei Infomaniak   Ports 80 und 443           Docker                 HTTPS von Let's Encrypt
```

## Verwendete Werte

| Was | Wert |
|---|---|
| Adresse der App | `kasse.paynesh.ch` |
| Linux-Rechner im LAN | `192.168.1.41` |
| Router | `http://192.168.1.1` (Sunrise) |
| DNS und DynDNS | Infomaniak, Benutzer `payneshdyndns` |
| Zugangsdaten für DynDNS | `/etc/infomaniak-dyndns.conf` auf dem Linux-Rechner |
| Einstellungen der Instanz | `.env` im Ordner `deploy/` auf dem Linux-Rechner |

Kennwörter gehören nicht in diese Datei, sondern in einen Passwortmanager.

**Warum nicht direkt `paynesh.ch`?** Die Adresse ist fest in die APK eingebaut, und das Cloud-Setup
([cloud-operations.md](cloud-operations.md)) braucht `paynesh.ch` später selbst.

**Nur eine Instanz pro Anschluss:** Die Ports 80 und 443 können nur an ein Ziel gehen. Für eine zweite öffentliche
Instanz am selben Anschluss reicht diese Anleitung nicht. Dafür braucht es einen gemeinsamen Reverse Proxy oder das
Cloud-Setup.

## 1. DynDNS bei Infomaniak anlegen

Die IP des Internetanschlusses kann sich ändern. DynDNS hält den DNS-Eintrag aktuell.

Infomaniak Manager → Domain → **Dynamic DNS** → hinzufügen:

| Feld | Eintrag |
|---|---|
| Hostname | `kasse` (`.paynesh.ch` wird ergänzt) |
| IP-Adresse | «Ich möchte meine aktuelle IP-Adresse verwenden» (zu Hause, ohne VPN) |
| Benutzername | frei wählbar |
| Kennwort | nur Buchstaben und Ziffern, z. B. aus `openssl rand -hex 16` |

Die Ziel-IP ist die **öffentliche** IP des Anschlusses, nicht `192.168.1.41`.

## 2. IP automatisch melden (Linux)

Die DynDNS-Funktion des Routers meldete mit Infomaniak «Not Accepted». Deshalb bleibt sie **deaktiviert**, und der
Linux-Rechner meldet die IP.

```sh
sudo install -m 600 /dev/null /etc/infomaniak-dyndns.conf
sudo nano /etc/infomaniak-dyndns.conf
```

Inhalt:

```
url = "https://infomaniak.com/nic/update"
get
ipv4
silent
show-error
max-time = 30
data-urlencode = "hostname=kasse.paynesh.ch"
data-urlencode = "username=DEIN_BENUTZER"
data-urlencode = "password=DEIN_KENNWORT"
```

Testen:

```sh
sudo curl -K /etc/infomaniak-dyndns.conf; echo
```

`good` oder `nochg` mit der IP heisst: funktioniert. Dann alle 5 Minuten ausführen lassen:

```sh
echo '*/5 * * * * root curl -K /etc/infomaniak-dyndns.conf 2>&1 | logger -t dyndns' | sudo tee /etc/cron.d/infomaniak-dyndns
```

Nach gut 5 Minuten prüfen:

```sh
sudo journalctl -t dyndns -n 5
dig +short kasse.paynesh.ch
```

## 3. Router: feste IP und Portweiterleitung

1. **DHCP:** den Linux-Rechner aus der Geräteliste wählen und `192.168.1.41` fest zuweisen.
2. **Port Weiterleitung** → «Neue Regel hinzufügen», zwei Regeln:

| Feld | Regel 1 | Regel 2 |
|---|---|---|
| Aktiv | ja | ja |
| Service Name | `paynesh-http` | `paynesh-https` |
| WAN Interface | Standard | Standard |
| Start Port / End Port | 80 / 80 | 443 / 443 |
| Translation Start / End Port | 80 / 80 | 443 / 443 |
| Server IP Adresse | 192.168.1.41 | 192.168.1.41 |
| Configure Originating IP | nein | nein |
| Protokoll | TCP | TCP |

In der Übersicht muss bei **beiden** Regeln der Status `aktivieren` stehen. Keine weiteren Ports öffnen (auch kein SSH)
und nicht «DMZ» verwenden.

**Test am Handy ohne WLAN:** `http://kasse.paynesh.ch` öffnen. `ERR_SSL_PROTOCOL_ERROR` ist hier **richtig**: Die Anfrage
erreicht Caddy, nur das Zertifikat fehlt noch. Bei einer Zeitüberschreitung greift die Weiterleitung nicht.

## 4. Absichern und Backup

Nach Schritt 5 ist die Login-Seite öffentlich. Vorher:

1. In der App unter **Personal** nicht erratbare PINs setzen, vor allem für Admins, und Testkonten deaktivieren.
2. Den Ordner der Instanz auf Port 443 finden:

   ```sh
   docker ps --filter publish=443 --format '{{.Names}} | {{.Label "com.docker.compose.project.working_dir"}}'
   ```

3. Im gefundenen Ordner ein Backup machen und die Einstellungen sichern:

   ```sh
   cd /GEFUNDENER/ORDNER
   docker compose exec backup /scripts/backup.sh
   cp -p .env .env.vor-domain
   ```

4. Die API-Beschreibung abschalten. Dazu `docker-compose.override.yml` im selben Ordner anlegen oder ergänzen:

   ```yaml
   services:
     backend:
       environment:
         POS_API_DOCS: "false"
   ```

## 5. Domain und Zertifikat einschalten

Ausserhalb des Betriebs ausführen. Danach funktionieren `https://192.168.1.41` und damit gebaute APKs **nicht mehr**;
alle Geräte nutzen die neue Adresse, auch im WLAN.

In `.env` zwei Zeilen ändern. Mit einer E-Mail-Adresse bei `POS_TLS` holt und erneuert Caddy das Zertifikat selbst:

```
POS_HOSTNAME=kasse.paynesh.ch
POS_TLS=deine@mailadresse.ch
```

```sh
docker compose up -d
docker compose logs -f web     # auf "certificate obtained successfully" warten, dann Ctrl+C
```

Prüfen:

```sh
curl https://kasse.paynesh.ch/api/health      # {"status":"UP"}
curl -s -o /dev/null -w '%{http_code}\n' https://kasse.paynesh.ch/api/v3/api-docs     # 404
```

Am Handy ohne WLAN muss `https://kasse.paynesh.ch` die Login-Seite ohne Warnung zeigen.

**Zurück zum alten Stand:**

```sh
cp -p .env.vor-domain .env && docker compose up -d
```

## 6. APK bauen (Mac)

Im Projektordner:

```sh
cd app
flutter build apk --release --dart-define=API_BASE_URL=https://kasse.paynesh.ch/api
cp build/app/outputs/flutter-apk/app-release.apk ~/Downloads/paynesh-kasse.apk
```

- `/api` am Ende nicht vergessen. `POS_ROOT_CA` ist mit einem Let's-Encrypt-Zertifikat nicht nötig.
- Die APK aufs Handy übertragen, öffnen und die Installation aus dieser Quelle erlauben. Danach ohne WLAN anmelden.
- Sie ersetzt eine bereits installierte PayNesh-App, weil alle Builds dieselbe App-ID haben.
- Für jede andere Adresse braucht es eine eigene APK.
- Vor einem Update `version` in `app/pubspec.yaml` erhöhen, z. B. von `0.1.0+1` auf `0.1.1+2`.
- **Noch offen:** Die APK ist mit dem Debug-Key des Macs signiert (`~/.android/debug.keystore`). Vor dem Verteilen einen
  eigenen Signaturschlüssel einrichten; beim Wechsel muss die App einmal neu installiert werden.

## Wenn etwas nicht geht

| Problem | Ursache und Lösung |
|---|---|
| DynDNS: `could not resolve host: infomaniak.com.nic.update` | Punkte statt Schrägstriche in der `url`-Zeile |
| DynDNS: `badauth` | Benutzername oder Kennwort falsch; keine Sonderzeichen verwenden |
| DynDNS: `nohost` | `hostname` stimmt nicht mit dem Eintrag bei Infomaniak überein |
| Zeitüberschreitung von aussen | `dig +short kasse.paynesh.ch` mit `curl -4 https://ifconfig.me` (auf dem Linux-Rechner) vergleichen; Status beider Router-Regeln prüfen |
| `ERR_SSL_PROTOCOL_ERROR` nach Schritt 5 | Kein Zertifikat: `docker compose logs --tail 50 web`, Port 80 und 443, `POS_HOSTNAME` prüfen |
| Geht über mobile Daten, aber nicht im WLAN | Der Router leitet die eigene öffentliche IP nicht zurück; im Router einen lokalen DNS-Eintrag auf `192.168.1.41` anlegen |
| App meldet keine Verbindung, Browser geht | APK mit falscher Adresse gebaut (Schritt 6) |

Updates und Wiederherstellung: siehe [operations.md](operations.md).
