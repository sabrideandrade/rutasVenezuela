-- Gestion de Evaluaciones de Rutas e Hitos (HU-40 a HU-43)
-- Nota: Evaluacion no posee funcion UPDATE porque las resenas son inmutables.
drop function if exists sp_registrar_evaluacion_ruta(varchar, varchar, varchar, varchar, varchar, integer, integer, text);
drop function if exists sp_registrar_evaluacion_hito(varchar, varchar, varchar, varchar, varchar, varchar, integer, integer, text);
drop function if exists fn_consultar_evaluaciones(varchar, varchar, varchar, varchar, varchar);
drop function if exists sp_eliminar_evaluacion(integer);

-- Registrar evaluacion sobre una ruta completada (HU-40, Pantalla P05)
create or replace function sp_registrar_evaluacion_ruta(
    p_tipo_doc         varchar(10),
    p_num_doc          varchar(20),
    p_estado_ruta      varchar(60),
    p_municipio_ruta   varchar(60),
    p_nombre_ruta      varchar(120),
    p_calificacion     integer,
    p_indice_seguridad integer,
    p_opinion          text
)
returns integer
language plpgsql
as $$
declare
    v_codigo_resena integer;
begin
    insert into evaluacion (
        calificacion, "indiceSeguridad", "fechaEmision", opinion,
        "verificacionRecorrido", "tipoDocumento", "numeroDocumento",
        "nombreEstadoRuta", "nombreMunicipioRuta", "nombreRuta"
    ) values (
        p_calificacion, p_indice_seguridad,
        (current_timestamp at time zone 'America/Caracas')::date,
        p_opinion, true, p_tipo_doc, p_num_doc,
        p_estado_ruta, p_municipio_ruta, p_nombre_ruta
    )
    returning "codigoResena" into v_codigo_resena;

    return v_codigo_resena;
end;
$$;

-- Registrar evaluacion sobre un hito visitado (HU-41)
create or replace function sp_registrar_evaluacion_hito(
    p_tipo_doc         varchar(10),
    p_num_doc          varchar(20),
    p_estado_hito      varchar(60),
    p_municipio_hito   varchar(60),
    p_parroquia        varchar(60),
    p_nombre_hito      varchar(120),
    p_calificacion     integer,
    p_indice_seguridad integer,
    p_opinion          text
)
returns integer
language plpgsql
as $$
declare
    v_codigo_resena integer;
begin
    insert into evaluacion (
        calificacion, "indiceSeguridad", "fechaEmision", opinion,
        "verificacionRecorrido", "tipoDocumento", "numeroDocumento",
        "nombreEstadoHito", "nombreMunicipioHito", "nombreParroquia", "nombreHito"
    ) values (
        p_calificacion, p_indice_seguridad,
        (current_timestamp at time zone 'America/Caracas')::date,
        p_opinion, true, p_tipo_doc, p_num_doc,
        p_estado_hito, p_municipio_hito, p_parroquia, p_nombre_hito
    )
    returning "codigoResena" into v_codigo_resena;

    return v_codigo_resena;
end;
$$;

-- Consultar evaluaciones de una ruta o de un hito (HU-42, HU-69-C, Pantalla P05)
create or replace function fn_consultar_evaluaciones(
    p_tipo_objetivo varchar(10),
    p_estado        varchar(60),
    p_municipio     varchar(60),
    p_nombre_obj    varchar(120),
    p_parroquia     varchar(60) default null
)
returns table (
    "codigoResena"          integer,
    "tipoDocumento"         varchar(10),
    "numeroDocumento"       varchar(20),
    calificacion            integer,
    "indiceSeguridad"       integer,
    "fechaEmision"          date,
    opinion                 text,
    "verificacionRecorrido" boolean
)
language sql
stable
as $$
    select
        e."codigoResena",
        e."tipoDocumento",
        e."numeroDocumento",
        e.calificacion,
        e."indiceSeguridad",
        e."fechaEmision",
        e.opinion,
        e."verificacionRecorrido"
    from evaluacion e
    where (
        lower(p_tipo_objetivo) = 'ruta'
        and e."nombreEstadoRuta" = p_estado
        and e."nombreMunicipioRuta" = p_municipio
        and e."nombreRuta" = p_nombre_obj
    )
    or (
        lower(p_tipo_objetivo) = 'hito'
        and e."nombreEstadoHito" = p_estado
        and e."nombreMunicipioHito" = p_municipio
        and e."nombreParroquia" = p_parroquia
        and e."nombreHito" = p_nombre_obj
    )
    order by e."fechaEmision" desc, e."codigoResena" desc;
$$;

-- Eliminar evaluacion inapropiada o fraudulenta - solo Administrador (HU-43)
create or replace function sp_eliminar_evaluacion(
    p_codigo_resena integer
)
returns text
language plpgsql
as $$
begin
    delete from evaluacion
    where "codigoResena" = p_codigo_resena;

    if not found then
        raise exception 'No existe la evaluacion con codigo %.', p_codigo_resena;
    end if;

    return 'Evaluacion #' || p_codigo_resena || ' eliminada.';
end;
$$;
