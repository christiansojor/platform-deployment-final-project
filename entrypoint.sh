#!/bin/sh
set -e

cd /var/www/html

echo "Waiting for database connection..."
attempts=0
max_attempts=30
until php bin/console dbal:run-sql "SELECT 1" --env="${APP_ENV:-prod}" > /dev/null 2>&1; do
    attempts=$((attempts + 1))
    if [ "$attempts" -ge "$max_attempts" ]; then
        echo "Database is not reachable after ${max_attempts} attempts."
        exit 1
    fi
    echo "  retry ${attempts}/${max_attempts}..."
    sleep 2
done
echo "Database is ready."

echo "Running migrations..."
php bin/console doctrine:migrations:migrate --no-interaction --env="${APP_ENV:-prod}"

if [ "${APP_ENV:-prod}" = "prod" ]; then
    echo "Warming up production cache..."
    php bin/console cache:clear --env=prod --no-warmup
    php bin/console cache:warmup --env=prod
fi

echo "Starting application process..."
exec docker-php-entrypoint "$@"
