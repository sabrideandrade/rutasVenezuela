-- Proyecto RutasVenezuela - Bloque 1
-- Iliany Rodriguez
-- Funciones de los reportes de la pestana Reportes
-- El ranking de rutas (P08) usa la funcion fn_ranking_rutas que ya existe (Veronica)
-- Un parametro vacio o nulo significa sin filtro


-- Reporte: hitos por estado (resumen del bloque 1)
create or replace function "reporteHitosPorEstado"(pEstado varchar default null)
returns table (
    "nombreEstado" varchar,
    "totalHitos" bigint,
    "hitosLibres" bigint,
    "hitosConHorario" bigint,
    "hitosDisponibles" bigint,
    "hitosNoDisponibles" bigint,
    "actividadesCulturales" bigint,
    "puntosAnclaje" bigint)
language sql
stable
as $$
    select e."nombreEstado",
           count(h."nombreHito"),
           count(h."nombreHito") filter (where h."libreAcceso"),
           count(h."nombreHito") filter (where not h."libreAcceso"),
           count(h."nombreHito") filter (where h."estadoOperativo" = 'disponible'),
           count(h."nombreHito") filter (where h."estadoOperativo" <> 'disponible'),
           (select count(*) from "actividadCultural" a where a."nombreEstado" = e."nombreEstado"),
           (select count(*) from "puntoAnclaje" p where p."nombreEstado" = e."nombreEstado")
    from estado e
    left join hito h on h."nombreEstado" = e."nombreEstado"
    where nullif(pEstado, '') is null or e."nombreEstado" = pEstado
    group by e."nombreEstado"
    order by 2 desc, 1;
$$;


-- Reporte P07 (HU-78-R): estado de conservacion del patrimonio
-- Si la tabla incidencia todavia no existe, las columnas de incidencias salen en cero
create or replace function "reporteConservacionHitos"(
    pEstado varchar default null,
    pCategoria varchar default null,
    pEstadoOperativo varchar default null)
returns table (
    "nombreEstado" varchar,
    "nombreMunicipio" varchar,
    "nombreParroquia" varchar,
    "nombreHito" varchar,
    categorias text,
    "estadoOperativo" varchar,
    "estadoConservacion" varchar,
    "incidenciasCriticas" bigint,
    "incidenciasMedias" bigint,
    "incidenciasBajas" bigint,
    "ultimaIncidencia" timestamptz,
    "cantidadEvaluaciones" bigint,
    "promedioCalificacion" numeric)
language plpgsql
stable
as $$
begin
    if to_regclass('public.incidencia') is not null then
        return query
        select h."nombreEstado", h."nombreMunicipio", h."nombreParroquia", h."nombreHito",
               (select string_agg(c."nombreCategoria", ', ' order by c."nombreCategoria")
                from "hitoCategoria" c
                where c."nombreEstado" = h."nombreEstado" and c."nombreMunicipio" = h."nombreMunicipio"
                and c."nombreParroquia" = h."nombreParroquia" and c."nombreHito" = h."nombreHito"),
               h."estadoOperativo", h."estadoConservacion",
               (select count(*) from incidencia i
                where i."nombreEstadoHito" = h."nombreEstado" and i."nombreMunicipioHito" = h."nombreMunicipio"
                and i."nombreParroquia" = h."nombreParroquia" and i."nombreHito" = h."nombreHito"
                and i."estadoReporte" = 'activo' and i.severidad = 'critico'),
               (select count(*) from incidencia i
                where i."nombreEstadoHito" = h."nombreEstado" and i."nombreMunicipioHito" = h."nombreMunicipio"
                and i."nombreParroquia" = h."nombreParroquia" and i."nombreHito" = h."nombreHito"
                and i."estadoReporte" = 'activo' and i.severidad = 'medio'),
               (select count(*) from incidencia i
                where i."nombreEstadoHito" = h."nombreEstado" and i."nombreMunicipioHito" = h."nombreMunicipio"
                and i."nombreParroquia" = h."nombreParroquia" and i."nombreHito" = h."nombreHito"
                and i."estadoReporte" = 'activo' and i.severidad = 'bajo'),
               (select max(i."fechaHoraDeteccion") from incidencia i
                where i."nombreEstadoHito" = h."nombreEstado" and i."nombreMunicipioHito" = h."nombreMunicipio"
                and i."nombreParroquia" = h."nombreParroquia" and i."nombreHito" = h."nombreHito"),
               (select count(*) from evaluacion e
                where e."nombreEstadoHito" = h."nombreEstado" and e."nombreMunicipioHito" = h."nombreMunicipio"
                and e."nombreParroquia" = h."nombreParroquia" and e."nombreHito" = h."nombreHito"),
               (select round(avg(e.calificacion), 2) from evaluacion e
                where e."nombreEstadoHito" = h."nombreEstado" and e."nombreMunicipioHito" = h."nombreMunicipio"
                and e."nombreParroquia" = h."nombreParroquia" and e."nombreHito" = h."nombreHito")
        from hito h
        where (nullif(pEstado, '') is null or h."nombreEstado" = pEstado)
        and (nullif(pCategoria, '') is null or exists (
                select 1 from "hitoCategoria" k
                where k."nombreEstado" = h."nombreEstado" and k."nombreMunicipio" = h."nombreMunicipio"
                and k."nombreParroquia" = h."nombreParroquia" and k."nombreHito" = h."nombreHito"
                and k."nombreCategoria" = pCategoria))
        and (nullif(pEstadoOperativo, '') is null or h."estadoOperativo" = pEstadoOperativo)
        order by 8 desc, 9 desc, 10 desc, 1, 4;
    else
        return query
        select h."nombreEstado", h."nombreMunicipio", h."nombreParroquia", h."nombreHito",
               (select string_agg(c."nombreCategoria", ', ' order by c."nombreCategoria")
                from "hitoCategoria" c
                where c."nombreEstado" = h."nombreEstado" and c."nombreMunicipio" = h."nombreMunicipio"
                and c."nombreParroquia" = h."nombreParroquia" and c."nombreHito" = h."nombreHito"),
               h."estadoOperativo", h."estadoConservacion",
               0::bigint, 0::bigint, 0::bigint, null::timestamptz,
               (select count(*) from evaluacion e
                where e."nombreEstadoHito" = h."nombreEstado" and e."nombreMunicipioHito" = h."nombreMunicipio"
                and e."nombreParroquia" = h."nombreParroquia" and e."nombreHito" = h."nombreHito"),
               (select round(avg(e.calificacion), 2) from evaluacion e
                where e."nombreEstadoHito" = h."nombreEstado" and e."nombreMunicipioHito" = h."nombreMunicipio"
                and e."nombreParroquia" = h."nombreParroquia" and e."nombreHito" = h."nombreHito")
        from hito h
        where (nullif(pEstado, '') is null or h."nombreEstado" = pEstado)
        and (nullif(pCategoria, '') is null or exists (
                select 1 from "hitoCategoria" k
                where k."nombreEstado" = h."nombreEstado" and k."nombreMunicipio" = h."nombreMunicipio"
                and k."nombreParroquia" = h."nombreParroquia" and k."nombreHito" = h."nombreHito"
                and k."nombreCategoria" = pCategoria))
        and (nullif(pEstadoOperativo, '') is null or h."estadoOperativo" = pEstadoOperativo)
        order by 8 desc, 9 desc, 10 desc, 1, 4;
    end if;
end;
$$;


-- Reporte HU-77-R (parte 1): popularidad de las categorias por visitas y calificaciones
create or replace function "reportePopularidadCategorias"()
returns table (
    "nombreCategoria" varchar,
    "cantidadHitos" bigint,
    "totalVisitas" bigint,
    "cantidadEvaluaciones" bigint,
    "promedioCalificacion" numeric)
language sql
stable
as $$
    select c."nombreCategoria",
           (select count(*) from "hitoCategoria" k
            where k."nombreCategoria" = c."nombreCategoria"),
           (select count(*) from "visitaHito" v
            join "hitoCategoria" k on k."nombreEstado" = v."nombreEstadoHito"
                 and k."nombreMunicipio" = v."nombreMunicipioHito"
                 and k."nombreParroquia" = v."nombreParroquia"
                 and k."nombreHito" = v."nombreHito"
            where k."nombreCategoria" = c."nombreCategoria"),
           (select count(*) from evaluacion e
            join "hitoCategoria" k on k."nombreEstado" = e."nombreEstadoHito"
                 and k."nombreMunicipio" = e."nombreMunicipioHito"
                 and k."nombreParroquia" = e."nombreParroquia"
                 and k."nombreHito" = e."nombreHito"
            where k."nombreCategoria" = c."nombreCategoria"),
           (select round(avg(e.calificacion), 2) from evaluacion e
            join "hitoCategoria" k on k."nombreEstado" = e."nombreEstadoHito"
                 and k."nombreMunicipio" = e."nombreMunicipioHito"
                 and k."nombreParroquia" = e."nombreParroquia"
                 and k."nombreHito" = e."nombreHito"
            where k."nombreCategoria" = c."nombreCategoria")
    from categoria c
    order by 3 desc, 5 desc nulls last, 1;
$$;


-- Reporte HU-77-R (parte 2): demografia de los visitantes por pais de origen e idioma nativo
-- pDimension puede ser 'pais', 'idioma' o vacio para ver las dos
create or replace function "reporteDemografiaVisitantes"(pDimension varchar default null)
returns table (
    "tipoDimension" varchar,
    valor varchar,
    "cantidadVisitantes" bigint,
    porcentaje numeric)
language sql
stable
as $$
    select d.tipo::varchar, d.valor::varchar, d.cantidad,
           round(100.0 * d.cantidad / nullif(sum(d.cantidad) over (partition by d.tipo), 0), 1)
    from (
        select 'pais' as tipo, v."paisOrigen" as valor, count(*) as cantidad
        from visitante v
        group by v."paisOrigen"
        union all
        select 'idioma', v."idiomaNativo", count(*)
        from visitante v
        group by v."idiomaNativo"
    ) d
    where nullif(pDimension, '') is null or d.tipo = pDimension
    order by d.tipo desc, d.cantidad desc, d.valor;
$$;


-- permisos: la pagina usa anon y authenticated, y tambien se dan a los roles del sistema
do $$
declare
    f record;
    r text;
begin
    for f in
        select p.oid::regprocedure as firma
        from pg_proc p
        join pg_namespace n on n.oid = p.pronamespace
        where n.nspname = 'public'
        and p.proname in ('reporteHitosPorEstado', 'reporteConservacionHitos',
                          'reportePopularidadCategorias', 'reporteDemografiaVisitantes')
    loop
        execute format('grant execute on function %s to anon, authenticated', f.firma);
        foreach r in array array['rol_institucion', 'rol_administrador'] loop
            if exists (select 1 from pg_roles where rolname = r) then
                execute format('grant execute on function %s to %I', f.firma, r);
            end if;
        end loop;
    end loop;
end
$$;

-- que la API de Supabase vea las funciones nuevas
notify pgrst, 'reload schema';
