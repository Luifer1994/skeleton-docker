# Arquitectura backend

Reglas del esqueleto. Un caso de uso nuevo las cumple todas. La referencia es Blyfast: un módulo por dominio, un service por caso de uso, el controller no decide nada.

## 1. Dónde vive el código

```
app/Http/Bases/          BaseService, BaseController, BaseRepository, BaseFormRequest, BaseModel
app/Http/Modules/{Modulo}/
  Controllers/
  Services/              un archivo por caso de uso
  Repositories/          el único lugar con consultas
  Requests/
  Models/
  Resources/
app/Support/Result.php
routes/api/{Modulo}/     se cargan solas bajo /api y otra vez bajo /api/tenant
```

No se agregan controladores planos en `app/Http/Controllers` para dominio. El módulo de arranque es Auth, Tenants, Users y RolesAndPermissions.

## 2. Un service, un `execute()`

El método público de entrada es `execute()`. Los helpers del mismo caso son `private`. Si el paso es otro caso de uso, se llama a otro service.

`execute()` devuelve `Result::success(...)` o `Result::failure(...)`. No devuelve `JsonResponse`.

Los textos de éxito y error salen de las constantes de `BaseService` (`MESSAGE_CREATED_SUCCESS`, etc.).

La contraseña se asigna en claro: el cast `hashed` del modelo la cifra. No uses `Hash::make` antes de guardar.

## 3. Controller delgado

El controller no tiene `if` de negocio. Una acción es una línea:

```php
public function store(CreateUserRequest $request): JsonResponse
{
    return $this->response(app(CreateUserService::class)->execute($request->validated()));
}
```

`BaseController::response()` convierte el `Result` en el sobre `{ success, message, data }`.

## 4. Repository

Toda consulta Eloquent vive en el repository del módulo. El service no escribe `Model::query()`.

Listados: `getAll(int $limit, ?string $search)` con `when($search, ...)` para que una búsqueda vacía no filtre. Tope de página: 50, definido en `BasePaginateRequest`.

## 5. FormRequest

Cada entrada tiene su request. Las reglas no se escriben en el controller. Un error 422 sale con el mismo sobre del API (`BaseFormRequest`).

## 6. Rutas y permisos

`bootstrap/app.php` carga `routes/api` bajo el prefijo `api`. `routes/tenant.php` carga los mismos archivos bajo `api/tenant` con `InitializeTenancyByHeader`.

El middleware de tenancy corre antes que `auth:api`. Si se invierte, el usuario del negocio no existe en la base central y el login válido responde 401.

El permiso del middleware, el del menú y el de la vista son el mismo string (`users-list`). El catálogo está en `App\Support\PermissionCatalog`.

## 7. Multi-tenant

- Una base por negocio, prefijo `tenant_`.
- El modelo `Tenant` y el índice `tenant_user_emails` viven en la conexión `central`.
- El claim `tenant_id` del JWT manda. Si no viene, se usa `X-Tenant-ID`.
- Al terminar el request se llama `tenancy()->end()` para vaciar la caché de permisos de Spatie.
- Alta de negocio: `php artisan tenant:create`. No hay registro público.
- Caché de archivo (`CACHE_STORE=file`). Con `database`, Spatie consulta una tabla `cache` en la base del negocio.

## 8. Checklist de un caso de uso nuevo

1. Service con un solo `execute()` que devuelve `Result`.
2. Repository si hay consulta.
3. FormRequest si hay entrada.
4. Controller de una línea.
5. Ruta en `routes/api/{Modulo}` con el permiso del catálogo.
6. El mismo string de permiso en el menú y en la ruta de la app.
