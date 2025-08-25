docker compose -f pwd.yml -f docker-compose.override.yml up -d

# 1) Clean any half-installed state (safe to run even if not installed)
docker compose exec backend bench --site 3pl.localhost uninstall-app wms_three_pl --yes || true
docker compose exec backend bench --site 3pl.localhost remove-from-installed-apps wms_three_pl || true

# 2) Ensure bench sees your app and Python can import it
docker compose exec backend bash -lc 'cd /home/frappe/frappe-bench && ls -1 apps > sites/apps.txt && cat sites/apps.txt'
docker compose exec backend /home/frappe/frappe-bench/env/bin/python -m pip install -e /home/frappe/frappe-bench/apps/wms_three_pl
docker compose exec backend /home/frappe/frappe-bench/env/bin/python -c "import wms_three_pl; print(wms_three_pl.__file__)"

# 3) Reinstall the app and migrate
docker compose exec backend bench --site 3pl.localhost install-app wms_three_pl
docker compose exec backend bench --site 3pl.localhost migrate
docker compose exec backend bench clear-cache

# 4) (Only if you added JS/CSS) make frontend import and build assets
docker compose exec frontend /home/frappe/frappe-bench/env/bin/python -m pip install -e /home/frappe/frappe-bench/apps/wms_three_pl
docker compose exec frontend bench build --app wms_three_pl

# 5) Restart and verify
docker compose restart backend frontend
docker compose exec backend bench --site 3pl.localhost list-apps