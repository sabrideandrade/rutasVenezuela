--  Transporte, Vias e Incidencias: seguridad (roles, privilegios y RLS)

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

-- ---------------------------------------------------------------------
-- 2. Supabase da por defecto permisos sobre las tablas de "public" a los
--    roles anon y authenticated. Se retiran en las tablas del bloque 3
--    para que el acceso dependa solo de los roles del proyecto.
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

-- las funciones en PostgreSQL son ejecutables por PUBLIC: se restringen
revoke execute on procedure confirmar_incidencia(integer, varchar, varchar),
                            cerrar_incidencia(integer, varchar),
                            prorrogar_incidencia(integer, timestamptz, text),
                            recalcular_cercania(numeric) from public;
revoke execute on function incidencias_vencidas() from public;

-- funciones auxiliares que consultan tablas de otros bloques: se ejecutan
-- con los privilegios de su dueno para no exponer esas tablas
alter function tipo_usuario(integer) security definer set search_path = public;
alter function via_operativa(varchar) security definer set search_path = public;
alter function fecha_resolucion_vigente(integer) security definer set search_path = public;
alter function paradas_por_ruta(varchar, varchar, varchar) security definer set search_path = public;
alter procedure confirmar_incidencia(integer, varchar, varchar) security definer set search_path = public;
alter procedure cerrar_incidencia(integer, varchar) security definer set search_path = public;

-- ---------------------------------------------------------------------
-- 3. Privilegios sobre objetos
-- ---------------------------------------------------------------------
grant usage on schema public
   to rol_visitante, rol_guia, rol_comercio, rol_institucion, rol_administrador;

-- Consulta de la red de transporte: todos los actores
grant select on via, "modoVia", tramo, "paradaTransporte", "horarioParada",
                equipamiento, "paradaVia", "cercanaA"
   to rol_visitante, rol_guia, rol_comercio, rol_institucion, rol_administrador;

grant execute on function paradas_por_ruta(varchar, varchar, varchar),
                          paradas_cercanas(numeric, numeric, numeric, numeric),
                          distancia_metros(numeric, numeric, numeric, numeric, numeric, numeric),
                          via_operativa(varchar)
   to rol_visitante, rol_guia, rol_comercio, rol_institucion, rol_administrador;

-- Visitantes y guias: reportan incidencias y consultan las confirmadas
-- (solo las columnas que pueden llenar; el estado lo fija el trigger)
grant select on incidencia, "prorrogaIncidencia" to rol_visitante, rol_guia;
grant insert ("tipoIncidencia", "fechaHoraDeteccion", "fechaEstimadaResolucion", narrativa,
              severidad, "idUsuarioReporta", "nombreEstadoHito", "nombreMunicipioHito",
              "nombreParroquia", "nombreHito", "codigoVia", "numeroTramo")
   on incidencia to rol_visitante, rol_guia;

-- Instituciones: verifican, prorrogan y cierran; actualizan el estado
-- fisico de vias y paradas (observatorio de infraestructura)
grant select, insert on incidencia, "prorrogaIncidencia" to rol_institucion;
grant update (severidad, "estadoConfirmacion", "estadoReporte", "rifConfirma", "rifCierra",
              "fechaEstimadaResolucion")
   on incidencia to rol_institucion;
grant update ("estadoVia", "condicionTerreno") on via to rol_institucion;
grant update ("disponibilidadOperativa") on "paradaTransporte" to rol_institucion;
grant select on "reporteIncidenciasVia" to rol_institucion;
grant execute on procedure confirmar_incidencia(integer, varchar, varchar),
                           cerrar_incidencia(integer, varchar),
                           prorrogar_incidencia(integer, timestamptz, text)
   to rol_institucion;
grant execute on function incidencias_vencidas() to rol_institucion;

-- Administrador: gestion completa del bloque
grant all on via, "modoVia", tramo, "paradaTransporte", "horarioParada", equipamiento,
             "paradaVia", "cercanaA", incidencia, "prorrogaIncidencia"
   to rol_administrador;
grant select on "reporteIncidenciasVia" to rol_administrador;
grant execute on procedure confirmar_incidencia(integer, varchar, varchar),
                           cerrar_incidencia(integer, varchar),
                           prorrogar_incidencia(integer, timestamptz, text),
                           recalcular_cercania(numeric)
   to rol_administrador;
grant execute on function incidencias_vencidas() to rol_administrador;

-- ---------------------------------------------------------------------
-- 4. Seguridad a nivel de fila (RLS) sobre incidencia
-- La aplicacion web, al iniciar sesion, fija el usuario con:
--     select set_config('app.id_usuario', '<idUsuario>', false);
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

-- las instituciones ven y gestionan todas
create policy pol_incidencia_institucion on incidencia
    for all to rol_institucion
    using (true) with check (true);

create policy pol_incidencia_admin on incidencia
    for all to rol_administrador
    using (true) with check (true);

-- ---------------------------------------------------------------------
-- 5. Cuentas de ejemplo para la demostracion (cambiar las claves)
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
