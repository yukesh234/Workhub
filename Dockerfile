# ---- Stage 1: PHP dependencies ----
FROM composer:2 AS vendor
WORKDIR /app
COPY composer.json ./
RUN composer install --no-dev --optimize-autoloader --no-interaction --no-progress --ignore-platform-reqs

# ---- Stage 2: runtime ----
FROM php:8.3-apache

RUN apt-get update \
 && apt-get install -y --no-install-recommends libpq-dev \
 && docker-php-ext-install pdo_pgsql pgsql \
 && a2enmod rewrite headers \
 && rm -rf /var/lib/apt/lists/*

# Production PHP settings
RUN cp "$PHP_INI_DIR/php.ini-production" "$PHP_INI_DIR/php.ini"
COPY docker/php.ini "$PHP_INI_DIR/conf.d/zz-workhub.ini"

COPY docker/apache.conf /etc/apache2/sites-available/000-default.conf

WORKDIR /var/www/html
COPY . .
COPY --from=vendor /app/vendor ./vendor

# The code requires 'src/Utils/...' and 'config/cloudinary.php', but the files on disk are
# 'src/utils' and 'config/Cloudinary.php'. Windows doesn't care; Linux does.
# Better long-term fix: rename them in git (see README). These links make the image work today.
RUN ln -s utils src/Utils \
 && ln -s Cloudinary.php config/cloudinary.php

COPY docker/bootstrap.php /usr/local/bin/bootstrap.php
COPY docker/entrypoint.sh /usr/local/bin/entrypoint.sh
RUN chmod +x /usr/local/bin/entrypoint.sh \
 && chown -R www-data:www-data /var/www/html

EXPOSE 80
ENTRYPOINT ["entrypoint.sh"]
CMD ["apache2-foreground"]