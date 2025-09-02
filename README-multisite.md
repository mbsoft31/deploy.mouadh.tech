# Multi-site: FastAPI (apex) + Two Laravel Apps (school., research.) via Nginx + Let's Encrypt

## Hostnames
- `mouadh.tech` → FastAPI (Gunicorn/Uvicorn)
- `school.mouadh.tech` → Laravel 12 (PHP-FPM + Postgres + Redis)
- `research.mouadh.tech` → Laravel 12 (PHP-FPM + Postgres + Redis)

## Services
- `app` (FastAPI) — served at apex.
- `school-php`, `research-php` (PHP-FPM 8.3) — mount code from ./school and ./research.
- `postgres-school`, `postgres-research` — isolated databases.
- `redis-school`, `redis-research` — isolated caches/queues (different containers; you can consolidate later).
- `nginx` — single front door with 3 vhosts, HTTP→HTTPS redirect, HTTP/2, HSTS.
- `certbot` — ACME client (webroot).

## Quick start
```bash
# 1) Put/initialize your Laravel apps
#    Option A: copy existing apps into ./school and ./research
#    Option B: create new projects (inside each container):
docker compose run --rm school-php bash -lc "cd /var/www/school && composer create-project laravel/laravel:^12.x ."
docker compose run --rm research-php bash -lc "cd /var/www/research && composer create-project laravel/laravel:^12.x ."

# 2) Copy .env templates and adjust APP_URLs, keys, etc.
cp school/.env.example school/.env
cp research/.env.example research/.env

# 3) Edit top-level .env for domain/email if needed
# DOMAIN=mouadh.tech, SUBDOMAINS="school research"

# 4) Phase 1 -> issue SAN cert -> Phase 2
./setup.sh

# 5) Run Laravel post-setup (in each app, optional)
docker compose exec school-php php artisan storage:link
docker compose exec school-php php artisan migrate --force
docker compose exec research-php php artisan storage:link
docker compose exec research-php php artisan migrate --force
```

Afterward:
- https://mouadh.tech (FastAPI)
- https://school.mouadh.tech (Laravel)
- https://research.mouadh.tech (Laravel)

## Nginx
- Phase 1 serves `/.well-known/acme-challenge/` for all names.
- Phase 2 has three `server` blocks and **one** SAN certificate reused by all.
- Laravel blocks use `try_files ... /index.php?$query_string` + `fastcgi_pass` to the matching PHP-FPM service.

## Databases & Cache
- Each Laravel app gets its own Postgres and Redis service.
  - DB data persists in `./data/postgres_*`.
- For lighter ops, you can collapse to one Postgres + one Redis and just separate DB names/indexes.

## Renewals
Add a cron on the host:
```
17 3 * * * cd /opt/deploy-multisite && ./renew.sh >> /var/log/certbot-renew.log 2>&1
```

## Common Issues
- DNS must point A/AAAA records for all hostnames before issuance.
- Port 80 must be reachable from the Internet during issuance/renewals.
- Cloudflare orange-cloud (proxy) must be disabled during issuance/renew (DNS only).

## Customization
- Want separate certs per hostname? Run `certbot certonly` three times and update each `server` block to its own `/live/<name>/` path.
- Need queue workers (horizon) or schedules? Add containers invoking `php artisan queue:work` and `schedule:run` under each app.
- Need sidecar Nginx per app? Replace fastcgi strategy with per-app Nginx and have the front door proxy to them by host header.
