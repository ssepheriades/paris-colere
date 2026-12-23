# Client (`client/`)

Complément de [`../AGENTS.md`](../AGENTS.md), source unique pour la stack, les commandes, le proxy Vite et le déploiement. En cas de conflit, la racine prévaut.

## Spécifique client

- npm uniquement. TypeScript. Alias `@` → `src/`.
- Dev : `make client` à la racine, ou `npm run dev -- --port 5173`. Le proxy Vite envoie `/api` et `/uploads` vers `http://127.0.0.1:8000`.
- Appels API en URLs relatives (`/api/...`), `Accept: application/ld+json`.
- Pages : `src/pages/`. État : stores Pinia dans `src/stores/`. Routes : `src/router/index.ts`.
- Qualité : `npm run lint` (Node 22), `npm run type-check`, `npm test`, `npm run build`.
