# Website paynesh.com

Anleitung für die öffentliche Seite auf `https://www.paynesh.com/` in fünf Sprachen: Deutsch unter `/`, Englisch
unter `/en/`, Französisch unter `/fr/`, Italienisch unter `/it/` und Spanisch unter `/es/` (Change
`add-contact-onepager`). Die Seite ist reines HTML und CSS ohne JavaScript, Cookies oder Inhalte von
anderen Servern. Sie läuft auf dem Webhosting von Infomaniak, unabhängig vom App-Server auf `paynesh.ch`.

```
website/
  public/              wird 1:1 veröffentlicht
    index.html         Deutsch
    en/index.html      Englisch
    fr/index.html      Französisch
    it/index.html      Italienisch
    es/index.html      Spanisch
    style.css
    paynesh-mark.svg   Kopie von app/assets/branding/paynesh_mark.svg
    favicon.png        Kopie von app/web/favicon.png
    .htaccess          Weiterleitungen und Sicherheits-Header
  check.sh             prüft die Seiten (läuft auch in der CI)
  publish.sh           lädt public/ hoch
```

Nur der Inhalt von `public/` wird hochgeladen. `check.sh` und `publish.sh` sind auf der Website nicht erreichbar.

## 1. Hosting und Zertifikat bei Infomaniak (einmalig)

1. Im Infomaniak Manager ein Webhosting wählen oder bestellen und darin eine Website für `paynesh.com` anlegen.
   `www.paynesh.com` als Alias derselben Website hinzufügen. Als Ordner der Website einen eigenen Ordner mit dem
   Namen `paynesh.com` verwenden (z. B. `sites/paynesh.com`): `publish.sh` lädt nur in einen Ordner mit diesem Namen
   hoch und löscht dort alles, was nicht im Repository liegt.
2. DNS: `paynesh.com` und `www.paynesh.com` müssen auf das Webhosting zeigen. Liegt die Domain bei Infomaniak, setzt
   der Manager die Einträge beim Verknüpfen selbst. Die Einträge von `paynesh.ch` (App und Cloud-Server) dabei nicht
   ändern.
3. Unter **SSL-Zertifikate** ein kostenloses Let's-Encrypt-Zertifikat für `paynesh.com` **und** `www.paynesh.com`
   ausstellen.
4. Optional **HTTPS erzwingen** einschalten. Die `.htaccess` leitet `http://` und `paynesh.com` ohnehin mit 301 auf
   `https://www.paynesh.com` mit demselben Pfad weiter.
5. HSTS noch **nicht** einschalten, solange das Hosting eingerichtet wird; es lässt sich schlecht rückgängig machen.

## 2. SSH-Zugang (einmalig)

1. Im Manager unter **FTP / SSH** einen SSH-Benutzer anlegen (falls das Angebot SSH enthält) und den eigenen
   öffentlichen Schlüssel (`~/.ssh/id_ed25519.pub`) hinterlegen.
2. Einen Eintrag in `~/.ssh/config` anlegen, z. B.:

   ```
   Host paynesh-web
     HostName <Server aus dem Manager>
     User <SSH-Benutzer>
     IdentityFile ~/.ssh/id_ed25519
   ```

3. Testen: `ssh paynesh-web ls` zeigt den Ordner `sites` (oder wo die Website liegt).

Kennwörter und Schlüssel gehören nicht ins Repository.

## 3. Veröffentlichen

Immer zuerst einen Probelauf. Er zeigt, welche Dateien hochgeladen und welche im Zielordner gelöscht würden, ändert
aber nichts:

```sh
WEBSITE_TARGET=paynesh-web:sites/paynesh.com ./website/publish.sh --dry-run
```

Wenn die Liste stimmt (nur Dateien aus `website/public/`, keine fremden Ordner unter „deleting“):

```sh
WEBSITE_TARGET=paynesh-web:sites/paynesh.com ./website/publish.sh
```

`publish.sh`

- bricht ab, wenn `WEBSITE_TARGET` fehlt oder nicht auf den Ordner `paynesh.com` endet;
- führt zuerst `website/check.sh` aus und bricht ab, wenn die Prüfung fehlschlägt;
- kopiert mit `rsync -rlvz --delete` den Inhalt von `website/public/` und lässt dabei `.well-known` (Prüfung des
  Zertifikats) und `.DS_Store` aus.

Nach dem Hochladen die Seite neu laden: HTML wird mit `Cache-Control: no-cache` ausgeliefert, neue Texte erscheinen
also sofort.

### Ohne SSH: Dateimanager

Enthält das Hosting kein SSH:

1. `./website/check.sh` ausführen; es muss `website ok` melden.
2. Im Manager den **Dateimanager** (oder einen SFTP-Client) öffnen und den Ordner `paynesh.com` wählen.
3. Den **Inhalt** von `website/public/` hochladen, inklusive der Ordner `en/`, `fr/`, `it/` und `es/` (je mit ihrer
   `index.html`) und der versteckten Datei `.htaccess` (im Finder mit `Cmd+Shift+.` sichtbar machen). In WebFTP
   zuerst den Ordner anlegen, dann die Datei hineinladen. Die Ordner `website/` selbst, `check.sh` und `publish.sh` nicht
   hochladen.
4. Dateien, die es im Repository nicht mehr gibt, von Hand löschen; `.well-known` stehen lassen.

## 4. Prüfen nach dem Veröffentlichen

- `https://www.paynesh.com/`, `/en/`, `/fr/`, `/it/` und `/es/` öffnen sich ohne Zertifikatswarnung, und der
  Sprachumschalter „DE | EN | FR | IT | ES“ führt jeweils zur richtigen Sprache.
- `http://paynesh.com/en/` endet auf `https://www.paynesh.com/en/`.
- `https://www.paynesh.com/publish.sh` und `https://www.paynesh.com/check.sh` antworten mit 404.
- In den Entwicklertools des Browsers gehen alle Anfragen an `www.paynesh.com`, und unter „Cookies“ ist nichts
  gespeichert.

Kurz von der Kommandozeile:

```sh
curl -sI http://paynesh.com/en/ | grep -i '^location'          # https://www.paynesh.com/en/
curl -sI https://www.paynesh.com/ | grep -i 'content-security'  # Header vorhanden
curl -so /dev/null -w '%{http_code}\n' https://www.paynesh.com/check.sh   # 404
```

## 5. Zurück auf eine frühere Version

Die veröffentlichte Seite ist immer ein Stand des Repositorys. Für ein Rollback den früheren Stand auschecken und
erneut veröffentlichen:

```sh
git log --oneline -- website/public          # gewünschten Commit suchen
git checkout <commit> -- website/public
WEBSITE_TARGET=paynesh-web:sites/paynesh.com ./website/publish.sh --dry-run
WEBSITE_TARGET=paynesh-web:sites/paynesh.com ./website/publish.sh
git checkout HEAD -- website/public          # Arbeitskopie wieder auf den aktuellen Stand
```

Im Notfall lässt sich die Website im Infomaniak Manager auch ganz ausschalten.

## 6. Texte ändern

- Deutsch steht in `website/public/index.html`, die anderen Sprachen in `website/public/<sprache>/index.html` (`en`,
  `fr`, `it`, `es`). Jede Änderung **in allen fünf Dateien** machen, im selben Pull Request.
- Alle Seiten haben dieselben Abschnitte in derselben Reihenfolge (`<section id="about">`, `features`, `pricing`,
  `contact`, `legal`, `privacy`). Ein neuer Abschnitt braucht auf allen Seiten dieselbe `id`.
- Sprachumschalter und `<link rel="alternate" hreflang>` stehen auf jeder Seite für alle fünf Sprachen. Eine neue
  Sprache braucht einen eigenen Ordner, einen Eintrag in `languages` in `website/check.sh` und auf allen Seiten einen
  Link im Umschalter und im `<head>`.
- Französisch: vor `?`, `:`, `;` und `!` ein geschütztes Leerzeichen (`&nbsp;`) setzen, damit das Zeichen nicht allein
  auf eine neue Zeile rutscht.
- Französisch, Italienisch und Spanisch wurden nicht von Muttersprachlern geschrieben; Änderungen dort möglichst
  gegenlesen lassen.
- Kontaktdaten (E-Mail, Telefon, Adresse) stehen auf jeder der fünf Seiten zweimal: im Abschnitt Kontakt und im Impressum.
- Erlaubt sind nur Dateien aus `website/public/`. Kein `<script>`, kein `<iframe>`, keine Bilder, Schriften oder CSS
  von anderen Servern, kein `style="…"` (die Content-Security-Policy blockiert es). Links nach aussen nur auf
  `paynesh.com`, `www.paynesh.com` und `paynesh.ch`; `mailto:` und `tel:` sind erlaubt.
- Vor dem Commit `./website/check.sh` ausführen. Die CI (Job `website` in `.github/workflows/ci.yml`) prüft dasselbe.
- Lokal ansehen, mit denselben Headern wie auf dem Hosting: einen Apache-Container (`httpd`) mit `mod_rewrite`,
  `mod_headers` und `AllowOverride All` für `htdocs` starten und `website/public` als `htdocs` einbinden, dann
  `http://localhost:8080/` öffnen. Ohne Header reicht auch `python3 -m http.server -d website/public 8080`.

## 7. Verbindung zum App-Server

Der Cloud-Server kann Besucher von `paynesh.ch` auf diese Seite schicken: mit der Einstellung
`POS_WEBSITE=https://www.paynesh.com` (Change `redirect-domain-to-website`), beschrieben in
[cloud-operations.md](cloud-operations.md). Die Website selbst hängt nicht vom App-Server ab.
