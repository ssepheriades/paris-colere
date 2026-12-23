# syntax=docker/dockerfile:1

# Production image for Coolify (build pack: Dockerfile).
# Serves the Vue SPA and the Symfony API from one FrankenPHP process on HTTP :8080.
# Traefik on Coolify terminates TLS; this container does not enable automatic HTTPS.

FROM node:22-bookworm-slim AS frontend

WORKDIR /client

COPY client/package.json client/package-lock.json ./
RUN --mount=type=cache,target=/root/.npm \
	npm ci

COPY client/ ./
RUN npm run build


FROM dunglas/frankenphp:1.14.2-php8.4-bookworm AS app

SHELL ["/bin/bash", "-euxo", "pipefail", "-c"]

WORKDIR /app

ENV APP_ENV=prod \
	APP_DEBUG=0 \
	COMPOSER_ALLOW_SUPERUSER=1 \
	SERVER_NAME=:8080 \
	SERVER_ROOT=/app/public \
	CADDY_GLOBAL_OPTIONS="auto_https off" \
	SYMFONY_TRUSTED_PROXIES=REMOTE_ADDR

RUN <<-EOF
	apt-get update
	apt-get install -y --no-install-recommends \
		file \
		util-linux
	install-php-extensions \
		@composer \
		apcu \
		gd \
		imagick \
		intl \
		opcache \
		pdo_pgsql \
		zip
	cp "$PHP_INI_DIR/php.ini-production" "$PHP_INI_DIR/php.ini"
	rm -rf /var/lib/apt/lists/*
EOF

COPY docker/php-prod.ini $PHP_INI_DIR/conf.d/zz-app-prod.ini

# Install PHP dependencies first so source edits do not bust the Composer layer.
COPY api/composer.json api/composer.lock api/symfony.lock ./
RUN composer install \
	--no-dev \
	--prefer-dist \
	--no-interaction \
	--no-progress \
	--no-scripts \
	--no-autoloader \
	--optimize-autoloader

COPY api/ ./
COPY --from=frontend /client/dist /app/client-dist
COPY Caddyfile /etc/frankenphp/Caddyfile
COPY --chmod=755 docker-entrypoint.sh /usr/local/bin/docker-entrypoint

# Build-time optimizations only. APP_SECRET is a throwaway value and is not stored as image ENV.
RUN <<-EOF
	mkdir -p var/cache var/log var/sessions var/share \
		public/uploads/photos public/uploads/logos public/uploads/illustrations \
		/data/caddy /config/caddy
	composer dump-autoload --classmap-authoritative --no-dev
	composer dump-env prod
	APP_SECRET=build-time-only composer run-script --no-dev post-install-cmd
	APP_SECRET=build-time-only php bin/console cache:warmup --env=prod --no-debug --no-interaction
	chmod +x bin/console
	chown -R www-data:www-data var public/uploads /data /config
	chmod -R ug+rwX var public/uploads
EOF

EXPOSE 8080

HEALTHCHECK --interval=30s --timeout=5s --start-period=40s --retries=3 \
	CMD php -r 'exit(false === @file_get_contents("http://127.0.0.1:8080/", context: stream_context_create(["http" => ["timeout" => 4]])) ? 1 : 0);'

ENTRYPOINT ["docker-entrypoint"]
CMD ["frankenphp", "run", "--config", "/etc/frankenphp/Caddyfile"]
