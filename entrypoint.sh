#!/bin/sh
set -e
cd /var/www/html

mkdir -p /config/database /config/storage-public

[ -f /config/.env ] || cp .env.example /config/.env
sed -i 's/^APP_ENV=.*/APP_ENV=production/; s/^APP_DEBUG=.*/APP_DEBUG=false/' /config/.env
ln -sf /config/.env .env
[ -f /config/database/app.sqlite ] || touch /config/database/app.sqlite
ln -sf /config/database/app.sqlite database/app.sqlite

if [ -z "$(ls -A /config/storage-public)" ]; then
  cp -r /opt/storage-public-default/. /config/storage-public/
fi
rm -rf storage/app/public
ln -s /config/storage-public storage/app/public
[ -e public/storage ] || php artisan storage:link || true

grep -q '^APP_KEY=.\+' /config/.env || php artisan key:generate --force --no-interaction
php artisan migrate --force --no-interaction

mkdir -p app/SupportedApps
chown -R www-data:www-data /config storage bootstrap/cache app
exec "$@"
