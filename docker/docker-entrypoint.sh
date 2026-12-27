#!/bin/sh
set -eu
cd /var/www

if [ -f composer.json ] && [ ! -f vendor/autoload.php ]; then
    composer install --no-interaction --prefer-dist
fi

for path in vendor plugins templates cache logs; do
    if [ -e "$path" ]; then
        chmod -R a+rwX "$path"
    fi
done

# In rootless Podman mappt www-data (UID 33) naar een andere host-UID dan de
# eigenaar van de gemountte bestanden. Zorg dat cache en logs schrijfbaar zijn.
for dir in cache logs; do
    if [ -d "$dir" ]; then
        chmod 777 "$dir"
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
