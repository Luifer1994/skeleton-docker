# Arquitectura frontend

Reglas del esqueleto. Una vista nueva las cumple todas. La referencia es Blyfast y la misma forma se usa en Voypaesa: design system propio, lógica en composables, PrimeVue solo por dentro de los envoltorios.

PrimeVue es la 4, la misma de Blyfast. La 5 muestra un aviso de licencia y no entra en el esqueleto.

Comprueba el design system con `npm run lint:ui`. Falla si algún archivo fuera de `src/components/ui/` importa `primevue/*`. `src/main.js` registra el plugin, el tema y el servicio de toasts. El aviso en pantalla (`useNotify`) vive junto a `AppToast`, porque es el mismo servicio de PrimeVue. El resto de la app lo usa desde `@/composables/feedback`, sin importar `primevue`.

## 1. PrimeVue no se usa en vistas ni en módulos

Ninguna vista, layout de feature, composable o componente de módulo importa `primevue/button`, `primevue/select` ni ningún otro widget.

El widget vive en un componente `App*`:

```
src/components/ui/inputs/AppSelect.vue   ← aquí sí: import Select from 'primevue/select'
src/modules/users/views/UserFormView.vue ← aquí solo <AppSelect>
```

Nombre: `App` + el control, PascalCase. `AppSelect`, `AppInput`, `AppButton`, `AppCheckbox`, `AppTable`.

Un control nuevo de PrimeVue se agrega como archivo nuevo en `src/components/ui/{categoria}/`, con esta receta:

- `defineOptions({ inheritAttrs: false })`
- reenviar `$attrs` al widget
- reenviar los slots
- poner ahí los defaults (tamaño, `fluid`, anti doble-click, máscara de contraseña)

La vista no conoce PrimeVue. Si hace falta un comportamiento que PrimeVue no trae, se agrega al `App*`, no se importa el widget al lado.

Categorías:

```
ui/
  buttons/     AppButton
  inputs/      AppInput, AppPassword, AppSelect, AppSwitch, AppCheckbox
  forms/       AppForm, AppFormField
  data/        AppTable, AppPaginator
  display/     AppCard, AppBadge
  feedback/    AppToast
  navigation/  AppNavLink
```

`AppButton` bloquea el segundo clic mientras la acción no termina (`lock`). Un `type="submit"` sin `@click` no se bloquea, para no cancelar el envío del formulario.

## 2. Cero lógica en la vista

La vista declara el composable y pinta `App*`. No hay `watch`, no hay `if` de negocio, no hay armado de payload, no hay llamadas HTTP.

```vue
<script setup>
import AppButton from '@/components/ui/buttons/AppButton.vue'
import AppForm from '@/components/ui/forms/AppForm.vue'
import { useUserForm } from '@/modules/users/composables'

const { name, error, saving, save } = useUserForm()
</script>

<template>
  <AppForm @submit="save">
    <AppInput v-model="name" />
    <small>{{ error('name') }}</small>
    <AppButton type="submit" label="Guardar" :loading="saving" />
  </AppForm>
</template>
```

Lo que parece lógica de pantalla (paso de login, página anterior, permiso para mostrar "Nuevo", armar el body del update) vive en el composable del módulo.

## 3. Carpetas

```
src/
  components/ui/          design system, sin dominio
  composables/            helpers de UI transversales (tema, shell, errores)
  lib/                    http, query, zod, fechas, native
  modules/{feature}/
    composables/          un archivo por caso de uso, barrel index.js
    repositories/         funciones HTTP, sin lógica de pantalla
    validations/          esquemas Zod
    views/                páginas, una por ruta
    router/index.js       array de rutas
    store/                solo estado de cliente (sesión)
```

Imports con `@/`. Cada carpeta pública tiene `index.js` que reexporta.

## 4. Composables

Un composable, una acción. Nombre `use{Verbo}{Sustantivo}`.

- Lista: `useGetAllUsers` es dueño de `filters` (`page`, `limit`, `search`), resetea la página al buscar y devuelve `users`, no `data`.
- La vista de lista usa `useUserList`, que suma columnas, permisos y anterior/siguiente.
- Mutación: devuelve `{ create, isPending, errors }`. Al tener éxito invalida la lista y vuelve al listado. El error 422 entra al formulario; el mensaje de éxito sale por el toast.
- El composable llama al repository. Nunca a Axios.

Clave de TanStack Query: `['users', filtros]` para listas y `['users', 'detail', id]` para el detalle. `createQueryKeys` ya arma esa forma.

## 5. Repositories y validación

Repository: funciones planas. `getAllUsers`, `createUser`. Las lecturas pasan por `dataOf` (solo `data`). Las mutaciones devuelven el sobre entero para leer `message`.

Validación: Zod en `validations/`. `useZodForm(schema, initial)` en el composable. La vista solo recibe el error ya resuelto.

## 6. Rutas y permisos

Cada módulo exporta su array de rutas. El router raíz los concatena.

Meta usada: `title`, `permission`, `requiresAuth`, `guestOnly`, `back`.

El permiso de la ruta, el del menú y el del backend son el mismo string (`users-list`). Ocultar un botón no reemplaza la validación del API.

## 7. Estado

- Servidor: TanStack Query.
- Cliente: Pinia, solo sesión y tema. Store en función, `useAuthStore`, persistido.

## 8. Checklist de una pantalla nueva

1. Repository con la llamada HTTP.
2. Composable de la acción. La vista no calcula nada.
3. Esquema Zod si hay formulario.
4. Vista que solo usa `App*`.
5. Ruta con `permission` igual al del backend.
6. `npm run lint:ui` en verde.
