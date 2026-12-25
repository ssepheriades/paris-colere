# Instructions agents — Fluctuat Mergitur

Source unique de vérité pour Grok Build / Cursor, Claude Code, Gemini CLI et Codex. Les fichiers `api/AGENTS.md` et `client/AGENTS.md` ne font que préciser le sous-projet. En cas de doute, ce fichier et le code du dépôt priment.

Ne jamais committer de secret, mot de passe, jeton ou contenu de `.env.local` / `deploy/.env`.

## Monorepo

| Chemin | Rôle |
|--------|------|
| `api/` | Symfony 8.1 + API Platform + EasyAdmin + Doctrine ORM, PostgreSQL |
| `client/` | SPA Vue 3 + Vuetify + Pinia + Vue Router + TypeScript, build Vite |
| `Dockerfile` | Image Coolify : build Vue + FrankenPHP, HTTP `:8080` |
| `Caddyfile` | Routage prod Coolify (API vs SPA) |
| `Makefile` | Cibles de dev local |
| `DEPLOY_COOLIFY.md` | Déploiement Coolify (application Dockerfile unique) |
| `deploy/` | Variante VPS (nginx ou FrankenPHP Compose), voir `deploy/README.md` |
| `api/Dockerfile`, `api/compose.yaml` | Stack Docker locale API + Postgres (`make docker`) |

Pas de `.ddev/`. Pas de `package.json` applicatif à la racine (`package-lock.json` racine est vide).

## Stack (lue dans le dépôt)

Versions **contraintes** : `api/composer.json`, `client/package.json`. Versions **résolues** : lockfiles.

**API** (`api/composer.json` / `api/composer.lock`)

- PHP `>=8.4` ; image Coolify `dunglas/frankenphp:1.14.2-php8.4-bookworm`
- Symfony `8.1.*` (lock : `symfony/framework-bundle` `v8.1.8`)
- API Platform `^5.0` (lock : `api-platform/symfony` et `api-platform/doctrine-orm` `v5.0.1`)
- EasyAdmin `^5.6` (lock : `v5.6.1`)
- Doctrine ORM `^3.7` (lock : `3.7.2`), Doctrine Bundle `3.3.2`, Migrations Bundle `4.0.1`
- Nelmio CORS `2.6.1`
- PHPUnit `^13.3` (lock : `13.3.6`)
- PostgreSQL 17 (`serverVersion=17`)

**Client** (`client/package.json` / `client/package-lock.json`)

- Vue `^3.5.30` (lock : `3.5.43`)
- Vuetify `^4.0.2` (lock : `4.2.3`)
- Pinia `^3.0.4` (lock : `3.0.4`)
- Vue Router `^5.0.3` (lock : `5.3.1`)
- Vite `^8.0.0` (lock : `8.3.2`), TypeScript `~5.9.3`, vue-tsc lock `3.3.11`
- ESLint `^9.39.4` (lock : `9.39.5`), `eslint-config-vuetify`
- Image de build Coolify : `node:22-bookworm-slim`

Prérequis locaux documentés dans `README.md` : PHP 8.4, Composer, Symfony CLI, Node.js 20+ (npm), Node.js 22 pour `npm run lint`, PostgreSQL 17.

`api/Dockerfile` (Compose local uniquement) part de `dunglas/frankenphp:1-php8.5`. L’image de production Coolify est le `Dockerfile` racine en PHP 8.4.

## Dev local

Cluster Postgres du dépôt : `.data/postgres` (gitignoré), `127.0.0.1:5432`. Le cluster Debian système sur le port 5433 n’est pas utilisé.

```bash
cp api/.env.local.example api/.env.local   # puis renseigner les secrets, fichier gitignoré
cd api && composer install
cd client && npm ci

make db        # démarre Postgres, migrations, fixtures --append
make serve     # API : cd api && symfony serve --port=8000 --no-tls
make client    # SPA : cd client && npm run dev -- --port 5173
```

- Client : http://127.0.0.1:5173
- API : http://127.0.0.1:8000/api
- Docs API Platform : http://127.0.0.1:8000/api/docs (compte admin, formulaire)
- EasyAdmin : http://127.0.0.1:8000/admin

Vite proxy `/api` et `/uploads` vers `http://127.0.0.1:8000` (`client/vite.config.mts`). Le client appelle l’API en URLs relatives (`/api/...`).

Ne pas utiliser `symfony serve -d` : le Makefile lance `symfony serve --port=8000 --no-tls` au premier plan.

Docker Compose local (quand Docker est disponible) :

```bash
make docker    # cd api && docker compose up --wait
```

Postgres Compose est publié sur le port hôte **5434**. L’API Docker écoute en HTTPS sur 443. Ce n’est pas le flux Coolify.

## Commandes utiles

Depuis la racine sauf mention contraire.

| Action | Commande |
|--------|----------|
| Migrations | `make dmm` ou `cd api && php bin/console doctrine:migrations:migrate` |
| Cache | `make cc` |
| Tests API | `make test` (`doctrine:migrations:migrate --env=test` puis `php bin/phpunit` dans `api/`) |
| Tests client | `cd client && npm test` |
| Lint client | `cd client && npm run lint` (Node 22) ; correction : `npm run lint:fix` |
| Types client | `cd client && npm run type-check` |
| Build client | `make yb` ou `cd client && npm run build` |
| Lint Symfony | `cd api && php bin/console lint:container` ; `lint:twig templates` ; `lint:yaml config` |
| Admin | `cd api && php bin/console app:create-admin` |
| Console | `cd api && php bin/console …` (ou `symfony console` si la CLI est là) |

Il n’y a pas de php-cs-fixer ni de PHPStan configurés dans ce projet. Les changements de schéma passent par les migrations Doctrine (`api/migrations/`), jamais par `doctrine:schema:update`.

`make test` ne lance que PHPUnit côté API. Lancer aussi `npm test`, `npm run lint` et `npm run type-check` dans `client/` si le front change.

## Architecture

- Ressources API Platform déclarées sur les entités (`api/src/Entity/`), opérations Get/GetCollection publiques, écritures `ApiAccess::WRITE` (`ROLE_API`).
- Format : `application/ld+json` ; `PATCH` en `application/merge-patch+json`. Détail des ressources : `README.md`.
- `GET /api` anonyme. `POST`/`PUT`/`PATCH`/`DELETE` de contenu : `Authorization: Bearer` via `API_TOKEN` (`App\Security\ApiTokenHandler`). Jeton vide = aucune authentification Bearer. `POST /api/contacts` reste public (limite 5/heure/IP).
- `/admin` et `/api/docs` : formulaire de connexion (`ROLE_ADMIN`), hors jeton API.
- Fiches `isVisible: false` masquées sans jeton (`VisibleOnlyExtension`).
- Photos, logos, illustrations : fichiers sous `api/public/uploads/{photos,logos,illustrations}`, exposés en `/uploads/...`. Saisie via EasyAdmin, pas via l’API d’écriture.
- Front : pages dans `client/src/pages/`, stores Pinia dans `client/src/stores/`, routes manuelles dans `client/src/router/index.ts` (`/`, `/people`, `/people/:id`, `/affaires`, `/affaires/:id`, `/promesses`).

### Routage production (Coolify)

`Caddyfile` racine, FrankenPHP, HTTP `:8080`, `auto_https off` (Traefik termine TLS).

- Backend Symfony (`root /app/public`) : `/api*`, `/admin*`, `/login*`, `/logout*`, `/bundles*`, `/uploads*`
- Tout le reste : SPA Vue (`/app/client-dist`, `try_files` → `index.html`)

Volume persistant Coolify : `/app/public/uploads`. Domaine : `fluctuatmergitur.fr`. Port application : `8080`. Health check : `GET /` sur 8080.

Build pack Coolify : **Dockerfile** à la racine, pas Compose. Variables : noms seulement dans `DEPLOY_COOLIFY.md` (`APP_SECRET`, `DATABASE_URL`, `DEFAULT_URI`, `CORS_ALLOW_ORIGIN`, `API_TOKEN`, `ADMIN_EMAIL`, `ADMIN_PASSWORD`, `SYMFONY_TRUSTED_PROXIES`). Après déploiement : migrations puis `app:create-admin` si besoin.

`api/frankenphp/Caddyfile` sert la stack Compose locale (API seule). `api/frankenphp/Caddyfile.prod` sert la variante VPS `deploy/`. Ne pas les confondre avec le `Caddyfile` racine Coolify.

## Conventions

- Lire le code et les lockfiles avant d’ajouter une dépendance ou une commande.
- API : attributs PHP, autowiring, contrôleurs EasyAdmin minces, makers avec `--no-interaction`. Nouveaux paquets Symfony via `composer require` dans `api/`.
- Client : TypeScript, npm, style Vuetify existant, alias `@` → `client/src`.
- `.env` versionné = défauts uniquement. Secrets : `api/.env.local` (dev) ou variables Coolify / `deploy/.env` (prod).
- En cas d’échec API : `api/var/log/dev.log` et le profiler `/_profiler` en dev.
