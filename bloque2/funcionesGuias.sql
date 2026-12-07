-- Gestion de Guias Turisticos adscritos a Rutas (HU-36 a HU-39)

drop function if exists sp_asignar_guia_ruta(varchar, varchar, varchar, varchar, varchar);
drop function if exists fn_consultar_guias_ruta(varchar, varchar, varchar);
drop function if exists sp_actualizar_guia_ruta(varchar, varchar, varchar, varchar, varchar, varchar, varchar);
drop function if exists sp_desvincular_guia_ruta(varchar, varchar, varchar, varchar, varchar);

-- Asignar un guia certificado a una ruta (HU-36, Pantalla P04)
create or replace function sp_asignar_guia_ruta(
    p_rtn             varchar(20),
    p_codigo_licencia varchar(30),
    p_estado_ruta     varchar(60),
    p_municipio_ruta  varchar(60),
    p_nombre_ruta     varchar(120)
)
returns text
language plpgsql
as $$
begin
    insert into "guiaRuta" (
        rtn, "codigoLicencia", "nombreEstado", "nombreMunicipio", "nombreRuta"
    ) values (
        p_rtn, p_codigo_licencia, p_estado_ruta, p_municipio_ruta, p_nombre_ruta
    );

    return 'Guia asignado exitosamente a la ruta "' || p_nombre_ruta || '".';
end;
$$;

-- Consultar los guias disponibles para una ruta con su perfil completo (HU-37, Pantalla P05)
create or replace function fn_consultar_guias_ruta(
    p_estado_ruta    varchar(60),
    p_municipio_ruta varchar(60),
    p_nombre_ruta    varchar(120)
)
returns table (
    rtn                   varchar(20),
    "codigoLicencia"      varchar(30),
    "nombreCompleto"      varchar(120),
    "acreditacionOficial" varchar(80),
    "aniosTrayectoria"    integer,
    "tarifaHoraria"       numeric(10,2),
    "zonaGeografica"      varchar(100),
    especialidades        text,
    idiomas               text
)
language sql
stable
as $$
    with esp_agg as (
        select rtn, "codigoLicencia",
               string_agg(especialidad, ', ' order by especialidad) as especialidades
        from "especialidadGuia"
        group by rtn, "codigoLicencia"
    ),
    idi_agg as (
        select rtn, "codigoLicencia",
               string_agg(idioma, ', ' order by idioma) as idiomas
        from "idiomaGuia"
        group by rtn, "codigoLicencia"
    )
    select
        g.rtn,
        g."codigoLicencia",
        g."nombreCompleto",
        g."acreditacionOficial",
        g."aniosTrayectoria",
        g."tarifaHoraria",
        g."zonaGeografica",
        ea.especialidades,
        ia.idiomas
    from "guiaRuta" gr
    join guia g
        on g.rtn = gr.rtn
       and g."codigoLicencia" = gr."codigoLicencia"
    left join esp_agg ea
        on ea.rtn = g.rtn
       and ea."codigoLicencia" = g."codigoLicencia"
    left join idi_agg ia
        on ia.rtn = g.rtn
       and ia."codigoLicencia" = g."codigoLicencia"
    where gr."nombreEstado" = p_estado_ruta
      and gr."nombreMunicipio" = p_municipio_ruta
      and gr."nombreRuta" = p_nombre_ruta
    order by g."aniosTrayectoria" desc, g."nombreCompleto" asc;
$$;

-- Actualizar la asignacion de un guia en una ruta (HU-38)
create or replace function sp_actualizar_guia_ruta(
    p_rtn_actual      varchar(20),
    p_licencia_actual varchar(30),
    p_rtn_nuevo       varchar(20),
    p_licencia_nueva  varchar(30),
    p_estado_ruta     varchar(60),
    p_municipio_ruta  varchar(60),
    p_nombre_ruta     varchar(120)
)
returns text
language plpgsql
as $$
begin
    update "guiaRuta"
    set rtn              = p_rtn_nuevo,
        "codigoLicencia" = p_licencia_nueva
    where rtn = p_rtn_actual
      and "codigoLicencia" = p_licencia_actual
      and "nombreEstado" = p_estado_ruta
      and "nombreMunicipio" = p_municipio_ruta
      and "nombreRuta" = p_nombre_ruta;

    if not found then
        raise exception 'No se encontro la asignacion del guia en la ruta "%".', p_nombre_ruta;
    end if;

    return 'Asignacion de guia actualizada en "' || p_nombre_ruta || '".';
end;
$$;

-- Desvincular un guia de una ruta (HU-39, Pantalla P04)
create or replace function sp_desvincular_guia_ruta(
    p_rtn             varchar(20),
    p_codigo_licencia varchar(30),
    p_estado_ruta     varchar(60),
    p_municipio_ruta  varchar(60),
    p_nombre_ruta     varchar(120)
)
returns text
language plpgsql
as $$
begin
    delete from "guiaRuta"
    where rtn = p_rtn
      and "codigoLicencia" = p_codigo_licencia
      and "nombreEstado" = p_estado_ruta
      and "nombreMunicipio" = p_municipio_ruta
      and "nombreRuta" = p_nombre_ruta;

    if not found then
        raise exception 'El guia indicado no estaba asignado a la ruta "%".', p_nombre_ruta;
    end if;

    return 'Guia desvinculado de la ruta "' || p_nombre_ruta || '".';
end;
$$;
