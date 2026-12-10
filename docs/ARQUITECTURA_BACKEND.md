# Arquitectura backend

Reglas del esqueleto. La referencia es Blyfast: un módulo por dominio, un service por caso de uso, un controller que no decide nada.

**No dependen de la buena voluntad.** `tests/Architecture/ArchitectureTest.php` las revisa:

```bash
composer test:arch
# en Docker
docker exec skeleton_api php vendor/bin/phpunit --testsuite=Architecture
```

| Prueba | Qué falla |
|---|---|
| Un service, un `execute()` | Un service con otro método público, sin extender `BaseService` o con `execute()` que no devuelve `Result` |
| Sin consultas fuera del repository | `Modelo::query()`, `::where()`, `::find()`, `::create()`, `->newQuery()` o `DB::table()` dentro de un service o un controller |
| Controller de un `return` | Una acción con más de una sentencia, o un controller que no extiende `BaseController` |
| Bases | Un repository que no extiende `BaseRepository` o un request que no extiende `BaseFormRequest` |
| Rutas | Una ruta `api/*` que apunta a un closure, o una ruta privada sin `auth:api` o sin `permission:` |

Si una regla no aplica a un caso nuevo, se cambia la prueba y esta guía en el mismo commit; no se esquiva.

## 1. Dónde vive el código

```
app/Http/Bases/          BaseService, BaseController, BaseRepository, BaseFormRequest, BaseModel
app/Http/Modules/{Modulo}/
  Controllers/           {Sustantivo}Controller
  Services/              {Verbo}{Sustantivo}Service, uno por caso de uso
  Repositories/          {Sustantivo}Repository, el único lugar con consultas
  Requests/              {Verbo}{Sustantivo}Request
  Models/
  Resources/
app/Support/Result.php
routes/api/{Modulo}/     se cargan solas bajo /api y otra vez bajo /api/tenant
tests/Architecture/
```

No se agregan controllers planos en `app/Http/Controllers` para dominio. Módulos de arranque: Auth, Tenants, Users, RolesAndPermissions.

## 2. Un service, un `execute()`

El único método público es `execute()`. Los pasos internos son `private`. Si un paso es otro caso de uso, se llama a otro service por el constructor.

`execute()` devuelve `Result::success(...)` o `Result::failure(...)`, nunca un `JsonResponse`. Los textos salen de las constantes de `BaseService` (`MESSAGE_CREATED_SUCCESS`, etc.).

El service maneja la transacción (`DB::beginTransaction`, `commit`, `rollBack`). Las consultas no van ahí: las pide al repository.

```php
class CreateRoleService extends BaseService
{
    public function __construct(
        private RoleRepository $roleRepository,
        private PermissionRepository $permissionRepository,
    ) {}

    public function execute(array $data): Result
    {
        DB::beginTransaction();
        try {
            $role = $this->roleRepository->create(['name' => $data['name'], 'guard_name' => 'api']);
            $role->syncPermissions($this->permissionRepository->getByIds($data['permission_ids']));
            DB::commit();

            return Result::success(message: self::MESSAGE_CREATED_SUCCESS, data: (new RoleResource($role))->resolve());
        } catch (\Throwable $th) {
            DB::rollBack();

            return Result::failure(error: self::MESSAGE_CREATED_FAILURE, message: $th->getMessage());
        }
    }
}
```

La contraseña se asigna en claro: el cast `hashed` del modelo la cifra. No uses `Hash::make` antes de guardar.

## 3. Controller de una línea

```php
public function store(CreateUserRequest $request): JsonResponse
{
    return $this->response($this->createUserService->execute($request->validated()));
}
```

`BaseController::response()` convierte el `Result` en `{ success, message, data }`. El login usa `inTenant()` porque todavía no hay token y el negocio llega en el cuerpo.

## 4. Repository

Toda consulta Eloquent vive aquí. `BaseRepository` ya trae `find`, `findOrFail`, `create`, `update`, `delete`, `updateOrCreate`, `firstOrCreate` y `get`. Lo específico se agrega con nombre de intención: `getByEmail`, `getByIds`, `slugExists`, `findBySlug`.

Listados: `getAll(int $limit, ?string $search)` con `when($search, …)`. Tope de página: 50, en `BasePaginateRequest`.

## 5. FormRequest

Cada entrada tiene su request y extiende `BaseFormRequest` (o `BasePaginateRequest` en listados). El 422 sale con el mismo sobre del API.

## 6. Rutas y permisos

`bootstrap/app.php` carga `routes/api` bajo `api`. `routes/tenant.php` carga los mismos archivos bajo `api/tenant` con `InitializeTenancyByHeader`.

El middleware de tenancy corre antes que `auth:api` (`prependToPriorityList`). Si se invierte, el usuario del negocio no se encuentra en la base central y un login válido responde 401.

Toda ruta fuera de `auth/` lleva `auth:api` y `permission:{permiso}`. El string es el mismo del menú y de la ruta de la app. El catálogo está en `App\Support\PermissionCatalog`.

## 7. Multi-tenant

- Una base por negocio, con prefijo `tenant_`.
- `Tenant` y `tenant_user_emails` viven en la conexión `central`.
- Manda el claim `tenant_id` del JWT. Si no viene, se usa `X-Tenant-ID`.
- `tenancy()->end()` al terminar, para vaciar la caché de permisos de Spatie.
- Alta de negocio: `php artisan tenant:create`. No hay registro público.
- `CACHE_STORE=file`. Con `database`, Spatie busca una tabla `cache` en la base del negocio.

## 8. Checklist de un caso de uso nuevo

1. Repository con la consulta, con nombre de intención.
2. Service con un solo `execute()` que devuelve `Result`.
3. FormRequest si hay entrada.
4. Controller de una línea.
5. Ruta en `routes/api/{Modulo}` con `auth:api` y `permission:`.
6. El permiso en `PermissionCatalog`, en el menú y en la ruta de la app.
7. `composer test:arch` en verde.
