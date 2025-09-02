FROM php:8.3-fpm-alpine

# Install system deps & PHP extensions needed by Laravel + pgsql + redis
RUN apk add --no-cache git bash libpq-dev icu-dev oniguruma-dev zlib-dev libzip-dev         && docker-php-ext-install intl mbstring opcache zip         && docker-php-ext-configure pdo_pgsql         && docker-php-ext-install pdo pdo_pgsql

# Install Composer
COPY --from=composer:2 /usr/bin/composer /usr/bin/composer

WORKDIR /var/www/research

# Opcache recommended settings
RUN {         echo 'opcache.enable=1';         echo 'opcache.enable_cli=1';         echo 'opcache.jit_buffer_size=128M';         echo 'opcache.jit=1255';       } > /usr/local/etc/php/conf.d/opcache-recommended.ini

# php-fpm tuning (optional)
RUN {         echo '[global]';         echo 'daemonize = no';         echo '[www]';         echo 'pm = dynamic';         echo 'pm.max_children = 20';         echo 'pm.start_servers = 4';         echo 'pm.min_spare_servers = 4';         echo 'pm.max_spare_servers = 8';       } > /usr/local/etc/php-fpm.d/zz-docker.conf

# Entrypoint: install deps if vendor missing, optimize, then run php-fpm
COPY docker-entrypoint.sh /usr/local/bin/docker-entrypoint.sh
RUN chmod +x /usr/local/bin/docker-entrypoint.sh
ENTRYPOINT ["docker-entrypoint.sh"]
CMD ["php-fpm", "-F"]
