#!/usr/bin/env bash
set -e
cd /var/www/html

mkdir -p storage/logs storage/framework/cache storage/framework/sessions storage/framework/views
chmod -R 777 storage bootstrap/cache || true

if [ ! -f .env ]; then
  cp .env.example .env
fi

if [ ! -d vendor ]; then
  composer install --no-interaction
fi

php artisan key:generate --force --ansi || true
grep -q '^JWT_SECRET=.\+' .env || php artisan jwt:secret --force --ansi

# Postgres del compose a veces arranca un segundo después que PHP.
for _ in 1 2 3 4 5 6 7 8 9 10; do
  if php artisan migrate --force --ansi; then
    php artisan db:seed --force --ansi
    break
  fi
  sleep 2
done

exec php-fpm
