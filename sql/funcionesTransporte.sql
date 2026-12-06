--  Transporte, Vias e Incidencias: funciones y procedimientos

-- ---------------------------------------------------------------------
-- distancia_metros: distancia 3D entre dos puntos usando solo numeros
-- primitivos (formula de Haversine + diferencia de elevacion).
-- Se usa en la cercania parada-hito y en la consulta de realidad aumentada.
-- ---------------------------------------------------------------------
create or replace function distancia_metros(
    lat1 numeric, lon1 numeric, elev1 numeric,
    lat2 numeric, lon2 numeric, elev2 numeric
) returns numeric
language plpgsql immutable as $$
declare
    v_radio_tierra constant double precision := 6371000;  -- metros
    v_dlat double precision;
    v_dlon double precision;
    v_a double precision;
    v_superficie double precision;
    v_altura double precision;
begin
    v_dlat := radians(lat2 - lat1);
    v_dlon := radians(lon2 - lon1);
    v_a := sin(v_dlat / 2) ^ 2
         + cos(radians(lat1)) * cos(radians(lat2)) * sin(v_dlon / 2) ^ 2;
    v_superficie := 2 * v_radio_tierra * asin(least(1, sqrt(v_a)));
    v_altura := coalesce(elev2, 0) - coalesce(elev1, 0);
    return round(sqrt(v_superficie ^ 2 + v_altura ^ 2)::numeric, 2);
end;
$$;

-- ---------------------------------------------------------------------
-- tipo_usuario: indica que actor es un idUsuario (RR-01 / RR-37)
-- ---------------------------------------------------------------------
create or replace function tipo_usuario(p_id_usuario integer)
returns varchar
language plpgsql stable as $$
begin
    if exists (select 1 from visitante where "idUsuario" = p_id_usuario) then
        return 'visitante';
    elsif exists (select 1 from guia where "idUsuario" = p_id_usuario) then
        return 'guia';
    elsif exists (select 1 from institucion where "idUsuario" = p_id_usuario) then
        return 'institucion';
    elsif exists (select 1 from comercio where "idUsuario" = p_id_usuario) then
        return 'comercio';
    elsif exists (select 1 from administrador where "idUsuario" = p_id_usuario) then
        return 'administrador';
    end if;
    return null;
end;
$$;

-- ---------------------------------------------------------------------
-- fecha_resolucion_vigente: la fecha estimada o la de su ultima prorroga
-- (base de RR-68)
-- ---------------------------------------------------------------------
create or replace function fecha_resolucion_vigente(p_numero integer)
returns timestamptz
language plpgsql stable as $$
declare
    v_fecha timestamptz;
begin
    select greatest(i."fechaEstimadaResolucion",
                    coalesce(max(p."nuevaFecha"), i."fechaEstimadaResolucion"))
      into v_fecha
      from incidencia i
      left join "prorrogaIncidencia" p on p."numeroReporte" = i."numeroReporte"
     where i."numeroReporte" = p_numero
     group by i."fechaEstimadaResolucion";
    return v_fecha;
end;
$$;

-- ---------------------------------------------------------------------
-- via_operativa: la via esta habilitada y ninguno de sus tramos tiene
-- una incidencia confirmada y activa
-- ---------------------------------------------------------------------
create or replace function via_operativa(p_codigo_via varchar)
returns boolean
language plpgsql stable as $$
begin
    return exists (select 1 from via v
                    where v."codigoVia" = p_codigo_via
                      and v."estadoVia" = 'habilitada')
       and not exists (select 1 from incidencia i
                        where i."codigoVia" = p_codigo_via
                          and i."estadoReporte" = 'activo');
end;
$$;

-- =====================================================================
-- Procedimientos del ciclo de vida de una incidencia (RR-67, RR-68, RR-69)
-- Solo una institucion confirma, prorroga y cierra.
-- =====================================================================

-- confirmar: valida el hecho y ratifica (o corrige) la severidad
create or replace procedure confirmar_incidencia(
    p_numero integer, p_rif varchar, p_severidad varchar
)
language plpgsql as $$
declare
    v_inc incidencia%rowtype;
    v_usuario integer := nullif(current_setting('app.id_usuario', true), '')::integer;
begin
    select * into v_inc from incidencia where "numeroReporte" = p_numero for update;
    if not found then
        raise exception 'La incidencia % no existe', p_numero;
    end if;
    if v_inc."estadoConfirmacion" <> 'preliminar' then
        raise exception 'La incidencia % ya fue confirmada', p_numero;
    end if;
    if not exists (select 1 from institucion where rif = p_rif) then
        raise exception 'Solo una institucion puede confirmar incidencias (RIF % no registrado)', p_rif;
    end if;
    -- si la aplicacion fijo el usuario en sesion, el RIF debe ser el suyo
    if v_usuario is not null
       and not exists (select 1 from institucion where rif = p_rif and "idUsuario" = v_usuario) then
        raise exception 'El RIF % no corresponde a la institucion que inicio sesion', p_rif;
    end if;

    update incidencia
       set "estadoConfirmacion" = 'confirmado',
           "estadoReporte" = 'activo',
           "rifConfirma" = p_rif,
           severidad = coalesce(p_severidad, severidad)
     where "numeroReporte" = p_numero;
end;
$$;

-- cerrar: cierre formal, exclusivo de la autoridad institucional
create or replace procedure cerrar_incidencia(p_numero integer, p_rif varchar)
language plpgsql as $$
declare
    v_estado varchar;
    v_usuario integer := nullif(current_setting('app.id_usuario', true), '')::integer;
begin
    select "estadoReporte" into v_estado
      from incidencia where "numeroReporte" = p_numero for update;
    if not found then
        raise exception 'La incidencia % no existe', p_numero;
    end if;
    if v_estado is distinct from 'activo' then
        raise exception 'Solo se puede cerrar una incidencia confirmada y activa (estado actual: %)',
                        coalesce(v_estado, 'preliminar');
    end if;
    if not exists (select 1 from institucion where rif = p_rif) then
        raise exception 'Solo una institucion puede cerrar incidencias (RIF % no registrado)', p_rif;
    end if;
    -- si la aplicacion fijo el usuario en sesion, el RIF debe ser el suyo
    if v_usuario is not null
       and not exists (select 1 from institucion where rif = p_rif and "idUsuario" = v_usuario) then
        raise exception 'El RIF % no corresponde a la institucion que inicio sesion', p_rif;
    end if;

    update incidencia
       set "estadoReporte" = 'resuelto',
           "rifCierra" = p_rif
     where "numeroReporte" = p_numero;
end;
$$;

-- prorrogar: extiende la fecha de resolucion con una justificacion
create or replace procedure prorrogar_incidencia(
    p_numero integer, p_nueva_fecha timestamptz, p_justificacion text
)
language plpgsql as $$
begin
    insert into "prorrogaIncidencia" ("numeroReporte", "nuevaFecha", justificacion)
    values (p_numero, p_nueva_fecha, p_justificacion);
end;
$$;

-- ---------------------------------------------------------------------
-- incidencias_vencidas (RR-68): reportes activos cuya fecha estimada
-- (o la de su ultima prorroga) ya paso. La institucion responsable debe
-- prorrogarlos con justificacion o cerrarlos.
-- ---------------------------------------------------------------------
create or replace function incidencias_vencidas()
returns table (
    "numeroReporte" integer,
    "tipoIncidencia" varchar,
    severidad varchar,
    "fechaVigente" timestamptz,
    "diasVencida" integer,
    afecta text,
    "rifConfirma" varchar
)
language plpgsql stable as $$
begin
    return query
    select i."numeroReporte", i."tipoIncidencia", i.severidad,
           fecha_resolucion_vigente(i."numeroReporte"),
           extract(day from now() - fecha_resolucion_vigente(i."numeroReporte"))::integer,
           coalesce('Hito: ' || i."nombreHito",
                    'Via ' || i."codigoVia" || ' tramo ' || i."numeroTramo"),
           i."rifConfirma"
      from incidencia i
     where i."estadoReporte" = 'activo'
       and fecha_resolucion_vigente(i."numeroReporte") < now()
     order by 5 desc;
end;
$$;

-- ---------------------------------------------------------------------
-- recalcular_cercania: llena "cercanaA" con los hitos que estan a menos de
-- p_radio metros de cada parada. Usa un cursor explicito.
-- ---------------------------------------------------------------------
create or replace procedure recalcular_cercania(p_radio numeric default 800)
language plpgsql as $$
declare
    c_paradas cursor for
        select "codigoOficial", latitud, longitud, elevacion from "paradaTransporte";
    v_parada record;
    v_total integer := 0;
    v_filas integer;
begin
    delete from "cercanaA";

    open c_paradas;
    loop
        fetch c_paradas into v_parada;
        exit when not found;

        insert into "cercanaA" ("codigoOficial", "nombreEstado", "nombreMunicipio",
                                "nombreParroquia", "nombreHito", "distanciaMetros")
        select v_parada."codigoOficial", h."nombreEstado", h."nombreMunicipio",
               h."nombreParroquia", h."nombreHito",
               distancia_metros(v_parada.latitud, v_parada.longitud, v_parada.elevacion,
                                h.latitud, h.longitud, h.elevacion)
          from hito h
         -- prefiltro rapido por caja (aprox. 1 grado = 111 km) antes de la formula exacta
         where h.latitud between v_parada.latitud - p_radio / 111000.0
                             and v_parada.latitud + p_radio / 111000.0
           and h.longitud between v_parada.longitud - p_radio / 100000.0
                              and v_parada.longitud + p_radio / 100000.0
           and distancia_metros(v_parada.latitud, v_parada.longitud, v_parada.elevacion,
                                h.latitud, h.longitud, h.elevacion) <= p_radio;

        get diagnostics v_filas = row_count;
        v_total := v_total + v_filas;
    end loop;
    close c_paradas;

    raise notice 'Cercania recalculada: % pares parada-hito (radio % m)', v_total, p_radio;
end;
$$;

-- =====================================================================
-- Consultas de la plataforma
-- =====================================================================

-- ---------------------------------------------------------------------
-- Consulta 6: paradas disponibles a lo largo de una ruta y si sus vias
-- adyacentes estan operativas sin incidencias.
-- Incluye las paradas que son etapa de la ruta y las paradas cercanas a
-- los hitos de la ruta.
-- ---------------------------------------------------------------------
create or replace function paradas_por_ruta(
    p_estado varchar, p_municipio varchar, p_ruta varchar
)
returns table (
    "numeroSecuencia" integer,
    relacion text,
    "codigoOficial" varchar,
    "nombreParada" varchar,
    "modalidadTrans" varchar,
    "disponibilidadOperativa" varchar,
    "distanciaMetros" numeric,
    "viasOperativas" boolean,
    "incidenciasActivas" bigint,
    "disponibleTransbordo" boolean
)
language plpgsql stable as $$
begin
    return query
    with paradas_ruta as (
        -- paradas que forman parte de la secuencia de la ruta
        select e."numeroSecuencia", 'etapa de la ruta'::text as relacion,
               e."codigoOficial", 0::numeric as distancia
          from etapa e
         where e."nombreEstadoRuta" = p_estado
           and e."nombreMunicipioRuta" = p_municipio
           and e."nombreRuta" = p_ruta
           and e."codigoOficial" is not null
        union all
        -- paradas cercanas a los hitos de la ruta
        select e."numeroSecuencia", 'cercana a ' || e."nombreHito",
               c."codigoOficial", c."distanciaMetros"
          from etapa e
          join "cercanaA" c
            on c."nombreEstado" = e."nombreEstadoHito"
           and c."nombreMunicipio" = e."nombreMunicipioHito"
           and c."nombreParroquia" = e."nombreParroquia"
           and c."nombreHito" = e."nombreHito"
         where e."nombreEstadoRuta" = p_estado
           and e."nombreMunicipioRuta" = p_municipio
           and e."nombreRuta" = p_ruta
    )
    select pr."numeroSecuencia", pr.relacion, p."codigoOficial", p."nombreParada",
           p."modalidadTrans", p."disponibilidadOperativa", pr.distancia,
           coalesce(bool_and(via_operativa(pv."codigoVia")), false),
           count(i."numeroReporte"),
           p."disponibilidadOperativa" = 'activa'
               and coalesce(bool_and(via_operativa(pv."codigoVia")), false)
      from paradas_ruta pr
      join "paradaTransporte" p on p."codigoOficial" = pr."codigoOficial"
      left join "paradaVia" pv on pv."codigoOficial" = p."codigoOficial"
      left join incidencia i on i."codigoVia" = pv."codigoVia" and i."estadoReporte" = 'activo'
     group by pr."numeroSecuencia", pr.relacion, p."codigoOficial", p."nombreParada",
              p."modalidadTrans", p."disponibilidadOperativa", pr.distancia
     order by pr."numeroSecuencia", pr.distancia;
end;
$$;

-- ---------------------------------------------------------------------
-- paradas_cercanas: paradas en un radio desde una posicion
-- (sirve al recomendador y a "tiempo estimado desde la posicion actual")
-- ---------------------------------------------------------------------
create or replace function paradas_cercanas(
    p_lat numeric, p_lon numeric, p_elev numeric default 0, p_radio numeric default 1000
)
returns table (
    "codigoOficial" varchar,
    "nombreParada" varchar,
    "modalidadTrans" varchar,
    "distanciaMetros" numeric,
    "minutosCaminando" integer,
    "disponibleTransbordo" boolean
)
language plpgsql stable as $$
begin
    return query
    select p."codigoOficial", p."nombreParada", p."modalidadTrans", d.dist,
           ceil(d.dist / 80.0)::integer,   -- 80 m por minuto a pie
           p."disponibilidadOperativa" = 'activa'
               and not exists (select 1 from "paradaVia" pv
                                where pv."codigoOficial" = p."codigoOficial"
                                  and not via_operativa(pv."codigoVia"))
      from "paradaTransporte" p
      cross join lateral (select distancia_metros(p_lat, p_lon, p_elev,
                                                  p.latitud, p.longitud, p.elevacion) as dist) d
     where d.dist <= p_radio
     order by d.dist;
end;
$$;

-- ---------------------------------------------------------------------
-- Reporte para entes publicos (observatorio de infraestructura):
-- resumen de incidencias por via
-- ---------------------------------------------------------------------
create or replace view "reporteIncidenciasVia" as
select v."codigoVia", v."nombreVia", v."tipoVia", v."estadoVia",
       count(i."numeroReporte") filter (where i."estadoConfirmacion" = 'preliminar') as preliminares,
       count(i."numeroReporte") filter (where i."estadoReporte" = 'activo') as activas,
       count(i."numeroReporte") filter (where i."estadoReporte" = 'activo'
                                          and i.severidad = 'critico') as "activasCriticas",
       count(i."numeroReporte") filter (where i."estadoReporte" = 'resuelto') as resueltas,
       (select count(*) from "paradaVia" pv
         where pv."codigoVia" = v."codigoVia") as "paradasAsociadas"
  from via v
  left join incidencia i on i."codigoVia" = v."codigoVia"
 group by v."codigoVia", v."nombreVia", v."tipoVia", v."estadoVia";
