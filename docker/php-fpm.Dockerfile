FROM php:8.3-fpm-alpine

ARG APP_DIR
ENV APP_DIR=${APP_DIR}

# Base packages + build deps
RUN set -eux; \
    apk add --no-cache \
      bash git curl zip unzip icu-libs libzip libpq oniguruma shadow \
      icu-dev postgresql-dev libzip-dev $PHPIZE_DEPS; \
    docker-php-ext-configure intl; \
    docker-php-ext-install -j$(nproc) intl pdo_pgsql bcmath opcache zip; \
    pecl install redis && docker-php-ext-enable redis; \
    # Opcache recommended baseline
    { \
      echo "opcache.enable=1"; \
      echo "opcache.enable_cli=1"; \
      echo "opcache.validate_timestamps=0"; \
      echo "opcache.jit=1255"; \
      echo "opcache.jit_buffer_size=128M"; \
    } > /usr/local/etc/php/conf.d/opcache.ini; \
    # Cleanup build deps
    apk del --no-network icu-dev $PHPIZE_DEPS

# Composer
COPY --from=composer:2 /usr/bin/composer /usr/bin/composer

# Workdir per app
WORKDIR /var/www/${APP_DIR}

EXPOSE 9000

# Ensure www-data has sane UID/GID for mounted volumes
RUN usermod -u 82 www-data || true && groupmod -g 82 www-data || true
