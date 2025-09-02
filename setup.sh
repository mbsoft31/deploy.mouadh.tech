#!/usr/bin/env bash
set -euo pipefail

if ! command -v docker >/dev/null || ! command -v docker compose >/dev/null; then
  echo "Docker and Docker Compose v2 are required."
  exit 1
fi

if [ ! -f .env ]; then
  echo ".env not found. Aborting."
  exit 1
fi

source .env

# Phase 1
cp nginx/nginx.phase1.conf nginx/nginx.conf
docker compose build app
docker compose up -d nginx

echo ">> Ensure DNS A/AAAA records for ${DOMAIN}, www.${DOMAIN}, school.${DOMAIN}, research.${DOMAIN} point to this server."
echo ">> If using Cloudflare, proxy must be disabled (DNS only) during issuance."

# Build SAN list: apex + www + each subdomain
domains=(-d "$DOMAIN" -d "www.$DOMAIN")
for sub in $SUBDOMAINS; do
  domains+=(-d "${sub}.${DOMAIN}")
done

# Issue ONE certificate including all names
docker compose run --rm certbot certonly --webroot -w /var/www/certbot       --email "${LETSENCRYPT_EMAIL}" --agree-tos --no-eff-email "${domains[@]}"

docker compose down

# Phase 2
cp nginx/nginx.phase2.conf nginx/nginx.conf
docker compose up -d --build

echo "Done. Check:"
echo "  https://${DOMAIN}"
for sub in $SUBDOMAINS; do
  echo "  https://${sub}.${DOMAIN}"
done
