#!/bin/sh
set -eu
cd /var/www

if [ -f composer.json ] && [ ! -f vendor/autoload.php ]; then
    composer install --no-interaction --prefer-dist
fi

for path in vendor plugins templates cache/composer logs; do
    if [ -e "$path" ]; then
        chmod -R a+rwX "$path"
    fi
done

for file in composer.json composer.lock; do
    if [ -e "$file" ]; then
        chmod a+rw "$file"
    fi
done

git config --system --add safe.directory /var/www
git config --system --add safe.directory /var/ivy-cultivate
git config --system --add safe.directory /var/ivy-roots

exec "$@"
