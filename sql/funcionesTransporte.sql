--  Transporte, Vias e Incidencias: funciones
--  Convencion del equipo: sp_ = operaciones que modifican datos,
--  fn_ = consultas. Todas se invocan desde el backend con supabase.rpc().

-- limpieza de versiones anteriores (procedimientos que rpc no puede invocar)
drop procedure if exists confirmar_incidencia(integer, varchar, varchar);
drop procedure if exists cerrar_incidencia(integer, varchar);
drop procedure if exists prorrogar_incidencia(integer, timestamptz, text);
drop procedure if exists recalcular_cercania(numeric);
drop function if exists incidencias_vencidas();
drop function if exists paradas_por_ruta(varchar, varchar, varchar);
drop function if exists paradas_cercanas(numeric, numeric, numeric, numeric);

-- =====================================================================
-- FUNCIONES AUXILIARES
-- =====================================================================

-- distancia 3D entre dos puntos usando solo numeros primitivos
-- (formula de Haversine + diferencia de elevacion)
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

-- que actor es un idUsuario (RR-01 / RR-37)
create or replace function tipo_usuario(p_id_usuario integer)
returns varchar
language plpgsql stable security definer set search_path = public as $$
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

-- valida que quien invoca sea de uno de los tipos permitidos
create or replace function exigir_tipo_usuario(
    p_id_usuario integer, p_tipos text[], p_accion text
) returns varchar
language plpgsql stable security definer set search_path = public as $$
declare
    v_tipo varchar;
begin
    v_tipo := tipo_usuario(p_id_usuario);
    if v_tipo is null or not (v_tipo = any (p_tipos)) then
        raise exception 'No autorizado: solo % puede(n) %',
                        array_to_string(p_tipos, ', '), p_accion;
    end if;
    return v_tipo;
end;
$$;

-- la fecha estimada o la de su ultima prorroga (base de RR-68)
create or replace function fecha_resolucion_vigente(p_numero integer)
returns timestamptz
language plpgsql stable security definer set search_path = public as $$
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

-- la via esta habilitada y ninguno de sus tramos tiene una incidencia activa
create or replace function via_operativa(p_codigo_via varchar)
returns boolean
language plpgsql stable security definer set search_path = public as $$
begin
    return exists (select 1 from via v
                    where v."codigoVia" = p_codigo_via
                      and v."estadoVia" = 'habilitada')
       and not exists (select 1 from incidencia i
                        where i."codigoVia" = p_codigo_via
                          and i."estadoReporte" = 'activo');
end;
$$;

-- normaliza parametros de paginado y ordenamiento
create or replace function normalizar_orden(p_orden text, p_permitidas text[], p_defecto text)
returns text
language plpgsql immutable as $$
begin
    if p_orden is null or not (p_orden = any (p_permitidas)) then
        return p_defecto;
    end if;
    return p_orden;
end;
$$;

-- =====================================================================
-- VIAS (CRUD)
-- =====================================================================

-- crear una via con sus modos de recorrido y sus tramos en una sola operacion
-- p_tramos: [{"inicioLatitud":..,"inicioLongitud":..,"inicioElevacion":..,
--             "finLatitud":..,"finLongitud":..,"finElevacion":..}, ...]
create or replace function sp_crear_via(
    p_id_usuario integer,
    p_codigo_via varchar,
    p_nombre_via varchar,
    p_tipo_via varchar,
    p_condicion_terreno varchar,
    p_desnivel numeric default null,
    p_modos text[] default '{}',
    p_tramos jsonb default '[]'
) returns jsonb
language plpgsql security definer set search_path = public as $$
declare
    v_tramo jsonb;
    v_numero integer := 0;
begin
    perform exigir_tipo_usuario(p_id_usuario, array['institucion', 'administrador'], 'registrar vias');

    if jsonb_array_length(coalesce(p_tramos, '[]')) = 0 then
        raise exception 'RR-51: la via debe registrarse con al menos un tramo';
    end if;

    insert into via ("codigoVia", "nombreVia", "tipoVia", "condicionTerreno", desnivel)
    values (p_codigo_via, p_nombre_via, p_tipo_via, p_condicion_terreno, p_desnivel);

    insert into "modoVia" ("codigoVia", "modosRecorrido")
    select p_codigo_via, m from unnest(coalesce(p_modos, '{}')) m;

    for v_tramo in select * from jsonb_array_elements(p_tramos) loop
        v_numero := v_numero + 1;
        insert into tramo values (
            p_codigo_via, v_numero,
            (v_tramo->>'inicioLatitud')::numeric, (v_tramo->>'inicioLongitud')::numeric,
            (v_tramo->>'inicioElevacion')::numeric,
            (v_tramo->>'finLatitud')::numeric, (v_tramo->>'finLongitud')::numeric,
            (v_tramo->>'finElevacion')::numeric);
    end loop;

    return fn_consultar_via(p_codigo_via);
end;
$$;

-- listado con busqueda, filtro, ordenamiento por columna y paginado
create or replace function fn_listar_vias(
    p_busqueda text default null,
    p_estado_via varchar default null,
    p_orden text default 'nombreVia',
    p_direccion text default 'asc',
    p_limite integer default 10,
    p_pagina integer default 1
) returns table (
    "codigoVia" varchar,
    "nombreVia" varchar,
    "tipoVia" varchar,
    "condicionTerreno" varchar,
    desnivel numeric,
    "estadoVia" varchar,
    "cantidadTramos" bigint,
    "cantidadParadas" bigint,
    "incidenciasActivas" bigint,
    "totalRegistros" bigint
)
language plpgsql stable security definer set search_path = public as $$
declare
    v_orden text := normalizar_orden(p_orden,
        array['codigoVia', 'nombreVia', 'tipoVia', 'condicionTerreno', 'desnivel', 'estadoVia',
              'cantidadTramos', 'cantidadParadas', 'incidenciasActivas'], 'nombreVia');
    v_dir text := case when lower(p_direccion) = 'desc' then 'desc' else 'asc' end;
    v_limite integer := least(greatest(coalesce(p_limite, 10), 1), 100);
begin
    return query execute format($q$
        with base as (
            select v."codigoVia", v."nombreVia", v."tipoVia", v."condicionTerreno", v.desnivel, v."estadoVia",
                   (select count(*) from tramo t where t."codigoVia" = v."codigoVia") as "cantidadTramos",
                   (select count(*) from "paradaVia" pv where pv."codigoVia" = v."codigoVia") as "cantidadParadas",
                   (select count(*) from incidencia i
                     where i."codigoVia" = v."codigoVia" and i."estadoReporte" = 'activo') as "incidenciasActivas"
              from via v
             where ($1 is null or v."codigoVia" ilike '%%' || $1 || '%%'
                               or v."nombreVia" ilike '%%' || $1 || '%%'
                               or v."tipoVia" ilike '%%' || $1 || '%%')
               and ($2 is null or v."estadoVia" = $2)
        )
        select b.*, count(*) over () from base b
         order by %I %s nulls last, "codigoVia"
         limit $3 offset $4 $q$, v_orden, v_dir)
    using p_busqueda, p_estado_via, v_limite, (greatest(coalesce(p_pagina, 1), 1) - 1) * v_limite;
end;
$$;

-- ficha completa de una via
create or replace function fn_consultar_via(p_codigo_via varchar)
returns jsonb
language plpgsql stable security definer set search_path = public as $$
declare
    v_resultado jsonb;
begin
    select to_jsonb(v)
           || jsonb_build_object(
                'operativa', via_operativa(v."codigoVia"),
                'modos', coalesce((select jsonb_agg(m."modosRecorrido" order by m."modosRecorrido")
                                     from "modoVia" m where m."codigoVia" = v."codigoVia"), '[]'),
                'tramos', coalesce((select jsonb_agg(to_jsonb(t) - 'codigoVia' order by t."numeroTramo")
                                      from tramo t where t."codigoVia" = v."codigoVia"), '[]'),
                'paradas', coalesce((select jsonb_agg(jsonb_build_object(
                                        'codigoOficial', p."codigoOficial",
                                        'nombreParada', p."nombreParada",
                                        'disponibilidadOperativa', p."disponibilidadOperativa")
                                        order by p."nombreParada")
                                       from "paradaVia" pv
                                       join "paradaTransporte" p on p."codigoOficial" = pv."codigoOficial"
                                      where pv."codigoVia" = v."codigoVia"), '[]'),
                'incidenciasActivas', coalesce((select jsonb_agg(jsonb_build_object(
                                        'numeroReporte', i."numeroReporte",
                                        'tipoIncidencia', i."tipoIncidencia",
                                        'severidad', i.severidad,
                                        'numeroTramo', i."numeroTramo")
                                        order by i."numeroReporte")
                                       from incidencia i
                                      where i."codigoVia" = v."codigoVia"
                                        and i."estadoReporte" = 'activo'), '[]'))
      into v_resultado
      from via v
     where v."codigoVia" = p_codigo_via;

    if v_resultado is null then
        raise exception 'La via % no existe', p_codigo_via;
    end if;
    return v_resultado;
end;
$$;

-- actualizar datos de una via (los parametros nulos no se modifican)
create or replace function sp_actualizar_via(
    p_id_usuario integer,
    p_codigo_via varchar,
    p_nombre_via varchar default null,
    p_tipo_via varchar default null,
    p_condicion_terreno varchar default null,
    p_desnivel numeric default null,
    p_estado_via varchar default null,
    p_modos text[] default null
) returns jsonb
language plpgsql security definer set search_path = public as $$
begin
    perform exigir_tipo_usuario(p_id_usuario, array['institucion', 'administrador'], 'modificar vias');

    update via
       set "nombreVia" = coalesce(p_nombre_via, "nombreVia"),
           "tipoVia" = coalesce(p_tipo_via, "tipoVia"),
           "condicionTerreno" = coalesce(p_condicion_terreno, "condicionTerreno"),
           desnivel = coalesce(p_desnivel, desnivel),
           "estadoVia" = coalesce(p_estado_via, "estadoVia")  -- RR-57 se dispara si pasa a cierre total
     where "codigoVia" = p_codigo_via;

    if not found then
        raise exception 'La via % no existe', p_codigo_via;
    end if;

    if p_modos is not null then
        delete from "modoVia" where "codigoVia" = p_codigo_via;
        insert into "modoVia" ("codigoVia", "modosRecorrido")
        select p_codigo_via, m from unnest(p_modos) m;
    end if;

    return fn_consultar_via(p_codigo_via);
end;
$$;

-- reemplazar los tramos de una via (mismo formato que en sp_crear_via)
create or replace function sp_reemplazar_tramos(
    p_id_usuario integer, p_codigo_via varchar, p_tramos jsonb
) returns jsonb
language plpgsql security definer set search_path = public as $$
declare
    v_tramo jsonb;
    v_numero integer := 0;
begin
    perform exigir_tipo_usuario(p_id_usuario, array['institucion', 'administrador'], 'modificar tramos');

    if jsonb_array_length(coalesce(p_tramos, '[]')) = 0 then
        raise exception 'RR-51: la via debe conservar al menos un tramo';
    end if;
    if exists (select 1 from incidencia
                where "codigoVia" = p_codigo_via and "estadoReporte" is distinct from 'resuelto') then
        raise exception 'La via % tiene incidencias abiertas sobre sus tramos; cierrelas antes de reemplazarlos',
                        p_codigo_via;
    end if;

    delete from tramo where "codigoVia" = p_codigo_via;
    for v_tramo in select * from jsonb_array_elements(p_tramos) loop
        v_numero := v_numero + 1;
        insert into tramo values (
            p_codigo_via, v_numero,
            (v_tramo->>'inicioLatitud')::numeric, (v_tramo->>'inicioLongitud')::numeric,
            (v_tramo->>'inicioElevacion')::numeric,
            (v_tramo->>'finLatitud')::numeric, (v_tramo->>'finLongitud')::numeric,
            (v_tramo->>'finElevacion')::numeric);
    end loop;

    return fn_consultar_via(p_codigo_via);
end;
$$;

-- eliminar una via (sus paradas deben conservar otra via disponible: RR-56)
create or replace function sp_eliminar_via(p_id_usuario integer, p_codigo_via varchar)
returns boolean
language plpgsql security definer set search_path = public as $$
begin
    perform exigir_tipo_usuario(p_id_usuario, array['administrador'], 'eliminar vias');

    delete from via where "codigoVia" = p_codigo_via;
    if not found then
        raise exception 'La via % no existe', p_codigo_via;
    end if;
    return true;
end;
$$;

-- =====================================================================
-- PARADAS DE TRANSPORTE (CRUD)
-- =====================================================================

-- p_horarios: [{"horaApertura":"05:30","horaCierre":"23:00"}, ...]
create or replace function sp_crear_parada(
    p_id_usuario integer,
    p_codigo_oficial varchar,
    p_nombre_parada varchar,
    p_modalidad varchar,
    p_tarifa numeric,
    p_nivel_accesibilidad varchar,
    p_frecuencia integer,
    p_capacidad integer,
    p_latitud numeric,
    p_longitud numeric,
    p_elevacion numeric,
    p_altura_estructura numeric default 0,
    p_vias text[] default '{}',
    p_horarios jsonb default '[]',
    p_equipamiento text[] default '{}'
) returns jsonb
language plpgsql security definer set search_path = public as $$
begin
    perform exigir_tipo_usuario(p_id_usuario, array['institucion', 'administrador'], 'registrar paradas');

    if coalesce(array_length(p_vias, 1), 0) = 0 then
        raise exception 'RR-56: la parada debe asociarse al menos a una via';
    end if;

    insert into "paradaTransporte" ("codigoOficial", "nombreParada", "modalidadTrans", "tarifaBasica",
        "nivelAccesibilidad", "frecuenciaPaso", "capacidadAforo", latitud, longitud, elevacion,
        "alturaEstructura")
    values (p_codigo_oficial, p_nombre_parada, p_modalidad, p_tarifa, p_nivel_accesibilidad,
            p_frecuencia, p_capacidad, p_latitud, p_longitud, p_elevacion,
            coalesce(p_altura_estructura, 0));

    -- si alguna via tiene cierre total, la parada nace en mantenimiento (RR-57)
    if exists (select 1 from via where "codigoVia" = any (p_vias) and "estadoVia" = 'cierreTotal') then
        update "paradaTransporte" set "disponibilidadOperativa" = 'enMantenimiento'
         where "codigoOficial" = p_codigo_oficial;
    end if;

    insert into "paradaVia" ("codigoOficial", "codigoVia")
    select p_codigo_oficial, v from unnest(p_vias) v;

    insert into "horarioParada" ("codigoOficial", "horaApertura", "horaCierre")
    select p_codigo_oficial, (h->>'horaApertura')::time, (h->>'horaCierre')::time
      from jsonb_array_elements(coalesce(p_horarios, '[]')) h;

    insert into equipamiento ("codigoOficial", "tipoEquipamiento")
    select p_codigo_oficial, e from unnest(coalesce(p_equipamiento, '{}')) e;

    perform recalcular_cercania_parada(p_codigo_oficial, 800);
    return fn_consultar_parada(p_codigo_oficial);
end;
$$;

create or replace function fn_listar_paradas(
    p_busqueda text default null,
    p_modalidad varchar default null,
    p_disponibilidad varchar default null,
    p_orden text default 'nombreParada',
    p_direccion text default 'asc',
    p_limite integer default 10,
    p_pagina integer default 1
) returns table (
    "codigoOficial" varchar,
    "nombreParada" varchar,
    "modalidadTrans" varchar,
    "tarifaBasica" numeric,
    "nivelAccesibilidad" varchar,
    "disponibilidadOperativa" varchar,
    "frecuenciaPaso" integer,
    "capacidadAforo" integer,
    latitud numeric,
    longitud numeric,
    vias text,
    "disponibleTransbordo" boolean,
    "totalRegistros" bigint
)
language plpgsql stable security definer set search_path = public as $$
declare
    v_orden text := normalizar_orden(p_orden,
        array['codigoOficial', 'nombreParada', 'modalidadTrans', 'tarifaBasica', 'nivelAccesibilidad',
              'disponibilidadOperativa', 'frecuenciaPaso', 'capacidadAforo'], 'nombreParada');
    v_dir text := case when lower(p_direccion) = 'desc' then 'desc' else 'asc' end;
    v_limite integer := least(greatest(coalesce(p_limite, 10), 1), 100);
begin
    return query execute format($q$
        with base as (
            select p."codigoOficial", p."nombreParada", p."modalidadTrans", p."tarifaBasica",
                   p."nivelAccesibilidad", p."disponibilidadOperativa", p."frecuenciaPaso",
                   p."capacidadAforo", p.latitud, p.longitud,
                   (select string_agg(v."nombreVia", ', ' order by v."nombreVia")
                      from "paradaVia" pv join via v on v."codigoVia" = pv."codigoVia"
                     where pv."codigoOficial" = p."codigoOficial") as vias,
                   p."disponibilidadOperativa" = 'activa'
                     and not exists (select 1 from "paradaVia" pv
                                      where pv."codigoOficial" = p."codigoOficial"
                                        and not via_operativa(pv."codigoVia")) as "disponibleTransbordo"
              from "paradaTransporte" p
             where ($1 is null or p."codigoOficial" ilike '%%' || $1 || '%%'
                               or p."nombreParada" ilike '%%' || $1 || '%%')
               and ($2 is null or p."modalidadTrans" = $2)
               and ($3 is null or p."disponibilidadOperativa" = $3)
        )
        select b.*, count(*) over () from base b
         order by %I %s nulls last, "codigoOficial"
         limit $4 offset $5 $q$, v_orden, v_dir)
    using p_busqueda, p_modalidad, p_disponibilidad, v_limite,
          (greatest(coalesce(p_pagina, 1), 1) - 1) * v_limite;
end;
$$;

create or replace function fn_consultar_parada(p_codigo_oficial varchar)
returns jsonb
language plpgsql stable security definer set search_path = public as $$
declare
    v_resultado jsonb;
begin
    select to_jsonb(p)
           || jsonb_build_object(
                'vias', coalesce((select jsonb_agg(jsonb_build_object(
                                     'codigoVia', v."codigoVia", 'nombreVia', v."nombreVia",
                                     'estadoVia', v."estadoVia", 'operativa', via_operativa(v."codigoVia"))
                                     order by v."nombreVia")
                                    from "paradaVia" pv join via v on v."codigoVia" = pv."codigoVia"
                                   where pv."codigoOficial" = p."codigoOficial"), '[]'),
                'horarios', coalesce((select jsonb_agg(jsonb_build_object(
                                         'horaApertura', h."horaApertura", 'horaCierre', h."horaCierre")
                                         order by h."horaApertura")
                                        from "horarioParada" h
                                       where h."codigoOficial" = p."codigoOficial"), '[]'),
                'equipamiento', coalesce((select jsonb_agg(e."tipoEquipamiento" order by e."tipoEquipamiento")
                                            from equipamiento e
                                           where e."codigoOficial" = p."codigoOficial"), '[]'),
                'hitosCercanos', coalesce((select jsonb_agg(jsonb_build_object(
                                              'nombreHito', c."nombreHito", 'nombreEstado', c."nombreEstado",
                                              'nombreMunicipio', c."nombreMunicipio",
                                              'nombreParroquia', c."nombreParroquia",
                                              'distanciaMetros', c."distanciaMetros")
                                              order by c."distanciaMetros")
                                             from "cercanaA" c
                                            where c."codigoOficial" = p."codigoOficial"), '[]'))
      into v_resultado
      from "paradaTransporte" p
     where p."codigoOficial" = p_codigo_oficial;

    if v_resultado is null then
        raise exception 'La parada % no existe', p_codigo_oficial;
    end if;
    return v_resultado;
end;
$$;

-- actualizar una parada; los arreglos/json no nulos reemplazan lo existente
create or replace function sp_actualizar_parada(
    p_id_usuario integer,
    p_codigo_oficial varchar,
    p_nombre_parada varchar default null,
    p_modalidad varchar default null,
    p_tarifa numeric default null,
    p_nivel_accesibilidad varchar default null,
    p_disponibilidad varchar default null,
    p_frecuencia integer default null,
    p_capacidad integer default null,
    p_latitud numeric default null,
    p_longitud numeric default null,
    p_elevacion numeric default null,
    p_altura_estructura numeric default null,
    p_vias text[] default null,
    p_horarios jsonb default null,
    p_equipamiento text[] default null
) returns jsonb
language plpgsql security definer set search_path = public as $$
begin
    perform exigir_tipo_usuario(p_id_usuario, array['institucion', 'administrador'], 'modificar paradas');

    if p_vias is not null then
        if coalesce(array_length(p_vias, 1), 0) = 0 then
            raise exception 'RR-56: la parada debe conservar al menos una via';
        end if;
        delete from "paradaVia" where "codigoOficial" = p_codigo_oficial;
        insert into "paradaVia" ("codigoOficial", "codigoVia")
        select p_codigo_oficial, v from unnest(p_vias) v;
    end if;

    update "paradaTransporte"
       set "nombreParada" = coalesce(p_nombre_parada, "nombreParada"),
           "modalidadTrans" = coalesce(p_modalidad, "modalidadTrans"),
           "tarifaBasica" = coalesce(p_tarifa, "tarifaBasica"),
           "nivelAccesibilidad" = coalesce(p_nivel_accesibilidad, "nivelAccesibilidad"),
           "disponibilidadOperativa" = coalesce(p_disponibilidad, "disponibilidadOperativa"),  -- RR-57
           "frecuenciaPaso" = coalesce(p_frecuencia, "frecuenciaPaso"),
           "capacidadAforo" = coalesce(p_capacidad, "capacidadAforo"),
           latitud = coalesce(p_latitud, latitud),
           longitud = coalesce(p_longitud, longitud),
           elevacion = coalesce(p_elevacion, elevacion),
           "alturaEstructura" = coalesce(p_altura_estructura, "alturaEstructura")
     where "codigoOficial" = p_codigo_oficial;

    if not found then
        raise exception 'La parada % no existe', p_codigo_oficial;
    end if;

    if p_horarios is not null then
        delete from "horarioParada" where "codigoOficial" = p_codigo_oficial;
        insert into "horarioParada" ("codigoOficial", "horaApertura", "horaCierre")
        select p_codigo_oficial, (h->>'horaApertura')::time, (h->>'horaCierre')::time
          from jsonb_array_elements(p_horarios) h;
    end if;

    if p_equipamiento is not null then
        delete from equipamiento where "codigoOficial" = p_codigo_oficial;
        insert into equipamiento ("codigoOficial", "tipoEquipamiento")
        select p_codigo_oficial, e from unnest(p_equipamiento) e;
    end if;

    if p_latitud is not null or p_longitud is not null or p_elevacion is not null then
        perform recalcular_cercania_parada(p_codigo_oficial, 800);
    end if;

    return fn_consultar_parada(p_codigo_oficial);
end;
$$;

create or replace function sp_eliminar_parada(p_id_usuario integer, p_codigo_oficial varchar)
returns boolean
language plpgsql security definer set search_path = public as $$
begin
    perform exigir_tipo_usuario(p_id_usuario, array['administrador'], 'eliminar paradas');

    if exists (select 1 from etapa where "codigoOficial" = p_codigo_oficial) then
        raise exception 'La parada % forma parte de una o mas rutas; retirela de las rutas antes de eliminarla',
                        p_codigo_oficial;
    end if;

    delete from "paradaTransporte" where "codigoOficial" = p_codigo_oficial;
    if not found then
        raise exception 'La parada % no existe', p_codigo_oficial;
    end if;
    return true;
end;
$$;

-- cercania parada-hito de una sola parada
create or replace function recalcular_cercania_parada(p_codigo_oficial varchar, p_radio numeric default 800)
returns integer
language plpgsql security definer set search_path = public as $$
declare
    v_parada record;
    v_filas integer;
begin
    select "codigoOficial", latitud, longitud, elevacion into v_parada
      from "paradaTransporte" where "codigoOficial" = p_codigo_oficial;

    delete from "cercanaA" where "codigoOficial" = p_codigo_oficial;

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
    return v_filas;
end;
$$;

-- cercania de todas las paradas, recorriendo un cursor explicito
create or replace function sp_recalcular_cercania(p_radio numeric default 800)
returns integer
language plpgsql security definer set search_path = public as $$
declare
    c_paradas cursor for select "codigoOficial" from "paradaTransporte";
    v_total integer := 0;
begin
    for r in c_paradas loop
        v_total := v_total + recalcular_cercania_parada(r."codigoOficial", p_radio);
    end loop;
    return v_total;
end;
$$;

-- =====================================================================
-- INCIDENCIAS (CRUD y ciclo de vida)
-- =====================================================================

-- reportar: el estado inicial lo fija el trigger (RR-66, RR-67)
create or replace function sp_reportar_incidencia(
    p_id_usuario integer,
    p_tipo_incidencia varchar,
    p_fecha_estimada_resolucion timestamptz,
    p_narrativa text,
    p_severidad varchar,
    p_codigo_via varchar default null,
    p_numero_tramo integer default null,
    p_estado_hito varchar default null,
    p_municipio_hito varchar default null,
    p_parroquia varchar default null,
    p_nombre_hito varchar default null,
    p_fecha_deteccion timestamptz default now()
) returns jsonb
language plpgsql security definer set search_path = public as $$
declare
    v_numero integer;
begin
    insert into incidencia ("tipoIncidencia", "fechaHoraDeteccion", "fechaEstimadaResolucion",
                            narrativa, severidad, "idUsuarioReporta",
                            "nombreEstadoHito", "nombreMunicipioHito", "nombreParroquia", "nombreHito",
                            "codigoVia", "numeroTramo")
    values (p_tipo_incidencia, coalesce(p_fecha_deteccion, now()), p_fecha_estimada_resolucion,
            p_narrativa, p_severidad, p_id_usuario,
            p_estado_hito, p_municipio_hito, p_parroquia, p_nombre_hito,
            p_codigo_via, p_numero_tramo)
    returning "numeroReporte" into v_numero;

    return fn_consultar_incidencia(v_numero);
end;
$$;

-- listado: visitantes y guias ven las confirmadas y sus propios reportes;
-- instituciones y administradores ven todas
create or replace function fn_listar_incidencias(
    p_id_usuario integer default null,
    p_busqueda text default null,
    p_estado_confirmacion varchar default null,
    p_estado_reporte varchar default null,
    p_severidad varchar default null,
    p_codigo_via varchar default null,
    p_orden text default 'numeroReporte',
    p_direccion text default 'desc',
    p_limite integer default 10,
    p_pagina integer default 1
) returns table (
    "numeroReporte" integer,
    "tipoIncidencia" varchar,
    severidad varchar,
    "estadoConfirmacion" varchar,
    "estadoReporte" varchar,
    "fechaHoraDeteccion" timestamptz,
    "fechaVigente" timestamptz,
    afecta text,
    "codigoVia" varchar,
    "numeroTramo" integer,
    "nombreHito" varchar,
    "tipoReportante" varchar,
    "totalRegistros" bigint
)
language plpgsql stable security definer set search_path = public as $$
declare
    v_orden text := normalizar_orden(p_orden,
        array['numeroReporte', 'tipoIncidencia', 'severidad', 'estadoConfirmacion', 'estadoReporte',
              'fechaHoraDeteccion', 'fechaVigente', 'afecta'], 'numeroReporte');
    v_dir text := case when lower(p_direccion) = 'asc' then 'asc' else 'desc' end;
    v_limite integer := least(greatest(coalesce(p_limite, 10), 1), 100);
    v_ve_todo boolean := coalesce(tipo_usuario(p_id_usuario) in ('institucion', 'administrador'), false);
begin
    return query execute format($q$
        with base as (
            select i."numeroReporte", i."tipoIncidencia", i.severidad, i."estadoConfirmacion",
                   i."estadoReporte", i."fechaHoraDeteccion",
                   fecha_resolucion_vigente(i."numeroReporte") as "fechaVigente",
                   coalesce('Hito: ' || i."nombreHito",
                            'Via ' || v."nombreVia" || ' (tramo ' || i."numeroTramo" || ')') as afecta,
                   i."codigoVia", i."numeroTramo", i."nombreHito",
                   tipo_usuario(i."idUsuarioReporta") as "tipoReportante"
              from incidencia i
              left join via v on v."codigoVia" = i."codigoVia"
             where ($1 or i."estadoConfirmacion" = 'confirmado' or i."idUsuarioReporta" = $2)
               and ($3 is null or i."tipoIncidencia" ilike '%%' || $3 || '%%'
                               or i.narrativa ilike '%%' || $3 || '%%'
                               or i."nombreHito" ilike '%%' || $3 || '%%'
                               or v."nombreVia" ilike '%%' || $3 || '%%')
               and ($4 is null or i."estadoConfirmacion" = $4)
               and ($5 is null or i."estadoReporte" = $5)
               and ($6 is null or i.severidad = $6)
               and ($7 is null or i."codigoVia" = $7)
        )
        select b.*, count(*) over () from base b
         order by %I %s nulls last, "numeroReporte" desc
         limit $8 offset $9 $q$, v_orden, v_dir)
    using v_ve_todo, p_id_usuario, p_busqueda, p_estado_confirmacion, p_estado_reporte,
          p_severidad, p_codigo_via, v_limite, (greatest(coalesce(p_pagina, 1), 1) - 1) * v_limite;
end;
$$;

create or replace function fn_consultar_incidencia(p_numero integer)
returns jsonb
language plpgsql stable security definer set search_path = public as $$
declare
    v_resultado jsonb;
begin
    select to_jsonb(i)
           || jsonb_build_object(
                'tipoReportante', tipo_usuario(i."idUsuarioReporta"),
                'fechaVigente', fecha_resolucion_vigente(i."numeroReporte"),
                'vencida', i."estadoReporte" = 'activo'
                           and fecha_resolucion_vigente(i."numeroReporte") < now(),
                'institucionConfirma', (select "denominacionOficial" from institucion where rif = i."rifConfirma"),
                'institucionCierra', (select "denominacionOficial" from institucion where rif = i."rifCierra"),
                'nombreVia', (select "nombreVia" from via where "codigoVia" = i."codigoVia"),
                'prorrogas', coalesce((select jsonb_agg(jsonb_build_object(
                                          'nuevaFecha', p."nuevaFecha", 'justificacion', p.justificacion)
                                          order by p."nuevaFecha")
                                         from "prorrogaIncidencia" p
                                        where p."numeroReporte" = i."numeroReporte"), '[]'))
      into v_resultado
      from incidencia i
     where i."numeroReporte" = p_numero;

    if v_resultado is null then
        raise exception 'La incidencia % no existe', p_numero;
    end if;
    return v_resultado;
end;
$$;

-- quien reporto puede corregir su reporte mientras siga preliminar
create or replace function sp_actualizar_incidencia(
    p_id_usuario integer,
    p_numero integer,
    p_tipo_incidencia varchar default null,
    p_narrativa text default null,
    p_severidad varchar default null,
    p_fecha_estimada_resolucion timestamptz default null
) returns jsonb
language plpgsql security definer set search_path = public as $$
declare
    v_inc incidencia%rowtype;
begin
    select * into v_inc from incidencia where "numeroReporte" = p_numero for update;
    if not found then
        raise exception 'La incidencia % no existe', p_numero;
    end if;
    if v_inc."idUsuarioReporta" <> p_id_usuario then
        raise exception 'Solo quien reporto la incidencia % puede modificarla', p_numero;
    end if;
    if v_inc."estadoConfirmacion" <> 'preliminar' then
        raise exception 'La incidencia % ya fue confirmada por una institucion y no puede editarse', p_numero;
    end if;

    update incidencia
       set "tipoIncidencia" = coalesce(p_tipo_incidencia, "tipoIncidencia"),
           narrativa = coalesce(p_narrativa, narrativa),
           severidad = coalesce(p_severidad, severidad),
           "fechaEstimadaResolucion" = coalesce(p_fecha_estimada_resolucion, "fechaEstimadaResolucion")
     where "numeroReporte" = p_numero;

    return fn_consultar_incidencia(p_numero);
end;
$$;

-- eliminar: quien reporto mientras este preliminar, o un administrador
create or replace function sp_eliminar_incidencia(p_id_usuario integer, p_numero integer)
returns boolean
language plpgsql security definer set search_path = public as $$
declare
    v_inc incidencia%rowtype;
begin
    select * into v_inc from incidencia where "numeroReporte" = p_numero for update;
    if not found then
        raise exception 'La incidencia % no existe', p_numero;
    end if;

    if tipo_usuario(p_id_usuario) is distinct from 'administrador'
       and not (v_inc."idUsuarioReporta" = p_id_usuario and v_inc."estadoConfirmacion" = 'preliminar') then
        raise exception 'Solo quien reporto puede retirar su reporte mientras este preliminar';
    end if;

    delete from incidencia where "numeroReporte" = p_numero;
    return true;
end;
$$;

-- confirmar: una institucion valida el hecho y ratifica la severidad (RR-67)
create or replace function sp_confirmar_incidencia(
    p_id_usuario integer, p_numero integer, p_severidad varchar default null
) returns jsonb
language plpgsql security definer set search_path = public as $$
declare
    v_inc incidencia%rowtype;
    v_rif varchar;
begin
    select rif into v_rif from institucion where "idUsuario" = p_id_usuario;
    if v_rif is null then
        raise exception 'RR-67: solo una institucion puede confirmar incidencias';
    end if;

    select * into v_inc from incidencia where "numeroReporte" = p_numero for update;
    if not found then
        raise exception 'La incidencia % no existe', p_numero;
    end if;
    if v_inc."estadoConfirmacion" <> 'preliminar' then
        raise exception 'La incidencia % ya fue confirmada', p_numero;
    end if;

    update incidencia
       set "estadoConfirmacion" = 'confirmado',
           "estadoReporte" = 'activo',        -- RR-68 se valida en el trigger
           "rifConfirma" = v_rif,
           severidad = coalesce(p_severidad, severidad)
     where "numeroReporte" = p_numero;

    return fn_consultar_incidencia(p_numero);
end;
$$;

-- prorrogar con justificacion (RR-68, RR-70)
create or replace function sp_prorrogar_incidencia(
    p_id_usuario integer, p_numero integer, p_nueva_fecha timestamptz, p_justificacion text
) returns jsonb
language plpgsql security definer set search_path = public as $$
begin
    perform exigir_tipo_usuario(p_id_usuario, array['institucion'], 'prorrogar incidencias');

    if not exists (select 1 from incidencia where "numeroReporte" = p_numero) then
        raise exception 'La incidencia % no existe', p_numero;
    end if;

    insert into "prorrogaIncidencia" ("numeroReporte", "nuevaFecha", justificacion)
    values (p_numero, p_nueva_fecha, p_justificacion);

    return fn_consultar_incidencia(p_numero);
end;
$$;

-- cierre formal, exclusivo de la autoridad institucional (RR-69)
create or replace function sp_cerrar_incidencia(p_id_usuario integer, p_numero integer)
returns jsonb
language plpgsql security definer set search_path = public as $$
declare
    v_estado varchar;
    v_rif varchar;
begin
    select rif into v_rif from institucion where "idUsuario" = p_id_usuario;
    if v_rif is null then
        raise exception 'RR-69: solo una institucion puede cerrar incidencias';
    end if;

    select "estadoReporte" into v_estado
      from incidencia where "numeroReporte" = p_numero for update;
    if not found then
        raise exception 'La incidencia % no existe', p_numero;
    end if;
    if v_estado is distinct from 'activo' then
        raise exception 'Solo se puede cerrar una incidencia confirmada y activa (estado actual: %)',
                        coalesce(v_estado, 'preliminar');
    end if;

    update incidencia
       set "estadoReporte" = 'resuelto',
           "rifCierra" = v_rif
     where "numeroReporte" = p_numero;

    return fn_consultar_incidencia(p_numero);
end;
$$;

-- =====================================================================
-- CONSULTAS DE LA PLATAFORMA Y REPORTES
-- =====================================================================

-- Consulta 6 del enunciado: paradas disponibles a lo largo de una ruta y si
-- sus vias adyacentes estan operativas sin incidencias. Incluye las paradas
-- que son etapa de la ruta y las cercanas a los hitos de la ruta.
create or replace function fn_paradas_por_ruta(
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
language plpgsql stable security definer set search_path = public as $$
begin
    return query
    with paradas_ruta as (
        select e."numeroSecuencia", 'etapa de la ruta'::text as relacion,
               e."codigoOficial", 0::numeric as distancia
          from etapa e
         where e."nombreEstadoRuta" = p_estado
           and e."nombreMunicipioRuta" = p_municipio
           and e."nombreRuta" = p_ruta
           and e."codigoOficial" is not null
        union all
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

-- paradas cercanas a una posicion (recomendador y tiempo desde la posicion actual)
create or replace function fn_paradas_cercanas(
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
language plpgsql stable security definer set search_path = public as $$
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

-- reporte del observatorio de infraestructura: incidencias por via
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

create or replace function fn_reporte_incidencias_via()
returns setof "reporteIncidenciasVia"
language sql stable security definer set search_path = public as $$
    select * from "reporteIncidenciasVia"
     order by "activasCriticas" desc, activas desc, "nombreVia";
$$;

-- reporte de la red de transporte por modalidad
create or replace function fn_reporte_paradas_modalidad()
returns table (
    "modalidadTrans" varchar,
    "totalParadas" bigint,
    activas bigint,
    "enMantenimiento" bigint,
    "fueraDeServicio" bigint,
    "accesibilidadAlta" bigint,
    "tarifaPromedio" numeric,
    "frecuenciaPromedio" numeric
)
language sql stable security definer set search_path = public as $$
    select p."modalidadTrans",
           count(*),
           count(*) filter (where p."disponibilidadOperativa" = 'activa'),
           count(*) filter (where p."disponibilidadOperativa" = 'enMantenimiento'),
           count(*) filter (where p."disponibilidadOperativa" = 'fueraDeServicio'),
           count(*) filter (where p."nivelAccesibilidad" = 'alto'),
           round(avg(p."tarifaBasica"), 2),
           round(avg(p."frecuenciaPaso"), 1)
      from "paradaTransporte" p
     group by p."modalidadTrans"
     order by count(*) desc;
$$;

-- RR-68: incidencias activas vencidas, para que la institucion las prorrogue o cierre
create or replace function fn_incidencias_vencidas(p_id_usuario integer)
returns table (
    "numeroReporte" integer,
    "tipoIncidencia" varchar,
    severidad varchar,
    "fechaVigente" timestamptz,
    "diasVencida" integer,
    afecta text,
    "rifConfirma" varchar
)
language plpgsql stable security definer set search_path = public as $$
begin
    perform exigir_tipo_usuario(p_id_usuario, array['institucion', 'administrador'],
                                'consultar incidencias vencidas');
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
