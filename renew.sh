#!/usr/bin/env bash
set -euo pipefail

if docker compose version >/dev/null 2>&1; then
  DC="docker compose"
elif docker-compose version >/dev/null 2>&1; then
  DC="docker-compose"
else
  echo "Docker Compose not found." >&2
  exit 1
fi

# Renew via webroot
$DC run --rm certbot renew --webroot -w /var/www/certbot

# Reload nginx to pick up renewed certs
$DC exec -T nginx nginx -s reload

echo "Renewal done."
