# C++ JupyterLab – Self-Hosting

JupyterLab mit `xeus-cling` (C++17-Kernel) als Docker-Image, ausgelegt für Betrieb
hinter Coolify oder mit reinem Docker Compose.

## Dateien
- `Dockerfile` – baut das Image (Kernel + JupyterLab + Eigen/fmt/xwidgets)
- `docker-compose.yml` – Service, Volume, Token
- `cpp_jupyter_tutorial.ipynb` – wird ins Image kopiert (muss im Build-Context liegen)

## ⚠️ Sicherheit zuerst
JupyterLab erlaubt beliebige Code-Ausführung **und Shell-Zugriff auf dem Container/Server**.
Niemals ohne Auth + HTTPS ins offene Netz stellen.
- **Token** (`JUPYTER_TOKEN`) immer setzen – lang & zufällig:
  `openssl rand -hex 32`
- **HTTPS** übernimmt Coolify (Traefik + Let's Encrypt) automatisch.
- Optional zusätzlich: Basic-Auth oder IP-Allowlist im Proxy davor.

---

## Variante A: Coolify (empfohlen)
1. Neues Projekt → **Docker Compose** (oder Dockerfile-App) → dein Git-Repo mit diesen Dateien.
2. **Ports Exposes:** `8888` eintragen. Die `ports:`-Zeile in der Compose-Datei entfernen
   oder auf `127.0.0.1` gebunden lassen – Coolify mappt selbst über Traefik.
3. **Environment/Secrets:** `JUPYTER_TOKEN` = dein `openssl rand -hex 32`-Wert.
4. Domain zuweisen → deployen. SSL wird automatisch ausgestellt.
5. Zugriff: `https://deine-domain/lab?token=DEIN_TOKEN`

Das Volume `cpp_jupyter_data` sichert deine Notebooks über Redeploys hinweg.

## Variante B: Reines Docker Compose
```bash
export JUPYTER_TOKEN=$(openssl rand -hex 32)
docker compose up -d --build
echo "http://127.0.0.1:8888/lab?token=$JUPYTER_TOKEN"
```
(Der Port ist auf `127.0.0.1` gebunden – für Fernzugriff einen Reverse-Proxy mit TLS davorsetzen,
nicht direkt auf `0.0.0.0` öffnen.)

---

## Passwort statt Token (optional)
Statt eines Tokens kannst du ein Passwort hinterlegen. Hash erzeugen:
```bash
docker run --rm condaforge/miniforge3 python -c \
  "from jupyter_server.auth import passwd; print(passwd())"
```
Den Hash dann im Container als `c.ServerApp.password` (via
`--ServerApp.password="argon2:..."` oder Config-Datei) setzen und `JUPYTER_TOKEN` weglassen.

## Architektur-Hinweis (wichtig)
`xeus-cling` liefert conda-forge **nur für linux-64 (amd64)** aktuell aus; die ARM-Builds
(`linux-aarch64`) hängen auf einer alten Version fest. Auf einem **ARM-Server** (z. B. Ampere,
Raspberry Pi, manche Hetzner-Arm-Instanzen) baut das Image so nicht sauber. Dann Optionen:
- Image auf einer amd64-Maschine bauen und als multi-arch-fähig nur amd64 deployen, oder
- auf **`xeus-cpp`** wechseln (Clang-REPL-basiert, besserer Multi-Arch-Support) – dann muss der
  Library-Abschnitt im Tutorial (die `#pragma cling`-Direktiven) angepasst werden.

## Persistenz & Backup
Notebooks liegen im Named Volume `cpp_jupyter_data`. Backup z. B.:
```bash
docker run --rm -v cpp_jupyter_data:/data -v "$PWD":/backup alpine \
  tar czf /backup/jupyter-backup.tgz -C /data .
```
