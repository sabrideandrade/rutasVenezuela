# rutasVenezuela

Proyecto de Sistemas de Bases de Datos (UCAB – Grupo 4, NRC 17392). Es una plataforma web transaccional (OLTP) para gestionar hitos patrimoniales, rutas turísticas, guías, comercios, credenciales digitales, paradas de transporte e incidencias en Venezuela.

## Integrantes y autoría por bloque

- **Iliany Sabrina Rodríguez De Andrade (Bloque 1 y usuarios):** división territorial (estado, municipio, parroquia), hitos turísticos, categorías, actividades culturales, puntos de anclaje para realidad aumentada, gestión transversal de usuarios y reportes patrimoniales y demográficos.
- **Verónica Valentina Betancourt Núñez (Bloque 2 y seguridad lógica):** rutas fijas y dinámicas, etapas, guías turísticos, recorridos, evaluaciones, servicios comerciales, experiencias promocionales, credenciales digitales, reporte de ranking de rutas con exportación gráfica y esquema de seguridad lógica en PostgreSQL.
- **Leonardo Andrés Sánchez Reyna (Bloque 3):** vías transitables, tramos, paradas de transporte, equipamiento urbano, incidencias, prórrogas, consulta de paradas por ruta y reportes de transporte.

## Tecnologías y estructura del proyecto

La base de datos está en PostgreSQL dentro de Supabase, con la lógica de negocio, triggers, funciones, procedimientos almacenados y vistas escritos en PL/pgSQL. La aplicación web está desarrollada en HTML, CSS y JavaScript modular conectado a Supabase mediante `@supabase/supabase-js` (llamadas RPC), con exportación nativa de reportes en PDF (`jsPDF`), Excel (`SheetJS`) y gráficas en PNG (`Chart.js`).

El repositorio está organizado en cuatro carpetas principales:
- `sql/`: scripts de creación, triggers, funciones, incidencias, seguridad y datos de prueba de los Bloques 1 y 3.
- `bloque2/`: scripts de creación, triggers, funciones RPC, reportes y seguridad lógica del Bloque 2.
- `backend-bloque2/`: configuración del cliente de Supabase (`supabaseClient.js`) y pruebas de los módulos en Node.js.
- `frontend-bloque2/`: interfaz web unificada con las pantallas de los tres bloques, selector de roles, filtros, paginado, ordenamiento y reportes.

## Orden de ejecución de los scripts en Supabase

Los scripts de creación borran tablas con `CASCADE`, así que no deben volver a ejecutarse si la base de datos ya tiene datos cargados. Para montarla desde cero en el SQL Editor de Supabase, se corren uno por uno en este orden:

1. **Tablas base:** `sql/creacionTablasBloque1.sql`, `sql/creacionUsuarios.sql`, `bloque2/creacionTablas.sql` y las tablas de vías y paradas del Bloque 3 en `sql/`.
2. **Triggers:** `sql/triggers.sql`, `sql/triggersTerritorio.sql`, `sql/triggersVisitante.sql`, `bloque2/triggersBloque2.sql` y los triggers de transporte y vías en `sql/`.
3. **Funciones y vistas:** las funciones de `sql/` y `bloque2/` (`funcionBusquedaRutas.sql`, `funcionesRutas.sql`, `funcionesGuias.sql`, `funcionesEvaluaciones.sql`, `funcionesServicios.sql`, `funcionesExperiencias.sql`, `funcionesCredenciales.sql` y `funcionesReportesBloque2.sql`), dejando `sql/funcionesReportes.sql` para después de incidencias.
4. **Seguridad lógica:** primero `bloque2/seguridad.sql` y luego `sql/seguridadBloque1.sql`. Allí están definidos los 5 roles de negocio (`rol_visitante`, `rol_guia`, `rol_comercio`, `rol_institucion`, `rol_administrador`), las cuentas `usr_*_app` y los permisos sobre tablas, columnas y funciones.
5. **Incidencias y reportes consolidados:** `sql/creacionIncidencias.sql`, `sql/funcionesReportes.sql` y los reportes de transporte en `sql/`.
6. **Datos de prueba:** `sql/datosPruebaBloque1.sql`, `sql/datosPruebaAmpliacion.sql`, `bloque2/datosPrueba.sql` y `sql/datosPruebaIncidencias.sql`.

Para que la interfaz web pueda consultar datos y ejecutar las funciones RPC desde la API de Supabase, Row Level Security (RLS) debe permanecer deshabilitado en las tablas del esquema `public` y los roles `anon` y `authenticated` deben tener permisos sobre el esquema.

## Cómo abrir la aplicación web

1. Clonar el repositorio (`git clone https://github.com/sabrideandrade/rutasVenezuela.git`).
2. Confirmar que `SUPABASE_URL` y `SUPABASE_ANON_KEY` estén configurados en `frontend-bloque2/js/supabaseClient.js`.
3. Abrir `frontend-bloque2/index.html` usando un servidor local (por ejemplo, la extensión Live Server de VS Code en `http://127.0.0.1:5500/frontend-bloque2/index.html`).
4. Utilizar el selector **Rol activo** en la barra superior para recorrer las vistas y probar las operaciones de cada tipo de usuario.
