# rutasVenezuela
Proyecto Bases de Datos – Plataforma de Rutas Turísticas y Culturales de Venezuela (Grupo 4)

La base está en PostgreSQL, en un proyecto de Supabase. Las funciones y los triggers están escritos en PL/pgSQL. La página usa HTML, CSS y JavaScript.

Los scripts se corren en el SQL Editor de Supabase, uno por uno. Primero las tablas: creacionTablasBloque1.sql, creacionUsuarios.sql y bloque2/creacionTablas.sql. Después los triggers: triggers.sql, triggersTerritorio.sql, triggersVisitante.sql y bloque2/triggersBloque2.sql. Luego las funciones de las dos carpetas, dejando funcionesReportes.sql para más tarde. Después la seguridad, primero bloque2/seguridad.sql y luego seguridadBloque1.sql. Después creacionIncidencias.sql y funcionesReportes.sql. Al final los datos de prueba: datosPruebaBloque1.sql, datosPruebaAmpliacion.sql, bloque2/datosPrueba.sql y datosPruebaIncidencias.sql.
Los scripts de creación borran tablas con cascade, así que no hay que volver a correrlos si la base ya tiene datos.
