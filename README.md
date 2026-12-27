# DOCKER 4 Yii2 ADVANCED

**Download:**

```bash
git clone https://juergenarne@github.com/juergenarne/yii2advanced-docker-blueprint.git .
```

**Start:**

```bash
docker-compose up --build -d
```

Beenden

```bash
docker-compose down --rmi all
```

Aufrufen
(Vorher Routen in `/etc/hosts` auf `127.0.0.1` routen)

- `http://front.lx:8080`
- `http://back.lx:8080`
- `http://api.lx:8080`

## Lokal (Docker)

```bash
cp .env.dist .env   # Passwörter eintragen
docker compose up -d --build
```

Frontend `http://localhost:8089`, Backend `:8090`, API `:8091`, Media `:8092`, Datenbank `127.0.0.1:3307`.
Alle Ports hören nur auf `127.0.0.1` (`BIND_ADDRESS` in `.env`).

## Server (hinter einem Proxy)

Die Container laufen neben der bestehenden Installation; von außen erreichbar ist nur der Proxy
(erst der vorhandene Apache, später nginx).

1. **Projekt** nach `/opt/yii/<name>` klonen, `.env` aus `.env.dist` anlegen:
   - neue Passwörter, freie Ports (`ss -tlnp`), `BIND_ADDRESS=127.0.0.1`
   - `PHP_INI=./apache/php/php-prod.ini` (keine Fehlermeldungen im Browser)
   - `APACHE_HTDOCS` = Ordner, in dem `app/` liegt (die vorhandene Yii-Installation)
2. **Datenbank:** Dump der alten Datenbank nach `mariadb/initdb/` legen, er wird beim ersten Start
   importiert.
3. **Yii-Konfiguration:** in `.env` `YII_ENV=prod` und den SMTP-Zugang (`SMTP_…`) setzen. Nach dem ersten
   Start `php init --env=Production --overwrite=All` im Container ausführen (im Ordner `app`): Datenbank,
   Mail und Cookies sind dann aus `environments/prod` konfiguriert, Passwörter kommen nur aus der `.env`.
   HTTPS erkennt Yii am Header `X-Forwarded-Proto` des Proxys (`apache/Dockerfile`), `trustedHosts` ist nicht nötig.

4. `docker compose up -d --build`, dann über den Proxy testen.
5. **Proxy:**
   - Übergang mit dem vorhandenen Apache: `proxy/apache-proxy.conf.dist`
   - danach nginx: `proxy/nginx.conf.dist` und `proxy/kenb-proxy.conf`

Die Besucher-IP kommt per `X-Forwarded-For` an und steht im Apache-Log des Containers.

Datenbank von außen nur per SSH-Tunnel: `ssh -L 3307:127.0.0.1:<MYSQL_PORT> user@server`.
