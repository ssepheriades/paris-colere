#!/bin/sh
set -eu

cd /app

mkdir -p \
	public/uploads/photos \
	public/uploads/logos \
	public/uploads/illustrations \
	var/cache \
	var/log \
	var/sessions \
	var/share \
	/data/caddy \
	/config/caddy

if [ "$(id -u)" = "0" ]; then
	chown -R www-data:www-data public/uploads var /data /config
fi

# Warm the prod cache with runtime env vars. Secrets are never baked into the image.
# Skip for unrelated commands such as `php -v`.
case "${1:-}" in
	frankenphp|php|bin/console)
		if [ -n "${APP_SECRET:-}" ]; then
			php bin/console cache:warmup --env=prod --no-debug --no-interaction
			if [ "$(id -u)" = "0" ]; then
				chown -R www-data:www-data var
			fi
		else
			echo "APP_SECRET is empty; skipping Symfony cache warmup." >&2
		fi
		;;
esac

if [ "$(id -u)" = "0" ]; then
	exec setpriv --reuid=www-data --regid=www-data --init-groups -- docker-php-entrypoint "$@"
fi

exec docker-php-entrypoint "$@"
