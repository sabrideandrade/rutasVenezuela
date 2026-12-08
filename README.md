# RutasVenezuela — Plataforma de Rutas Turísticas y Culturales de Venezuela

Sistema transaccional (OLTP) desarrollado para la asignatura **Sistemas de Bases de Datos** (UCAB — **Grupo 4, NRC 17392**). Centraliza la gestión del patrimonio cultural, histórico y natural de Venezuela, conectando visitantes, guías turísticos certificados, comercios aliados e instituciones públicas mediante rutas fijas y dinámicas, credenciales digitales, reportes de incidencias y transporte urbano.

---

## Integrantes y Autoría por Módulo

| Integrante | Módulo / Bloque | Alcance y Responsabilidades |
| :--- | :--- | :--- |
| **Iliany Sabrina Rodríguez De Andrade** | **Bloque 1** (Patrimonio y Territorio) y Usuarios Transversales | Tablas territoriales (`Estado`, `Municipio`, `Parroquia`), `Hito`, `Categoria`, `ActividadCultural`, `PuntoAnclaje` (Realidad Aumentada), gestión transversal de usuarios, triggers de integridad territorial/visitante y reportes patrimoniales/demográficos. |
| **Verónica Valentina Betancourt Núñez** | **Bloque 2** (Rutas, Servicios y Seguridad Lógica) | Tablas `Ruta`, `RutaFija`, `RutaDinamica`, `Etapa`, `Guia`, `Recorrido`, `Evaluacion`, `Servicio`, `Experiencia` y `Credencial`; 10 triggers PL/pgSQL (`RR-25` a `RR-49`), procedimientos almacenados, ranking de rutas (`REP04`) con exportación gráfica y diseño de **Seguridad Lógica** (`seguridad.sql`). |
| **Leonardo Andrés Sánchez Reyna** | **Bloque 3** (Transporte, Vías e Incidencias) | Tablas `Via`, `Tramo`, `ParadaTransporte`, `Equipamiento`, `Incidencia` y `ProrrogaIncidencia`; triggers de ciclo de vida de incidencias y disponibilidad de paradas, consulta de paradas por ruta y reportes de transporte. |

---

## Arquitectura y Tecnologías

* **Sistema Gestor de Base de Datos (SGBDR):** PostgreSQL alojado en **Supabase**, con lógica transaccional y reglas de integridad implementadas en **PL/pgSQL** (constraints, triggers diferidos y de fila, funciones, procedimientos almacenados, vistas e índices).
* **Capa de Conexión / Backend:** Node.js + cliente oficial `@supabase/supabase-js` mediante llamadas RPC a las funciones y procedimientos almacenados en PostgreSQL.
* **Aplicación Web (Frontend):** HTML5, CSS3 y JavaScript modular integrando los tres bloques en una interfaz unificada con selector de rol activo, filtros en cascada, búsqueda avanzada, ordenamiento dinámico por columnas y paginado.
* **Motor de Reportes y Visualización:** Generación nativa en la interfaz web con exportación a **PDF** (`jsPDF`), **Excel** (`SheetJS`) y gráficas estadísticas descargables en **PNG** (`Chart.js` / Canvas).

---

## Estructura del Repositorio

```text
rutasVenezuela/
├── bloque2/            # Scripts DDL, DML, funciones RPC, triggers, reportes y seguridad lógica del Bloque 2
├── sql/                # Scripts DDL, DML, triggers, funciones, incidencias y reportes de los Bloques 1 y 3
├── backend-bloque2/    # Cliente de conexión a Supabase (supabaseClient.js) y pruebas de servicios en Node.js
├── frontend-bloque2/   # Aplicación Web OLTP unificada (HTML, CSS y módulos JS de los 3 bloques)
└── README.md           # Documentación general y guía de despliegue
```

---

## Configuración de la Base de Datos (Supabase)

> **Advertencia:** Los scripts de creación incluyen sentencias `DROP TABLE ... CASCADE`. Si la base de datos ya contiene registros operativos, **no vuelva a ejecutarlos**.

Para desplegar la base de datos desde cero en el **SQL Editor** de Supabase, ejecute los archivos en el siguiente orden estricto:

1. **Creación de tablas base:**
   * `sql/creacionTablasBloque1.sql`
   * `sql/creacionUsuarios.sql`
   * `bloque2/creacionTablas.sql`
   * Scripts de tablas de vías y paradas del Bloque 3 en `sql/`
2. **Triggers de integridad:**
   * `sql/triggers.sql`
   * `sql/triggersTerritorio.sql`
   * `sql/triggersVisitante.sql`
   * `bloque2/triggersBloque2.sql`
   * Triggers de transporte/vías en `sql/`
3. **Funciones y procedimientos almacenados:**
   * Funciones de `sql/` y `bloque2/` (`funcionBusquedaRutas.sql`, `funcionesRutas.sql`, `funcionesGuias.sql`, `funcionesEvaluaciones.sql`, `funcionesServicios.sql`, `funcionesExperiencias.sql`, `funcionesCredenciales.sql`, `funcionesReportesBloque2.sql`), dejando `sql/funcionesReportes.sql` para después de incidencias.
4. **Seguridad lógica (roles, cuentas y privilegios):**
   * `bloque2/seguridad.sql`
   * `sql/seguridadBloque1.sql`
5. **Módulo de incidencias y reportes consolidados:**
   * `sql/creacionIncidencias.sql`
   * `sql/funcionesReportes.sql` (y reportes de transporte en `sql/`)
6. **Carga inicial de datos de prueba:**
   * `sql/datosPruebaBloque1.sql`
   * `sql/datosPruebaAmpliacion.sql`
   * `bloque2/datosPrueba.sql`
   * `sql/datosPruebaIncidencias.sql`
7. **Acceso desde la API Web:**
   * Verificar que Row Level Security (RLS) esté deshabilitado en las tablas del esquema `public` y que los roles `anon` y `authenticated` posean permisos de ejecución sobre las funciones RPC, delegando el control de permisos por actor al esquema lógico en PostgreSQL.

---

## Puesta en Marcha de la Aplicación Web

1. Clonar el repositorio:
   ```bash
   git clone [https://github.com/sabrideandrade/rutasVenezuela.git](https://github.com/sabrideandrade/rutasVenezuela.git)
   cd rutasVenezuela
   ```
2. Verificar las credenciales de proyecto (`SUPABASE_URL` y `SUPABASE_ANON_KEY`) en `frontend-bloque2/js/supabaseClient.js` (y en `backend-bloque2/supabaseClient.js` para pruebas en consola con Node.js).
3. Abrir `frontend-bloque2/index.html` mediante un servidor local (por ejemplo, la extensión **Live Server** de VS Code en `http://127.0.0.1:5500/frontend-bloque2/index.html`).
4. Utilizar el selector **Rol activo** en la barra superior (`Visitante`, `Guía`, `Comercio`, `Institución` o `Administrador`) para evaluar los flujos transaccionales y reportes de cada actor.

---

## Seguridad Lógica Implementada

En `bloque2/seguridad.sql` se implementa el esquema de control de acceso de PostgreSQL sin utilizar credenciales de superusuario desde la aplicación:
* **5 roles de negocio (`NOLOGIN`):** `rol_visitante`, `rol_guia`, `rol_comercio`, `rol_institucion` y `rol_administrador`.
* **5 cuentas de aplicación (`LOGIN`):** `usr_visitante_app`, `usr_guia_app`, `usr_comercio_app`, `usr_institucion_app` y `usr_admin_app`.
* **Privilegios granulares:** Asignación estricta de `SELECT`, `INSERT`, `UPDATE` (incluyendo restricciones a nivel de columna en `credencial`), `DELETE` (denegado en registros auditables como credenciales e incidencias) y `EXECUTE` sobre funciones y vistas según las reglas de negocio de cada actor.
