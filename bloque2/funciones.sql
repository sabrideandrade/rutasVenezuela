-- LIMPIEZA PREVIA PARA RE-EJECUCION LIMPIA

drop procedure if exists sp_crear_ruta_completa(varchar, varchar, varchar, integer, time, varchar, varchar, varchar, varchar, jsonb, text[], text[]);
drop procedure if exists sp_canjear_credencial(varchar, varchar);
drop function if exists fn_buscar_rutas(varchar, varchar, varchar, varchar, varchar, varchar, varchar, varchar, integer, integer);
drop function if exists fn_itinerario_ruta(varchar, varchar, varchar);
drop function if exists fn_ranking_rutas(varchar, varchar, integer);

-- PROCEDIMIENTO ALMACENADO 1: sp_crear_ruta_completa
-- Crea una ruta completa (Ruta + Subtipo + Etapas + Categorias + Preferencias)
-- en una unica operacion atomica e idempotente.

create or replace procedure sp_crear_ruta_completa(
    p_estado           varchar(60),
    p_municipio        varchar(80),
    p_nombre_ruta      varchar(120),
    p_duracion         integer,
    p_horario_inicio   time,
    p_nivel_dificultad varchar(20),
    p_tipo_ruta        varchar(15),
    p_tipo_doc         varchar(15),
    p_num_doc          varchar(25),
    p_etapas           jsonb,
    p_categorias       text[] default '{}',
    p_preferencias     text[] default '{}'
)
language plpgsql
as $$
declare
    v_etapa jsonb;
    v_cat   text;
    v_pref  text;
begin
    if exists (
        select 1 from ruta
        where "nombreEstado" = p_estado
          and "nombreMunicipio" = p_municipio
          and "nombreRuta" = p_nombre_ruta
    ) then
        return;
    end if;

    insert into ruta (
        "nombreEstado", "nombreMunicipio", "nombreRuta",
        "duracionEstimada", "mejorHorarioInicio", "nivelDificultad", "tipoRuta"
    ) values (
        p_estado, p_municipio, p_nombre_ruta,
        p_duracion, p_horario_inicio, p_nivel_dificultad, p_tipo_ruta
    );

    if p_tipo_ruta = 'fija' then
        insert into "rutaFija" ("nombreEstado", "nombreMunicipio", "nombreRuta")
        values (p_estado, p_municipio, p_nombre_ruta);
    elsif p_tipo_ruta = 'dinamica' then
        insert into "rutaDinamica" (
            "nombreEstado", "nombreMunicipio", "nombreRuta",
            "tipoDocumento", "numeroDocumento"
        ) values (
            p_estado, p_municipio, p_nombre_ruta,
            p_tipo_doc, p_num_doc
        );
    end if;

    for v_etapa in select * from jsonb_array_elements(p_etapas)
    loop
        insert into etapa (
            "nombreEstadoRuta", "nombreMunicipioRuta", "nombreRuta",
            "numeroSecuencia", "modoTransporte", "tiempoDesdeAnterior",
            "nombreEstadoHito", "nombreMunicipioHito", "nombreParroquia", "nombreHito",
            "codigoOficial", "codigoVia"
        ) values (
            p_estado, p_municipio, p_nombre_ruta,
            (v_etapa->>'numeroSecuencia')::integer,
            v_etapa->>'modoTransporte',
            (v_etapa->>'tiempoDesdeAnterior')::integer,
            v_etapa->>'nombreEstadoHito',
            v_etapa->>'nombreMunicipioHito',
            v_etapa->>'nombreParroquia',
            v_etapa->>'nombreHito',
            v_etapa->>'codigoOficial',
            v_etapa->>'codigoVia'
        );
    end loop;

    foreach v_cat in array p_categorias
    loop
        insert into "categoriaTematica" ("nombreEstado", "nombreMunicipio", "nombreRuta", "nombreCategoria")
        values (p_estado, p_municipio, p_nombre_ruta, v_cat);
    end loop;

    foreach v_pref in array p_preferencias
    loop
        insert into "preferenciaTransporte" (
            "nombreEstado", "nombreMunicipio", "nombreRuta", "preferenciaTransporte"
        ) values (
            p_estado, p_municipio, p_nombre_ruta, v_pref
        );
    end loop;
end;
$$;

-- PROCEDIMIENTO ALMACENADO 2: sp_canjear_credencial (HU-51 / Pantalla P06)
-- Ejecuta el canje unico de una credencial usando la hora oficial de Venezuela
-- (UTC-4) para evitar desfases con el reloj UTC de Supabase.

create or replace procedure sp_canjear_credencial(
    p_codigo            varchar(30),
    p_id_usuario_valida varchar(40)
)
language plpgsql
as $$
declare
    v_estado_actual varchar(20);
begin
    select "estadoPase" into v_estado_actual
    from credencial
    where "codigoVerificacion" = p_codigo
    for update;

    if not found then
        raise exception 'No existe la credencial con codigo "%".', p_codigo;
    end if;

    if v_estado_actual <> 'emitido' then
        raise exception 'La credencial "%" no puede canjearse porque su estado es "%".',
            p_codigo, v_estado_actual;
    end if;

    update credencial
    set "estadoPase"      = 'canjeado',
        "idUsuarioValida" = p_id_usuario_valida,
        "fechaHoraCanje"  = (current_timestamp at time zone 'America/Caracas')
    where "codigoVerificacion" = p_codigo;
end;
$$;


-- FUNCION ALMACENADA 1: fn_buscar_rutas
-- Motor de busqueda de rutas con filtros, ordenamiento dinamico y paginado.

create or replace function fn_buscar_rutas(
    p_texto       varchar default null,
    p_estado      varchar default null,
    p_municipio   varchar default null,
    p_categoria   varchar default null,
    p_dificultad  varchar default null,
    p_tipo_ruta   varchar default null,
    p_ordenar_por varchar default 'nombreRuta',
    p_direccion   varchar default 'asc',
    p_pagina      integer default 1,
    p_tamano      integer default 10
)
returns table (
    "nombreEstado"         varchar(60),
    "nombreMunicipio"      varchar(80),
    "nombreRuta"           varchar(120),
    "duracionEstimada"     integer,
    "mejorHorarioInicio"   time,
    "nivelDificultad"      varchar(20),
    "tipoRuta"             varchar(15),
    categorias             text,
    "calificacionPromedio" numeric(4,2),
    "totalRegistros"       bigint
)
language plpgsql
stable
as $$
declare
    v_columna   text;
    v_direccion text;
begin
    if p_ordenar_por in ('nombreRuta', 'nombreEstado', 'nombreMunicipio',
                         'duracionEstimada', 'nivelDificultad', 'tipoRuta') then
        v_columna := p_ordenar_por;
    else
        v_columna := 'nombreRuta';
    end if;

    if lower(p_direccion) = 'desc' then
        v_direccion := 'desc';
    else
        v_direccion := 'asc';
    end if;

    if p_pagina is null or p_pagina < 1 then
        p_pagina := 1;
    end if;

    if p_tamano is null or p_tamano < 1 then
        p_tamano := 10;
    end if;

    return query execute format(
        'select
            r."nombreEstado",
            r."nombreMunicipio",
            r."nombreRuta",
            r."duracionEstimada",
            r."mejorHorarioInicio",
            r."nivelDificultad",
            r."tipoRuta",
            (select string_agg(ct."nombreCategoria", '', '' order by ct."nombreCategoria")
             from "categoriaTematica" ct
             where ct."nombreEstado" = r."nombreEstado"
               and ct."nombreMunicipio" = r."nombreMunicipio"
               and ct."nombreRuta" = r."nombreRuta") as categorias,
            coalesce((select round(avg(e.calificacion), 2)
                      from evaluacion e
                      where e."nombreEstadoRuta" = r."nombreEstado"
                        and e."nombreMunicipioRuta" = r."nombreMunicipio"
                        and e."nombreRuta" = r."nombreRuta"), 0.00) as "calificacionPromedio",
            count(*) over () as "totalRegistros"
         from ruta r
         where ($1 is null or r."nombreRuta" ilike ''%%'' || $1 || ''%%'')
           and ($2 is null or r."nombreEstado" = $2)
           and ($3 is null or r."nombreMunicipio" = $3)
           and ($4 is null or exists (
                select 1 from "categoriaTematica" ct
                where ct."nombreEstado" = r."nombreEstado"
                  and ct."nombreMunicipio" = r."nombreMunicipio"
                  and ct."nombreRuta" = r."nombreRuta"
                  and ct."nombreCategoria" = $4))
           and ($5 is null or r."nivelDificultad" = $5)
           and ($6 is null or r."tipoRuta" = $6)
         order by r.%I %s
         limit $7 offset $8',
        v_columna, v_direccion)
    using p_texto, p_estado, p_municipio, p_categoria, p_dificultad, p_tipo_ruta,
          p_tamano, (p_pagina - 1) * p_tamano;
end;
$$;


-- FUNCION ALMACENADA 2 (Pantalla P05 - Cursor): fn_itinerario_ruta
-- Recorre las etapas de una ruta mediante un cursor FOR y acumula el tiempo
-- estimado de llegada desde el punto de inicio (HU-32 / HU-68-C).

create or replace function fn_itinerario_ruta(
    p_estado      varchar(60),
    p_municipio   varchar(80),
    p_nombre_ruta varchar(120)
)
returns table (
    numero_secuencia      integer,
    tipo_paso             varchar(20),
    nombre_punto          varchar(150),
    via_acceso            varchar(120),
    modo_transporte       varchar(30),
    minutos_tramo         integer,
    minutos_acumulados    integer
)
language plpgsql
stable
as $$
declare
    r_etapa     record;
    v_acumulado integer := 0;
begin
    for r_etapa in
        select
            e."numeroSecuencia"     as seq,
            e."nombreHito"          as hito,
            pt."nombreParada"       as parada,
            v."nombreVia"           as via,
            e."modoTransporte"      as modo,
            coalesce(e."tiempoDesdeAnterior", 0) as mins
        from etapa e
        left join "paradaTransporte" pt
            on pt."codigoOficial" = e."codigoOficial"
        left join via v
            on v."codigoVia" = e."codigoVia"
        where e."nombreEstadoRuta" = p_estado
          and e."nombreMunicipioRuta" = p_municipio
          and e."nombreRuta" = p_nombre_ruta
        order by e."numeroSecuencia" asc
    loop
        v_acumulado := v_acumulado + r_etapa.mins;

        numero_secuencia   := r_etapa.seq;
        tipo_paso          := case when r_etapa.hito is not null then 'Hito' else 'Parada' end;
        nombre_punto       := coalesce(r_etapa.hito, r_etapa.parada);
        via_acceso         := coalesce(r_etapa.via, 'Inicio del recorrido');
        modo_transporte    := coalesce(r_etapa.modo, 'Punto de partida');
        minutos_tramo      := r_etapa.mins;
        minutos_acumulados := v_acumulado;

        return next;
    end loop;
end;
$$;


-- FUNCION ALMACENADA 3 (Reporte REP04 / Pantalla P08): fn_ranking_rutas
-- Genera el ranking de rutas por calidad, seguridad y recorridos completados
-- (HU-79-R), pre-agregando metricas para evitar duplicacion de filas.

create or replace function fn_ranking_rutas(
    p_estado    varchar(60) default null,
    p_categoria varchar(60) default null,
    p_min_eval  integer     default 0
)
returns table (
    "nombreRuta"            varchar(120),
    "nombreEstado"          varchar(60),
    "nombreMunicipio"       varchar(80),
    "tipoRuta"              varchar(15),
    "nivelDificultad"       varchar(20),
    "cantidadEvaluaciones"  bigint,
    "promedioCalificacion"  numeric(4,2),
    "promedioSeguridad"     numeric(4,2),
    "recorridosCompletados" bigint
)
language sql
stable
as $$
    with stats_eval as (
        select
            "nombreEstadoRuta",
            "nombreMunicipioRuta",
            "nombreRuta",
            count(*) as cant_eval,
            round(avg(calificacion), 2) as prom_calif,
            round(avg("indiceSeguridad"), 2) as prom_seg
        from evaluacion
        where "nombreRuta" is not null
        group by "nombreEstadoRuta", "nombreMunicipioRuta", "nombreRuta"
    ),
    stats_rec as (
        select
            "nombreEstadoRuta",
            "nombreMunicipioRuta",
            "nombreRuta",
            count(*) filter (where "estadoRecorrido" = 'completado') as rec_comp
        from recorrido
        group by "nombreEstadoRuta", "nombreMunicipioRuta", "nombreRuta"
    )
    select
        r."nombreRuta",
        r."nombreEstado",
        r."nombreMunicipio",
        r."tipoRuta",
        r."nivelDificultad",
        coalesce(se.cant_eval, 0)      as "cantidadEvaluaciones",
        coalesce(se.prom_calif, 0.00)  as "promedioCalificacion",
        coalesce(se.prom_seg, 0.00)    as "promedioSeguridad",
        coalesce(sr.rec_comp, 0)       as "recorridosCompletados"
    from ruta r
    left join stats_eval se
        on se."nombreEstadoRuta" = r."nombreEstado"
       and se."nombreMunicipioRuta" = r."nombreMunicipio"
       and se."nombreRuta" = r."nombreRuta"
    left join stats_rec sr
        on sr."nombreEstadoRuta" = r."nombreEstado"
       and sr."nombreMunicipioRuta" = r."nombreMunicipio"
       and sr."nombreRuta" = r."nombreRuta"
    where (p_estado is null or r."nombreEstado" = p_estado)
      and (
          p_categoria is null
          or exists (
              select 1 from "categoriaTematica" ct
              where ct."nombreEstado" = r."nombreEstado"
                and ct."nombreMunicipio" = r."nombreMunicipio"
                and ct."nombreRuta" = r."nombreRuta"
                and ct."nombreCategoria" = p_categoria
          )
      )
      and coalesce(se.cant_eval, 0) >= p_min_eval
    order by "promedioCalificacion" desc, "promedioSeguridad" desc, "cantidadEvaluaciones" desc;
$$;
