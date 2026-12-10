# Arquitectura frontend

Reglas del esqueleto. La referencia es Blyfast, con la convención de imports de Voypaesa. Toda pantalla nueva las cumple.

**No dependen de la buena voluntad.** El guardián de arquitectura (`scripts/architecture/`) las revisa:

- En `npm run dev`: al arrancar y cada vez que guardas un archivo. Si rompes una regla, Vite muestra el error encima de la app y en la consola.
- En `npm run build`: el build falla.
- A mano o en CI: `npm run lint:arch`.

Cada mensaje dice el archivo, la línea y qué hacer. Si una regla no aplica a un caso nuevo, se cambia el guardián y esta guía en el mismo commit; no se esquiva.

PrimeVue es la 4, la misma de Blyfast. La 5 muestra un aviso de licencia.

## 1. Imports: siempre `@/` y siempre por el barrel

**Toda carpeta con código tiene `index.js`, y ese `index.js` exporta todos los archivos de la carpeta.** De ahí se importa. Nunca se entra al archivo.

```js
// bien
import { AppButton, AppTable } from '@/components/ui'
import { useUserList } from '@/modules/users/composables'
import { formatLongDate } from '@/lib/utils'

// mal: ruta relativa
import { AppButton } from '../../components/ui'
// mal: entra al archivo saltándose el barrel
import AppButton from '@/components/ui/buttons/AppButton.vue'
import { useUsers } from '@/modules/users/composables/useUsers'
```

El barrel solo reexporta, también con `@/`:

```js
// componentes
export { default as AppButton } from '@/components/ui/buttons/AppButton.vue'
// js
export * from '@/modules/users/composables/useUsers'
```

Tres excepciones, todas revisadas por el guardián:

| Caso | Por qué |
|---|---|
| Un archivo importa a su **vecino de carpeta** por su ruta (`@/modules/auth/composables/useAuthMutations`) | Importar el barrel de tu propia carpeta crea un ciclo. El guardián lo prohíbe. |
| `router/index.js` usa `() => import('@/…/views/XView.vue')` | Carga diferida: cada vista queda en su propio chunk. Solo vistas y shells. |
| `main.js` importa `@/App.vue` y `@/assets/styles/main.css` | Punto de entrada. |

`@/components/ui` es el barrel raíz del design system. En el arranque (`App.vue`, `main.js`) usa el de la categoría (`@/components/ui/feedback`) para no cargar todo el design system antes del login.

## 2. PrimeVue solo dentro de `src/components/ui`

Ninguna vista, layout, composable o módulo importa `primevue/*`. El widget vive en un componente `App*`:

```
src/components/ui/inputs/AppSelect.vue    ← import Select from 'primevue/select'
src/modules/users/views/UserFormView.vue  ← <AppSelect>
```

Receta de un `App*` nuevo:

- `defineOptions({ inheritAttrs: false })`
- reenviar `$attrs` y los slots al widget
- poner ahí los defaults: `fluid`, tamaño, máscara de contraseña, anti doble clic

Si la vista necesita algo que el widget no trae, se agrega al `App*`. `src/main.js` solo registra el plugin, el tema (`@/config/theme`) y el servicio de toasts.

Design system actual:

```
ui/
  brand/       AppLogo
  buttons/     AppButton (to= para navegar, anti doble clic), AppOptionCard
  data/        AppTable (carga, vacío, error y tarjetas en celular), AppPaginator
  display/     AppAvatar, AppBadge, AppCard, AppEmpty, AppPageHeader, AppSkeleton, AppStatCard
  feedback/    AppToast, useNotify
  forms/       AppForm (barra de acciones fija), AppFormField, AppFormSection
  inputs/      AppCheckbox, AppInput (icon=), AppPassword, AppSearch, AppSelect, AppSwitch
  navigation/  AppActionTile, AppNavLink
```

El design system no conoce módulos: no importa nada de `@/modules`.

## 3. Cero lógica en vistas y layouts

Una vista declara su composable y arma la pantalla con `App*`. **No importa `vue`, `vue-router`, `pinia`, TanStack Query, Axios, Zod, repositories, stores ni `@/plugins`.** El guardián rechaza cualquiera de esos imports en `views/`, `layout/` y `modules/*/components/`.

```vue
<script setup>
import { AppButton, AppForm, AppFormField, AppInput } from '@/components/ui'
import { useUserForm } from '@/modules/users/composables'

const { name, error, saving, save, cancel } = useUserForm()
</script>

<template>
  <AppForm @submit="save">
    <AppFormField label="Nombre" :error="error('name')">
      <AppInput v-model="name" />
    </AppFormField>
    <template #actions>
      <AppButton label="Cancelar" text @click="cancel" />
      <AppButton type="submit" label="Guardar" :loading="saving" />
    </template>
  </AppForm>
</template>
```

Lo que parece "de pantalla" también va en el composable: el paso del login, el título según crear o editar, la etiqueta "3 usuarios", la fila ya armada para la tabla (`roleName`, `status`, `editTo`), si se ve el botón "Nuevo" (`canCreate`) y la búsqueda con espera (`search`). `RouterLink` es global; navegar con `AppButton :to` tampoco necesita el router.

Los textos fijos (título de la página, descripción) sí pueden quedar en la plantilla.

## 4. Carpetas

```
src/
  assets/styles/main.css   tokens (colores, radios, sombras) y base
  components/ui/           design system, sin dominio
  composables/             transversales: api (errores y éxito), feedback, navigation, ui (tema)
  config/                  menú, TanStack Query, tema de PrimeVue
  layout/
    composables/           useAppShell: estado del menú y la barra
    nav/                   AppSidebar, AppTopbar, AppBottomNav
    shells/                AppLayout, AuthLayout
  lib/                     http, native, query, storage, utils, validation
  modules/{feature}/
    composables/           un archivo por caso de uso
    repositories/          funciones HTTP
    validations/           esquemas Zod
    views/                 una vista por ruta
    router/index.js        array de rutas del módulo
    store/                 solo estado de cliente (sesión)
  plugins/                 permisos
  router/                  router raíz y guardas
  views/                   páginas transversales (404)
```

Nombres, también revisados por el guardián:

| Artefacto | Nombre |
|---|---|
| Componente del design system | `App{Nombre}.vue` |
| Navegación del layout | `App{Nombre}.vue` |
| Shell | `{Nombre}Layout.vue` |
| Vista | `{Entidad}{Acción}View.vue` |
| Composable | `use{Verbo}{Sustantivo}.js` |
| Repository | `{entidad}Repository.js` |
| Validación | `{entidad}Validation.js` |
| Store | `{nombre}Store.js` |
| Ruta | `{recurso}-{accion}` (`users-create`) |

## 5. Composables

Un composable, una preocupación. Llama al repository, nunca a Axios ni a `@/lib/http` (el guardián lo revisa).

- Lista: `useGetAllUsers` es dueño de `filters` y de `search`, que espera 300 ms antes de pedir. La vista usa `useUserList`, que suma columnas, filas armadas, total, estado vacío y permisos.
- Detalle: `useGetUserById(id)`.
- Conteo: `useCountUsers(enabled)` para tarjetas del inicio.
- Mutación: devuelve `{ create | update, isPending, errors }`. Limpia errores al empezar, invalida `userKeys.all`, muestra el mensaje del API y vuelve al listado.
- Formulario: `useUserForm` junta detalle, opciones, Zod, errores del API y `save`/`cancel`.

Claves de TanStack Query con `createQueryKeys('users')`: `['users', 'list', filtros]` y `['users', 'detail', id]`.

## 6. Repositories y validación

Repository: funciones planas (`getAllUsers`, `createUser`). Las lecturas devuelven solo `data` (`dataOf`); las mutaciones devuelven el sobre para leer `message`. No importa `vue`, el router, Pinia ni TanStack Query.

Validación: Zod en `validations/`, usado por `useZodForm` dentro del composable. Un select vacío llega como `null`: usa `z.number()`, no `z.coerce.number()`, que lo convierte en `0` y lo da por válido.

## 7. Rutas y permisos

Cada módulo exporta su array de rutas. El router raíz los une y agrega la 404.

Meta: `title` (también en la ruta padre, para la miga de pan), `permission`, `requiresAuth`, `guestOnly`, `back`.

Sin sesión, la guarda manda a `/login?redirect=…`, y tras entrar se vuelve ahí. Sin permiso, al inicio. El permiso de la ruta, el del menú y el del backend son el mismo string (`users-list`). Ocultar un botón no reemplaza la validación del API.

## 8. Estado

- Servidor: TanStack Query.
- Cliente: Pinia, solo sesión. El tema vive en `useTheme` con `localStorage`.

## 9. Diseño

- Colores, radios, sombras y anchos son variables de `main.css` (`--brand`, `--surface`, `--r-lg`…). Un componente no escribe colores sueltos.
- Modo claro y oscuro con la clase `.dark`. El tema de PrimeVue (`@/config/theme`) usa la misma paleta.
- Fuente Inter incluida en el bundle, sin pedirla a internet (sirve dentro de la app nativa).
- Cada `App*` trae sus estilos con `scoped`. Las vistas casi no tienen CSS.
- Menos de 900 px: barra inferior. Desde 900 px: barra lateral. Las tablas pasan a tarjetas en celular.
- Safe area con `--safe-top` y `--safe-bottom`.

## 10. Checklist de una pantalla nueva

1. Repository con la llamada HTTP y su línea en el `index.js`.
2. Composable de la acción, exportado en `composables/index.js`. La vista no calcula nada.
3. Esquema Zod si hay formulario.
4. Vista con solo `App*` y el composable, exportada en `views/index.js`.
5. Ruta con `title` y el mismo `permission` del backend.
6. Si falta un control, se crea el `App*` con su línea en el barrel.
7. `npm run lint:arch` en verde.
