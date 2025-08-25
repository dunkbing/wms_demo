# WMS 3PL – ERPNext Customizations

Custom 3PL workflow on top of ERPNext using a separate Frappe app (upgrade‑safe). Develop on macOS/Windows with Docker; deploy on Ubuntu with the same Docker stack. Site name: `3pl` (local domain `3pl.localhost`).

## Contents
- Local setup (macOS/Windows)
- Production setup (Ubuntu)
- Development workflow (custom app, fixtures, backups)
- References

---

## Local setup (macOS – recommended via Docker)

Prerequisites: Docker Desktop running, Git.

1) Clone the Docker stack
```bash
git clone https://github.com/frappe/frappe_docker
```

2) Bind‑mount this repo’s custom app into both backend and frontend containers (frontend is the Nginx/asset builder)
Create `/frappe_docker/docker-compose.override.yml` with:
```yaml
services:
  backend:
    volumes:
      - PATH_TO/wms/wms_three_pl:/home/frappe/frappe-bench/apps/wms_three_pl
  frontend:
    volumes:
      - PATH_TO/wms/wms_three_pl:/home/frappe/frappe-bench/apps/wms_three_pl
    environment:
      FRAPPE_SITE_NAME_HEADER: 3pl.localhost
```

3) Start the stack (with override so the mount is active)
```bash
cd frappe_docker
docker compose -f pwd.yml -f docker-compose.override.yml up -d 
```

4) Create site `3pl.localhost` and install ERPNext
```bash
docker compose exec backend bench new-site 3pl.localhost \
  --mariadb-root-password admin --admin-password admin --no-mariadb-socket
docker compose exec backend bench --site 3pl.localhost install-app erpnext
```

5) Create/install the custom app inside this repo (mounted into the containers)
```bash
# If starting new (creates app into PATH_TO/wms/wms_three_pl)
docker compose exec backend bench new-app --no-git wms_three_pl

# Install the app on the site
docker compose exec backend bench --site 3pl.localhost install-app wms_three_pl
docker compose exec backend bench migrate

# Make the app importable in frontend for asset builds (one-time):
docker compose exec frontend /home/frappe/frappe-bench/env/bin/python -m pip install -e /home/frappe/frappe-bench/apps/wms_three_pl

# Build assets (only needed if you add JS/CSS)
docker compose exec frontend bench build --app wms_three_pl
```

6) Open ERPNext
- URL: http://localhost:8080
- Login: Administrator / admin
- Active site: `3pl.localhost`

### Windows (Docker Desktop + WSL2)
Use the same steps, but in `docker-compose.override.yml` mount your Windows path, e.g.:
```yaml
services:
  backend:
    volumes:
      - /Users/harshit/Workspace/wms/wms_three_pl:/home/frappe/frappe-bench/apps/wms_three_pl
  frontend:
    volumes:
      - /Users/harshit/Workspace/wms/wms_three_pl:/home/frappe/frappe-bench/apps/wms_three_pl
    environment:
      FRAPPE_SITE_NAME_HEADER: 3pl.localhost

```

---

## Production setup (Ubuntu – Docker)

Prerequisites: Ubuntu 22.04+, sudo user, open ports 80/443.

1) Install Docker and clone the stack
```bash
sudo apt update
sudo apt install -y docker.io docker-compose-plugin git
git clone https://github.com/frappe/frappe_docker
cd frappe_docker
docker compose -f compose.yaml -f docker-compose.override.yml up -d
```

2) Create production site (use your domain) and install ERPNext
```bash
docker compose exec backend bench new-site 3pl.localhost \
  --mariadb-root-password <pwd> --admin-password <pwd> --no-mariadb-socket
docker compose exec backend bench --site 3pl.localhost install-app erpnext
```

3) Install your custom app from Git
```bash
# Push PATH_TO/wms/wms_three_pl to a remote first, then:
docker compose exec backend bench get-app https://github.com/<you>/wms_three_pl.git
docker compose exec backend bench --site 3pl.localhost install-app wms_three_pl
docker compose exec backend bench migrate
```

4) HTTPS & domain
Use the production files in `frappe_docker` (Traefik) to configure your domain and TLS.

---

## Development workflow

- Keep ERPNext core untouched; all changes live in `wms_three_pl` under this repo.
- Common commands
```bash
# Run DB migrations after model/fixture changes
docker compose exec backend bench migrate

# Rebuild frontend assets (if you add JS/SCSS)
docker compose exec backend bench build
```

- Fixtures (track config in Git)
```bash
docker compose exec backend bench --site 3pl.localhost export-fixtures
```

- Backups and restore
```bash
# Local backup
docker compose exec backend bench --site 3pl.localhost backup --with-files

# Restore on prod (copy .sql.gz to server first)
docker compose exec backend bench --site 3pl.localhost restore /path/backup.sql.gz --force
docker compose exec backend bench migrate
```
Keep `sites/<site>/site_config.json` encryption key if you restore private files.

- Version pinning
Use matching ERPNext/Frappe branches (e.g., `version-15`) in both dev and prod.

---

## References
- ERPNext repository: https://github.com/frappe/erpnext
- Frappe Docker: https://github.com/frappe/frappe_docker

