# API (`api/`)

Complément de [`../AGENTS.md`](../AGENTS.md), source unique pour la stack, les commandes, le routage et le déploiement. En cas de conflit, la racine prévaut.

## Spécifique API

- Travailler depuis `api/` pour Composer, `bin/console` et PHPUnit.
- Dev local : `make serve` à la racine (`symfony serve --port=8000 --no-tls`). Ne pas lancer `symfony serve -d`.
- Ressources API Platform sur les entités ; EasyAdmin dans `src/Controller/Admin/`.
- Écritures `/api` : jeton `API_TOKEN` (`ROLE_API`). `/admin` et `/api/docs` : formulaire, `ROLE_ADMIN`.
- Schéma : migrations dans `migrations/` uniquement.
- Secrets : `.env.local` (gitignoré), jamais dans un fichier versionné.
- Tests : `php bin/phpunit` (ou `make test` à la racine). Une fonctionnalité API se vérifie par une requête HTTP ou un appel de service, pas seulement par l’absence d’exception.
- Découverte : `php bin/console about`, `debug:router`, `debug:container`, `lint:container`.
