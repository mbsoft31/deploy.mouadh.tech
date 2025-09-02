#!/usr/bin/env bash
set -euo pipefail
cd "$(dirname "$0")"

# Renew the single SAN certificate via webroot
docker compose run --rm certbot renew --webroot -w /var/www/certbot --quiet

# Reload Nginx if running
if docker compose ps --status=running | grep -q nginx; then
  docker compose exec -T nginx nginx -s reload || true
fi
