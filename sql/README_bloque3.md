# Bloque 3: Transporte, Vías e Incidencias

## Orden de ejecución en Supabase (SQL Editor)

| # | Archivo | Requiere antes |
|---|---|---|
| 1 | `creacionTablas.sql` (bloque 1) | — |
| 2 | `creacionUsuarios.sql` | 1 |
| 3 | **`creacionTransporte.sql`** | 1 y 2 (`hito`, `usuario`, `institucion`) |
| 4 | **`funcionesTransporte.sql`** | 3 y la tabla `etapa` (bloque 2) |
| 5 | **`triggersTransporte.sql`** | 4 |
| 6 | Datos de prueba de usuarios y de los bloques 1 y 2 | — |
| 7 | **`datosPruebaTransporte.sql`** | 6 (hitos, visitantes, guías, instituciones) |
| 8 | **`seguridadTransporte.sql`** | todo lo anterior |
| 9 | **`funcionesWebTransporte.sql`** | 8 (lista de usuarios por rol para la web) |
| — | `pruebasTransporte.sql` | opcional: demuestra cada regla y deshace todo al final |

Supabase trae `pgcrypto` activado. **No** activar PostGIS: todo el cálculo espacial usa números decimales.

## Tablas

`via`, `"modoVia"`, `tramo`, `"paradaTransporte"`, `"horarioParada"`, `equipamiento`, `"paradaVia"`, `"cercanaA"`, `incidencia`, `"prorrogaIncidencia"`

## Trazabilidad de restricciones

| Regla | Implementación | Archivo |
|---|---|---|
| RR-50 | `constraint rr50_estado_via check` | creacionTransporte |
| RR-51 | `trg_via_tiene_tramo`, `trg_tramo_via_no_vacia` (diferidos) | triggersTransporte |
| RR-52 | `constraint rr52_coordenadas_tramo check` | creacionTransporte |
| RR-53, 54, 55 | `rr53_disponibilidad`, `rr54_valores_parada`, `rr55_ubicacion_parada` | creacionTransporte |
| RR-56 | `trg_parada_tiene_via`, `trg_paradavia_no_huerfana`, `trg_via_cerrada_paradas` (diferidos, con cursor) | triggersTransporte |
| RR-57 | `trg_cierre_via_paradas` (pone las paradas en mantenimiento), `trg_parada_activa_sin_cierre`, `trg_paradavia_sin_cierre` | triggersTransporte |
| RR-58, 59, 60 | `rr58_horario_parada`, `rr59_tipo_equipamiento`, `rr60_distancia` | creacionTransporte |
| RR-61, 62 | `rr61_fk_hito_completa`, `rr61_fk_tramo_completa`, `rr62_hito_o_tramo` | creacionTransporte |
| RR-63, 64, 65 | `rr63_*`, `rr64_*`, `rr65_fechas` | creacionTransporte |
| RR-66 | `trg_incidencia_registro` + `tipo_usuario()` | triggersTransporte / funcionesTransporte |
| RR-67 | `rr67_confirmada_por_institucion` + `trg_incidencia_registro` + `confirmar_incidencia()` | todos |
| RR-68 | `trg_incidencia_registro`, `trg_incidencia_actualizacion`, `fecha_resolucion_vigente()`, `incidencias_vencidas()` | triggersTransporte / funcionesTransporte |
| RR-69 | `rr69_cerrada_por_institucion` + `cerrar_incidencia()` | creacionTransporte / funcionesTransporte |
| RR-70 | `trg_validar_prorroga` | triggersTransporte |

## Funciones que usa la aplicación (`supabase.rpc`)

Convención del equipo: `sp_` modifica datos y `fn_` consulta. Todas son `security definer`, y las `sp_` reciben `p_id_usuario` para validar quién hace la operación.

| Entidad | Funciones |
|---|---|
| Vías | `sp_crear_via`, `fn_listar_vias`, `fn_consultar_via`, `sp_actualizar_via`, `sp_reemplazar_tramos`, `sp_eliminar_via` |
| Paradas | `sp_crear_parada`, `fn_listar_paradas`, `fn_consultar_parada`, `sp_actualizar_parada`, `sp_eliminar_parada` |
| Incidencias | `sp_reportar_incidencia`, `fn_listar_incidencias`, `fn_consultar_incidencia`, `sp_actualizar_incidencia`, `sp_eliminar_incidencia`, `sp_confirmar_incidencia`, `sp_prorrogar_incidencia`, `sp_cerrar_incidencia` |
| Consultas | `fn_paradas_por_ruta` (**consulta 6**), `fn_paradas_cercanas` |
| Reportes | `fn_reporte_incidencias_via`, `fn_reporte_paradas_modalidad`, `fn_incidencias_vencidas` |
| Mantenimiento | `sp_recalcular_cercania` (recorre las paradas con un cursor explícito) |

Las funciones `fn_listar_*` reciben búsqueda, filtros, columna de orden, dirección, límite y página, y devuelven `totalRegistros` para el paginado. Cubren el requisito de tablas con paginado, ordenamiento y buscador.

**Auxiliares:** `distancia_metros` (Haversine más elevación, sin PostGIS), `tipo_usuario`, `exigir_tipo_usuario`, `fecha_resolucion_vigente` y `via_operativa`.

## Backend (`backend-bloque3/`)

Sigue el mismo patrón que `backend-bloque2`: supabase-js con la llave anon, leída desde `.env`.

| Archivo | Contenido |
|---|---|
| `vias.js` | CRUD de vías y tramos |
| `paradas.js` | CRUD de paradas, consulta 6 y paradas cercanas |
| `incidencias.js` | Reporte, listado, edición, confirmación, prórroga y cierre |
| `reportes.js` | Reportes del observatorio |
| `prueba.js` | Prueba rápida (`npm install` y luego `node prueba.js`) |

## Web (`frontend-bloque2/bloque3/`)

Mismo patrón que el bloque 1: `principal.js` coloca el menú y las pantallas de `bloque3.html` dentro de la página principal. Se carga con `<script type="module" src="bloque3/principal.js"></script>` en el `index.html`.

| Archivo | Contenido |
|---|---|
| `principal.js` | Punto de entrada: estilos, menú, pantallas y carga de datos al entrar |
| `bloque3.html` / `bloque3.css` | Pantallas y estilos del bloque |
| `apiBloque3.js` | Llamadas a las funciones `sp_`/`fn_` de la base |
| `sesion.js` | Rol (selector de la página) y usuario con el que se trabaja (`p_id_usuario`) |
| `tablaServidor.js` | Tabla con buscador, orden y paginado hechos en la base (`fn_listar_*`) |
| `vias.js` | CRUD de vías, modos y tramos, con ficha de la vía |
| `paradas.js` | CRUD de paradas, vías, horarios y equipamiento, con hitos cercanos |
| `incidencias.js` | Reportar, editar, retirar, confirmar, prorrogar y cerrar; incidencias vencidas |
| `consultaRuta.js` | Consulta 6: paradas a lo largo de una ruta |
| `reportes.js` | Reportes nativos: incidencias por vía y paradas por modalidad (con PDF) |
| `utilidadesB3.js` | Formatos de fechas, estados, tramos y horarios |

Usa de la carpeta `bloque1/` la tabla con paginado en el navegador (`tabla.js`), la ventana de formularios (`formulario.js`) y las utilidades.

## Seguridad

- La aplicación **no accede a las tablas**: se retiran los permisos de `anon` y `authenticated` sobre ellas y solo pueden ejecutar las funciones `sp_`/`fn_`.
- Cada función valida el tipo de usuario. Por ejemplo, solo una institución confirma o cierra, y solo el administrador elimina.
- **Roles RBAC:** `rol_visitante`, `rol_guia`, `rol_comercio`, `rol_institucion`, `rol_administrador`. Tienen privilegios por tabla y por columna y RLS sobre `incidencia`, para conexiones directas a la base de datos.
