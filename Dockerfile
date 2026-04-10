# Stage 1: The "builder" stage - installs dependencies
FROM php:8.2-alpine as builder

# Install system dependencies and required PHP extensions
RUN apk add --no-cache $PHPIZE_DEPS postgresql-dev \
    && docker-php-ext-install pdo pdo_pgsql pcntl

# Get the latest version of Composer
COPY --from=composer:latest /usr/bin/composer /usr/bin/composer
WORKDIR /app
COPY . .

# Install dependencies WITHOUT running scripts (this is important!)
RUN composer install --no-dev --no-interaction --optimize-autoloader --no-scripts

RUN chown -R www-data:www-data /var/www/html \
    && chmod -R 775 storage bootstrap/cache

# -----------------------------------------------------------------------------

# Stage 2: The "final" stage - creates the lean production image
FROM php:8.2-fpm-alpine
WORKDIR /var/www/html

# Install PostgreSQL driver and clean up build dependencies
RUN apk add --no-cache postgresql-libs nodejs npm \
    && apk add --no-cache --virtual .build-deps $PHPIZE_DEPS postgresql-dev \
    && docker-php-ext-install pdo pdo_pgsql \
    && apk del .build-deps

COPY --from=composer:latest /usr/bin/composer /usr/bin/composer

# Copy application code and vendor files from the builder stage
COPY --from=builder /app .

# Set correct file permissions for Laravel
RUN chown -R www-data:www-data storage bootstrap/cache
EXPOSE 9000