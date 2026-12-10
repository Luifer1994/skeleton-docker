# Skeleton

Tres repos para clonar y empezar una app nueva con la misma arquitectura de Blyfast:

- [skeleton-api](https://github.com/Luifer1994/skeleton-api) — Laravel, PostgreSQL, un negocio = una base, JWT y permisos.
- [skeleton-app](https://github.com/Luifer1994/skeleton-app) — Vue 3, PrimeVue, TanStack Query, Zod y Capacitor.
- este repo levanta Postgres, la API y la app.

## Arranque

```bash
git clone https://github.com/Luifer1994/skeleton-docker.git
cd skeleton-docker
git clone https://github.com/Luifer1994/skeleton-api.git
git clone https://github.com/Luifer1994/skeleton-app.git
cp .env.example .env
docker compose up -d --build
```

- API: http://localhost:8000
- App: http://localhost:3002

El primer arranque migra y siembra dos accesos (contraseña `password`):

| Correo | Dónde entra |
|---|---|
| `demo@skeleton.test` | Negocio Demo, con usuarios y roles |
| `admin@skeleton.test` | Panel central, sin negocio |

No hay registro público. Otro negocio: `php artisan tenant:create "Nombre" correo@dominio.com clave`.

## Qué trae y qué no

Trae el esqueleto: módulos, un `execute()` por service, login, permisos y la capa móvil (safe area, splash, status bar, botón atrás, archivos, live update apagado hasta poner `VITE_CAPAWESOME_APP_ID`).

No trae producto: sedes, planes, mapas, facturación. Un módulo nuevo es una carpeta en `app/Http/Modules` y otra en `src/modules`, con su archivo de rutas.

Reglas, las mismas de Blyfast: [docs/ARQUITECTURA_BACKEND.md](docs/ARQUITECTURA_BACKEND.md) y [docs/ARQUITECTURA_FRONTEND.md](docs/ARQUITECTURA_FRONTEND.md). Se comprueban solas:

- App: `npm run lint:arch`. El dev server muestra el error en pantalla y el build falla.
- API: `docker exec skeleton_api php vendor/bin/phpunit --testsuite=Architecture`.
