# Deploy on Coolify

Single native Coolify Application. Build pack: **Dockerfile**. Do not use Docker Compose.

The root `Dockerfile` builds the Vue client and the Symfony API into one FrankenPHP image. Coolify’s Traefik proxy terminates TLS.

## Coolify settings

| Setting | Value |
|---------|--------|
| Build pack | Dockerfile |
| Dockerfile location | `/Dockerfile` (repository root) |
| Port | `8080` |
| Health check | HTTP `GET /` on port `8080` |
| Persistent volume | `/app/public/uploads` |

`SERVER_NAME=:8080` and `auto_https off` are set in the image. Point the Coolify domain at this application; Traefik handles HTTPS.

## Required environment variables

Set these on the Coolify application (names only; generate real values yourself):

- `APP_SECRET`
- `DATABASE_URL` — PostgreSQL URL for a Coolify Postgres resource, for example `postgresql://USER:PASSWORD@HOST:5432/DB?serverVersion=17&charset=utf8`
- `DEFAULT_URI` — public site URL, for example `https://fluctuatmergitur.fr`
- `CORS_ALLOW_ORIGIN` — allowed origin regex, for example `^https://fluctuatmergitur\.fr$`
- `API_TOKEN` — Bearer token for `/api` writes; leave empty to disable token writes
- `ADMIN_EMAIL` / `ADMIN_PASSWORD` — used by `app:create-admin`
- `SYMFONY_TRUSTED_PROXIES` — set to `REMOTE_ADDR` behind Coolify Traefik (image default)

`APP_ENV=prod` and `APP_DEBUG=0` are already set in the image.

## After deploy

Run once the container is healthy:

```bash
php bin/console doctrine:migrations:migrate --no-interaction
```

Create the EasyAdmin account if needed:

```bash
php bin/console app:create-admin --no-interaction
```

The SPA is served at `/`. The API is at `/api`, EasyAdmin at `/admin`. Uploaded photos, logos, and illustrations live under `/uploads` and persist on the volume mounted at `/app/public/uploads`.
