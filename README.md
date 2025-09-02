# deploy-multisite

Multi-site Docker Compose stack:

- **FastAPI** on `https://mouadh.tech` and `https://www.mouadh.tech`
- **Laravel 12** on `https://school.mouadh.tech` and `https://research.mouadh.tech`
- **Postgres 16 + Redis 7** per Laravel app (isolation)
- **Single SAN Let's Encrypt cert** (webroot, HTTP-01)
- **Nginx** reverse proxy with envsubst templates (no external certbot configs)

## DNS prerequisites

- `A @` → your server IPv4
- `CNAME www` → `mouadh.tech`
- `A school` → server IPv4
- `A research` → server IPv4
- Disable AAAA unless your host actually serves IPv6.
- If behind a CDN/proxy, set **DNS-only** during issuance; re-enable proxy after.

## One-time setup

```bash
chmod +x setup.sh renew.sh
./setup.sh
```

`setup.sh`:
1. Boots nginx with **phase 1** (port 80 only) and issues a single SAN cert for:
   - `mouadh.tech`, `www.mouadh.tech`, `school.mouadh.tech`, `research.mouadh.tech`
2. Switches to **phase 2** (HTTPS reverse proxy).
3. Brings up DB/Redis/PHP/FastAPI.
4. Bootstraps Laravel 12 in `./school` and `./research` if empty:
   - `composer create-project`, `php artisan key:generate`, `storage:link`
   - Sets `APP_URL`, Postgres/Redis in `.env`
   - Fixes permissions on `storage` and `bootstrap/cache`

## Renew (cron monthly)

```bash
./renew.sh
```

Example cron (root): `0 3 * * 1 /path/to/deploy-multisite/renew.sh >> /var/log/certbot-renew.log 2>&1`

## Useful commands

```bash
# Validate nginx config
docker compose exec -T nginx nginx -t

# Tail nginx logs
docker compose logs -f nginx

# Check FastAPI health
curl -I http://127.0.0.1/health
curl -I https://mouadh.tech/health

# Laravel quick checks (within containers)
docker compose exec -T school-php php artisan --version
docker compose exec -T research-php php artisan --version
```

> Notes:
> - We inline minimal TLS (no `options-ssl-nginx.conf` or `ssl-dhparams.pem` required).
> - `php-fpm` for each app listens on **9000** internally (distinct containers, no host binding).
> - Nginx templates are rendered by envsubst at container start; switching phase simply swaps the template file then restarts nginx.
