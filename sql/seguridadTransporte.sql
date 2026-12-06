--  Transporte, Vias e Incidencias: seguridad (roles, privilegios y RLS)
--
--  Modelo: la aplicacion web (backend con supabase-js y la llave anon) NO
--  toca las tablas directamente; solo invoca las funciones sp_/fn_, que
--  validan quien hace cada operacion. Ademas se definen roles por actor
--  (RBAC) para las conexiones directas a la base de datos.

-- ---------------------------------------------------------------------
-- 1. Roles por actor del sistema
-- ---------------------------------------------------------------------
do $$
declare
    v_rol text;
begin
    foreach v_rol in array array['rol_visitante', 'rol_guia', 'rol_comercio',
                                 'rol_institucion', 'rol_administrador'] loop
        if not exists (select 1 from pg_roles where rolname = v_rol) then
            execute format('create role %I nologin', v_rol);
        end if;
    end loop;
end;
$$;

grant usage on schema public
   to rol_visitante, rol_guia, rol_comercio, rol_institucion, rol_administrador;

-- ---------------------------------------------------------------------
-- 2. Supabase da por defecto permisos sobre las tablas de "public" a los
--    roles anon y authenticated (los que usa la aplicacion). Se retiran en
--    las tablas del bloque 3: la aplicacion solo entra por las funciones.
-- ---------------------------------------------------------------------
do $$
begin
    if exists (select 1 from pg_roles where rolname = 'anon') then
        execute 'revoke all on via, "modoVia", tramo, "paradaTransporte", "horarioParada",
                 equipamiento, "paradaVia", "cercanaA", incidencia, "prorrogaIncidencia",
                 "reporteIncidenciasVia" from anon, authenticated';
    end if;
end;
$$;

-- ---------------------------------------------------------------------
-- 3. Funciones de la aplicacion: nadie las ejecuta salvo a quien se le otorga
-- ---------------------------------------------------------------------
revoke execute on function
    sp_crear_via(integer, varchar, varchar, varchar, varchar, numeric, text[], jsonb),
    fn_listar_vias(text, varchar, text, text, integer, integer),
    fn_consultar_via(varchar),
    sp_actualizar_via(integer, varchar, varchar, varchar, varchar, numeric, varchar, text[]),
    sp_reemplazar_tramos(integer, varchar, jsonb),
    sp_eliminar_via(integer, varchar),
    sp_crear_parada(integer, varchar, varchar, varchar, numeric, varchar, integer, integer,
                    numeric, numeric, numeric, numeric, text[], jsonb, text[]),
    fn_listar_paradas(text, varchar, varchar, text, text, integer, integer),
    fn_consultar_parada(varchar),
    sp_actualizar_parada(integer, varchar, varchar, varchar, numeric, varchar, varchar, integer,
                         integer, numeric, numeric, numeric, numeric, text[], jsonb, text[]),
    sp_eliminar_parada(integer, varchar),
    recalcular_cercania_parada(varchar, numeric),
    sp_recalcular_cercania(numeric),
    sp_reportar_incidencia(integer, varchar, timestamptz, text, varchar, varchar, integer,
                           varchar, varchar, varchar, varchar, timestamptz),
    fn_listar_incidencias(integer, text, varchar, varchar, varchar, varchar, text, text, integer, integer),
    fn_consultar_incidencia(integer),
    sp_actualizar_incidencia(integer, integer, varchar, text, varchar, timestamptz),
    sp_eliminar_incidencia(integer, integer),
    sp_confirmar_incidencia(integer, integer, varchar),
    sp_prorrogar_incidencia(integer, integer, timestamptz, text),
    sp_cerrar_incidencia(integer, integer),
    fn_paradas_por_ruta(varchar, varchar, varchar),
    fn_paradas_cercanas(numeric, numeric, numeric, numeric),
    fn_reporte_incidencias_via(),
    fn_reporte_paradas_modalidad(),
    fn_incidencias_vencidas(integer)
from public;

-- la aplicacion web (anon / authenticated) invoca las funciones publicas;
-- cada sp_ valida internamente el tipo de usuario con p_id_usuario
do $$
declare
    v_roles text := 'rol_visitante, rol_guia, rol_comercio, rol_institucion, rol_administrador';
begin
    if exists (select 1 from pg_roles where rolname = 'anon') then
        v_roles := v_roles || ', anon, authenticated';
    end if;

    execute format('grant execute on function
        sp_crear_via(integer, varchar, varchar, varchar, varchar, numeric, text[], jsonb),
        fn_listar_vias(text, varchar, text, text, integer, integer),
        fn_consultar_via(varchar),
        sp_actualizar_via(integer, varchar, varchar, varchar, varchar, numeric, varchar, text[]),
        sp_reemplazar_tramos(integer, varchar, jsonb),
        sp_eliminar_via(integer, varchar),
        sp_crear_parada(integer, varchar, varchar, varchar, numeric, varchar, integer, integer,
                        numeric, numeric, numeric, numeric, text[], jsonb, text[]),
        fn_listar_paradas(text, varchar, varchar, text, text, integer, integer),
        fn_consultar_parada(varchar),
        sp_actualizar_parada(integer, varchar, varchar, varchar, numeric, varchar, varchar, integer,
                             integer, numeric, numeric, numeric, numeric, text[], jsonb, text[]),
        sp_eliminar_parada(integer, varchar),
        sp_reportar_incidencia(integer, varchar, timestamptz, text, varchar, varchar, integer,
                               varchar, varchar, varchar, varchar, timestamptz),
        fn_listar_incidencias(integer, text, varchar, varchar, varchar, varchar, text, text, integer, integer),
        fn_consultar_incidencia(integer),
        sp_actualizar_incidencia(integer, integer, varchar, text, varchar, timestamptz),
        sp_eliminar_incidencia(integer, integer),
        sp_confirmar_incidencia(integer, integer, varchar),
        sp_prorrogar_incidencia(integer, integer, timestamptz, text),
        sp_cerrar_incidencia(integer, integer),
        fn_paradas_por_ruta(varchar, varchar, varchar),
        fn_paradas_cercanas(numeric, numeric, numeric, numeric),
        fn_reporte_incidencias_via(),
        fn_reporte_paradas_modalidad(),
        fn_incidencias_vencidas(integer)
        to %s', v_roles);
end;
$$;

-- el recalculo masivo de cercania solo lo ejecuta el administrador
grant execute on function sp_recalcular_cercania(numeric), recalcular_cercania_parada(varchar, numeric)
   to rol_administrador;

-- ---------------------------------------------------------------------
-- 4. Privilegios sobre objetos para conexiones directas por rol
-- ---------------------------------------------------------------------
-- consulta de la red de transporte: todos los actores
grant select on via, "modoVia", tramo, "paradaTransporte", "horarioParada",
                equipamiento, "paradaVia", "cercanaA"
   to rol_visitante, rol_guia, rol_comercio, rol_institucion, rol_administrador;

-- visitantes y guias: reportan incidencias (solo las columnas que pueden
-- llenar; el estado lo fija el trigger) y consultan las confirmadas
grant select on incidencia, "prorrogaIncidencia" to rol_visitante, rol_guia;
grant insert ("tipoIncidencia", "fechaHoraDeteccion", "fechaEstimadaResolucion", narrativa,
              severidad, "idUsuarioReporta", "nombreEstadoHito", "nombreMunicipioHito",
              "nombreParroquia", "nombreHito", "codigoVia", "numeroTramo")
   on incidencia to rol_visitante, rol_guia;

-- instituciones: verifican, prorrogan y cierran; actualizan el estado fisico
-- de vias y paradas (observatorio de infraestructura)
grant select, insert on incidencia, "prorrogaIncidencia" to rol_institucion;
grant update (severidad, "estadoConfirmacion", "estadoReporte", "rifConfirma", "rifCierra",
              "fechaEstimadaResolucion")
   on incidencia to rol_institucion;
grant insert, update on via, "modoVia", tramo, "paradaTransporte", "horarioParada",
                        equipamiento, "paradaVia" to rol_institucion;
grant select on "reporteIncidenciasVia" to rol_institucion;

-- administrador: gestion completa del bloque
grant all on via, "modoVia", tramo, "paradaTransporte", "horarioParada", equipamiento,
             "paradaVia", "cercanaA", incidencia, "prorrogaIncidencia"
   to rol_administrador;
grant select on "reporteIncidenciasVia" to rol_administrador;

-- ---------------------------------------------------------------------
-- 5. Seguridad a nivel de fila (RLS) sobre incidencia, para conexiones
--    directas por rol. Quien se conecta fija su usuario con:
--      select set_config('app.id_usuario', '<idUsuario>', false);
--    (Las funciones sp_/fn_ son del dueno de las tablas y aplican sus
--    propias reglas de visibilidad con p_id_usuario.)
-- ---------------------------------------------------------------------
alter table incidencia enable row level security;

drop policy if exists pol_incidencia_ver on incidencia;
drop policy if exists pol_incidencia_reportar on incidencia;
drop policy if exists pol_incidencia_institucion on incidencia;
drop policy if exists pol_incidencia_admin on incidencia;

-- visitantes y guias ven las confirmadas y sus propios reportes preliminares
create policy pol_incidencia_ver on incidencia
    for select to rol_visitante, rol_guia
    using ("estadoConfirmacion" = 'confirmado'
           or "idUsuarioReporta" = nullif(current_setting('app.id_usuario', true), '')::integer);

-- solo pueden reportar a su propio nombre
create policy pol_incidencia_reportar on incidencia
    for insert to rol_visitante, rol_guia
    with check ("idUsuarioReporta" = nullif(current_setting('app.id_usuario', true), '')::integer);

-- las instituciones y el administrador ven y gestionan todas
create policy pol_incidencia_institucion on incidencia
    for all to rol_institucion
    using (true) with check (true);

create policy pol_incidencia_admin on incidencia
    for all to rol_administrador
    using (true) with check (true);

-- ---------------------------------------------------------------------
-- 6. Cuentas de ejemplo para la demostracion (cambiar las claves)
-- ---------------------------------------------------------------------
do $$
begin
    if not exists (select 1 from pg_roles where rolname = 'demo_visitante') then
        create role demo_visitante login password 'Visitante2026*' in role rol_visitante;
    end if;
    if not exists (select 1 from pg_roles where rolname = 'demo_institucion') then
        create role demo_institucion login password 'Institucion2026*' in role rol_institucion;
    end if;
end;
$$;
