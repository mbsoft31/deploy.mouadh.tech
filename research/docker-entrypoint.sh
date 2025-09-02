#!/usr/bin/env sh
set -e

# Detect app path from working dir (school or research)
APP_DIR="$(pwd)"
echo "Starting PHP-FPM in $APP_DIR"

if [ ! -f "$APP_DIR/composer.json" ]; then
  echo "composer.json not found in $APP_DIR"
  echo "Place your Laravel app here or run: composer create-project laravel/laravel:^12.x ."
fi

if [ -f "$APP_DIR/composer.json" ] && [ ! -d "$APP_DIR/vendor" ]; then
  echo "Installing Composer dependencies..."
  composer install --no-dev --prefer-dist --no-interaction --optimize-autoloader || true
fi

if [ -f "$APP_DIR/artisan" ]; then
  echo "Optimizing Laravel cache..."
  php artisan key:generate --force || true
  php artisan config:cache || true
  php artisan route:cache || true
  php artisan view:cache || true
  # Run migrations only if DB is reachable (optional, suppress failures)
  php -r 'exit((@fsockopen(getenv("DB_HOST"), getenv("DB_PORT")))?0:1);'         && php artisan migrate --force || true
fi

exec "$@"
