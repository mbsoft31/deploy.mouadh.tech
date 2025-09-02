#!/usr/bin/env bash
set -euo pipefail

# Detect docker compose vs docker-compose
if docker compose version >/dev/null 2>&1; then
  DC="docker compose"
elif docker-compose version >/dev/null 2>&1; then
  DC="docker-compose"
else
  echo "Docker Compose not found. Please install Docker Desktop or docker-compose." >&2
  exit 1
fi

# Load env
set -a
source ./.env
set +a

mkdir -p ./data/certbot/www ./data/letsencrypt ./nginx/templates

# Phase 1: port 80 only, ACME webroot
cp -f ./nginx/templates/phase1.conf.template ./nginx/templates/site.conf.template

# Start only nginx (serving ACME path)
$DC up -d nginx

# Build domain list for SAN cert
DOMAINS=(-d "$DOMAIN" -d "www.$DOMAIN")
for sub in $SUBDOMAINS; do
  DOMAINS+=(-d "${sub}.${DOMAIN}")
done

# Issue cert only if not present
if [ ! -f "./data/letsencrypt/live/${DOMAIN}/fullchain.pem" ]; then
  echo "Requesting Let's Encrypt certificate for: ${DOMAINS[*]}"
  $DC run --rm certbot certonly \
    --webroot -w /var/www/certbot \
    --email "$LETSENCRYPT_EMAIL" --agree-tos --no-eff-email \
    "${DOMAINS[@]}"
else
  echo "Existing certificate found at ./data/letsencrypt/live/${DOMAIN}/fullchain.pem — skipping issuance."
fi

# Phase 2: full HTTPS proxying
cp -f ./nginx/templates/phase2.conf.template ./nginx/templates/site.conf.template
$DC up -d --build

# Bring up the rest (DBs, Redis, PHP-FPMs, FastAPI)
$DC up -d

# Initialize Laravel apps if empty
init_laravel () {
  local service="$1"
  local appdir="$2"
  local fqdn="$3"
  local db_host="$4"
  local db_name="$5"
  local db_user="$6"
  local db_pass="$7"
  local redis_host="$8"

  echo "Initializing Laravel (${service}) for ${fqdn} ..."
  $DC exec -T "$service" sh -lc '
    set -e
    if [ ! -f artisan ]; then
      echo "Creating Laravel 12 skeleton in /var/www/'"$appdir"' ..."
      composer create-project laravel/laravel:^12.x .
    fi

    # Ensure .env exists
    if [ ! -f .env ]; then
      cp .env.example .env
    fi

    # Update environment
    sed -i "s|^APP_URL=.*|APP_URL=https://'"$fqdn"'|g" .env || true
    sed -i "s|^DB_CONNECTION=.*|DB_CONNECTION=pgsql|g" .env || true
    sed -i "s|^DB_HOST=.*|DB_HOST='"$db_host"'|g" .env || true
    sed -i "s|^DB_PORT=.*|DB_PORT=5432|g" .env || true
    sed -i "s|^DB_DATABASE=.*|DB_DATABASE='"$db_name"'|g" .env || true
    sed -i "s|^DB_USERNAME=.*|DB_USERNAME='"$db_user"'|g" .env || true
    sed -i "s|^DB_PASSWORD=.*|DB_PASSWORD='"$db_pass"'|g" .env || true
    if grep -q "^REDIS_HOST=" .env; then
      sed -i "s|^REDIS_HOST=.*|REDIS_HOST='"$redis_host"'|g" .env
    else
      echo "REDIS_HOST='"$redis_host"'" >> .env
    fi

    php artisan key:generate --force || true
    php artisan storage:link || true

    chown -R www-data:www-data storage bootstrap/cache
    chmod -R ug+rw storage bootstrap/cache
  '
}

init_laravel "school-php" "school"   "school.${DOMAIN}"   "postgres-school"   "${SCHOOL_DB_DATABASE}"   "${SCHOOL_DB_USERNAME}"   "${SCHOOL_DB_PASSWORD}"   "redis-school"
init_laravel "research-php" "research" "research.${DOMAIN}" "postgres-research" "${RESEARCH_DB_DATABASE}" "${RESEARCH_DB_USERNAME}" "${RESEARCH_DB_PASSWORD}" "redis-research"

echo "Setup complete."
