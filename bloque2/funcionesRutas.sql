-- CRUD de Rutas, Etapas, Recorridos y Visitas a Hitos (HU-29 a HU-35)

drop function if exists sp_crear_ruta_completa(varchar, varchar, varchar, integer, time, varchar, varchar, varchar, varchar, jsonb, text[], text[]);
drop function if exists fn_consultar_ruta_detalle(varchar, varchar, varchar);
drop function if exists fn_itinerario_ruta(varchar, varchar, varchar);
drop function if exists sp_actualizar_ruta(varchar, varchar, varchar, integer, time, varchar);
drop function if exists sp_reemplazar_etapas_ruta(varchar, varchar, varchar, jsonb);
drop function if exists sp_eliminar_ruta(varchar, varchar, varchar);
drop function if exists sp_registrar_recorrido(varchar, varchar, varchar, varchar, varchar, date, varchar);
drop function if exists sp_completar_recorrido(integer);
drop function if exists sp_registrar_visita_hito(varchar, varchar, varchar, varchar, varchar, varchar, timestamp);

-- Crear ruta fija o dinamica completa con etapas y categorias (HU-29, HU-30, P04)
create or replace function sp_crear_ruta_completa(
    p_estado           varchar(60),
    p_municipio        varchar(60),
    p_nombre_ruta      varchar(120),
    p_duracion         integer,
    p_horario_inicio   time,
    p_nivel_dificultad varchar(20),
    p_tipo_ruta        varchar(15),
    p_tipo_doc         varchar(10),
    p_num_doc          varchar(20),
    p_etapas           jsonb,
    p_categorias       text[] default '{}',
    p_preferencias     text[] default '{}'
)
returns text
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
        raise exception 'La ruta "%" ya existe en %, %.', p_nombre_ruta, p_municipio, p_estado;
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

    return 'Ruta "' || p_nombre_ruta || '" creada exitosamente.';
end;
$$;

-- Consultar ficha integral de una ruta (HU-32, Pantalla P05)
create or replace function fn_consultar_ruta_detalle(
    p_estado      varchar(60),
    p_municipio   varchar(60),
    p_nombre_ruta varchar(120)
)
returns table (
    "nombreEstado"          varchar(60),
    "nombreMunicipio"       varchar(60),
    "nombreRuta"            varchar(120),
    "duracionEstimada"      integer,
    "mejorHorarioInicio"    time,
    "nivelDificultad"       varchar(20),
    "tipoRuta"              varchar(15),
    categorias              text,
    "calificacionPromedio"  numeric(4,2),
    "seguridadPromedio"     numeric(4,2),
    "cantidadEvaluaciones"  bigint,
    "recorridosCompletados" bigint
)
language sql
stable
as $$
    with cat_agg as (
        select "nombreEstado", "nombreMunicipio", "nombreRuta",
               string_agg("nombreCategoria", ', ' order by "nombreCategoria") as categorias
        from "categoriaTematica"
        where "nombreEstado" = p_estado
          and "nombreMunicipio" = p_municipio
          and "nombreRuta" = p_nombre_ruta
        group by "nombreEstado", "nombreMunicipio", "nombreRuta"
    ),
    eval_agg as (
        select "nombreEstadoRuta", "nombreMunicipioRuta", "nombreRuta",
               round(avg(calificacion), 2)::numeric(4,2) as prom_calif,
               round(avg("indiceSeguridad"), 2)::numeric(4,2) as prom_seg,
               count(*) as cant_eval
        from evaluacion
        where "nombreEstadoRuta" = p_estado
          and "nombreMunicipioRuta" = p_municipio
          and "nombreRuta" = p_nombre_ruta
        group by "nombreEstadoRuta", "nombreMunicipioRuta", "nombreRuta"
    ),
    rec_agg as (
        select "nombreEstadoRuta", "nombreMunicipioRuta", "nombreRuta",
               count(*) filter (where "estadoRecorrido" = 'completado') as rec_comp
        from recorrido
        where "nombreEstadoRuta" = p_estado
          and "nombreMunicipioRuta" = p_municipio
          and "nombreRuta" = p_nombre_ruta
        group by "nombreEstadoRuta", "nombreMunicipioRuta", "nombreRuta"
    )
    select
        r."nombreEstado",
        r."nombreMunicipio",
        r."nombreRuta",
        r."duracionEstimada",
        r."mejorHorarioInicio",
        r."nivelDificultad",
        r."tipoRuta",
        ca.categorias,
        coalesce(ea.prom_calif, 0.00) as "calificacionPromedio",
        coalesce(ea.prom_seg, 0.00)   as "seguridadPromedio",
        coalesce(ea.cant_eval, 0)     as "cantidadEvaluaciones",
        coalesce(ra.rec_comp, 0)      as "recorridosCompletados"
    from ruta r
    left join cat_agg ca
        on ca."nombreEstado" = r."nombreEstado"
       and ca."nombreMunicipio" = r."nombreMunicipio"
       and ca."nombreRuta" = r."nombreRuta"
    left join eval_agg ea
        on ea."nombreEstadoRuta" = r."nombreEstado"
       and ea."nombreMunicipioRuta" = r."nombreMunicipio"
       and ea."nombreRuta" = r."nombreRuta"
    left join rec_agg ra
        on ra."nombreEstadoRuta" = r."nombreEstado"
       and ra."nombreMunicipioRuta" = r."nombreMunicipio"
       and ra."nombreRuta" = r."nombreRuta"
    where r."nombreEstado" = p_estado
      and r."nombreMunicipio" = p_municipio
      and r."nombreRuta" = p_nombre_ruta;
$$;

-- Consultar itinerario paso a paso con cursor y tiempos acumulados (HU-32, HU-68-C, P05)
create or replace function fn_itinerario_ruta(
    p_estado      varchar(60),
    p_municipio   varchar(60),
    p_nombre_ruta varchar(120)
)
returns table (
    numero_secuencia   integer,
    tipo_paso          varchar(20),
    nombre_punto       varchar(150),
    via_acceso         varchar(120),
    modo_transporte    varchar(30),
    minutos_tramo      integer,
    minutos_acumulados integer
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

-- Actualizar metadatos de una ruta (HU-33, Pantalla P04)
create or replace function sp_actualizar_ruta(
    p_estado           varchar(60),
    p_municipio        varchar(60),
    p_nombre_ruta      varchar(120),
    p_duracion         integer,
    p_horario_inicio   time,
    p_nivel_dificultad varchar(20)
)
returns text
language plpgsql
as $$
begin
    update ruta
    set "duracionEstimada"   = p_duracion,
        "mejorHorarioInicio" = p_horario_inicio,
        "nivelDificultad"    = p_nivel_dificultad
    where "nombreEstado" = p_estado
      and "nombreMunicipio" = p_municipio
      and "nombreRuta" = p_nombre_ruta;

    if not found then
        raise exception 'No se encontro la ruta "%" en %, %.', p_nombre_ruta, p_municipio, p_estado;
    end if;

    return 'Ruta "' || p_nombre_ruta || '" actualizada correctamente.';
end;
$$;

-- Modificar la secuencia ordenada de etapas de una ruta (HU-31, Pantalla P04)
create or replace function sp_reemplazar_etapas_ruta(
    p_estado      varchar(60),
    p_municipio   varchar(60),
    p_nombre_ruta varchar(120),
    p_etapas      jsonb
)
returns text
language plpgsql
as $$
declare
    v_etapa jsonb;
begin
    if not exists (
        select 1 from ruta
        where "nombreEstado" = p_estado
          and "nombreMunicipio" = p_municipio
          and "nombreRuta" = p_nombre_ruta
    ) then
        raise exception 'No existe la ruta "%" en %, %.', p_nombre_ruta, p_municipio, p_estado;
    end if;

    delete from etapa
    where "nombreEstadoRuta" = p_estado
      and "nombreMunicipioRuta" = p_municipio
      and "nombreRuta" = p_nombre_ruta;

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

    return 'Secuencia de etapas de "' || p_nombre_ruta || '" actualizada.';
end;
$$;

-- Eliminar una ruta obsoleta (HU-34)
create or replace function sp_eliminar_ruta(
    p_estado      varchar(60),
    p_municipio   varchar(60),
    p_nombre_ruta varchar(120)
)
returns text
language plpgsql
as $$
begin
    delete from ruta
    where "nombreEstado" = p_estado
      and "nombreMunicipio" = p_municipio
      and "nombreRuta" = p_nombre_ruta;

    if not found then
        raise exception 'No existe la ruta "%" en %, %.', p_nombre_ruta, p_municipio, p_estado;
    end if;

    return 'Ruta "' || p_nombre_ruta || '" eliminada del catalogo.';
end;
$$;

-- Registrar inicio o finalizacion de recorrido de una ruta (HU-35, Pantalla P05)
create or replace function sp_registrar_recorrido(
    p_tipo_doc         varchar(10),
    p_num_doc          varchar(20),
    p_estado_ruta      varchar(60),
    p_municipio_ruta   varchar(60),
    p_nombre_ruta      varchar(120),
    p_fecha            date default current_date,
    p_estado_recorrido varchar(15) default 'completado'
)
returns integer
language plpgsql
as $$
declare
    v_codigo integer;
begin
    insert into recorrido (
        "fechaRealizacion", "estadoRecorrido",
        "tipoDocumento", "numeroDocumento",
        "nombreEstadoRuta", "nombreMunicipioRuta", "nombreRuta"
    ) values (
        p_fecha, p_estado_recorrido,
        p_tipo_doc, p_num_doc,
        p_estado_ruta, p_municipio_ruta, p_nombre_ruta
    )
    returning "codigoRecorrido" into v_codigo;

    return v_codigo;
end;
$$;

-- Marcar un recorrido en curso como completado (HU-35)
create or replace function sp_completar_recorrido(
    p_codigo_recorrido integer
)
returns text
language plpgsql
as $$
begin
    update recorrido
    set "estadoRecorrido" = 'completado'
    where "codigoRecorrido" = p_codigo_recorrido;

    if not found then
        raise exception 'No existe el recorrido con codigo %.', p_codigo_recorrido;
    end if;

    return 'Recorrido #' || p_codigo_recorrido || ' marcado como completado.';
end;
$$;

-- Registrar visita de un visitante a un hito (habilita evaluacion RR-38)
create or replace function sp_registrar_visita_hito(
    p_tipo_doc       varchar(10),
    p_num_doc        varchar(20),
    p_estado_hito    varchar(60),
    p_municipio_hito varchar(60),
    p_parroquia      varchar(60),
    p_nombre_hito    varchar(120),
    p_fecha_hora     timestamp default (current_timestamp at time zone 'America/Caracas')
)
returns text
language plpgsql
as $$
begin
    insert into "visitaHito" (
        "tipoDocumento", "numeroDocumento", "fechaHora",
        "nombreEstadoHito", "nombreMunicipioHito", "nombreParroquia", "nombreHito"
    ) values (
        p_tipo_doc, p_num_doc, p_fecha_hora,
        p_estado_hito, p_municipio_hito, p_parroquia, p_nombre_hito
    );

    return 'Visita al hito "' || p_nombre_hito || '" registrada exitosamente.';
end;
$$;
