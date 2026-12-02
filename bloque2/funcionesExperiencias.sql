-- Gestion de Experiencias Promocionales (HU-44 a HU-48)

drop function if exists sp_crear_experiencia(varchar, date, text, numeric, integer, numeric, date, varchar, varchar, varchar, varchar, varchar, varchar, varchar, jsonb, text[]);
drop function if exists sp_vincular_hito_experiencia(varchar, date, varchar, varchar, varchar, varchar);
drop function if exists sp_vincular_servicio_experiencia(varchar, date, varchar, varchar);
drop function if exists fn_consultar_experiencias_vigentes(varchar, varchar, varchar);
drop function if exists sp_actualizar_experiencia(varchar, date, text, numeric, integer, numeric, date);
drop function if exists sp_eliminar_experiencia(varchar, date);

-- Crear experiencia promocional con hitos y servicios incluidos (HU-44, HU-45)
create or replace function sp_crear_experiencia(
    p_titulo               varchar(120),
    p_fecha_activacion     date,
    p_descripcion          text,
    p_precio_total         numeric(10,2),
    p_cupo_maximo          integer,
    p_porcentaje_descuento numeric(5,2),
    p_fecha_vencimiento    date,
    p_codigo_promocional   varchar(30),
    p_rif                  varchar(20),
    p_rtn                  varchar(20),
    p_codigo_licencia      varchar(30),
    p_estado_ruta          varchar(60),
    p_municipio_ruta       varchar(60),
    p_nombre_ruta          varchar(120),
    p_hitos                jsonb default '[]'::jsonb,
    p_servicios            text[] default '{}'
)
returns text
language plpgsql
as $$
declare
    v_hito jsonb;
    v_serv text;
begin
    insert into experiencia (
        titulo, "fechaActivacion", descripcion, "precioTotal", "cupoMaximo",
        "porcentajeDescuento", "fechaVencimiento", "codigoPromocional",
        rif, rtn, "codigoLicencia",
        "nombreEstadoRuta", "nombreMunicipioRuta", "nombreRuta"
    ) values (
        p_titulo, p_fecha_activacion, p_descripcion, p_precio_total, p_cupo_maximo,
        p_porcentaje_descuento, p_fecha_vencimiento, p_codigo_promocional,
        p_rif, p_rtn, p_codigo_licencia,
        p_estado_ruta, p_municipio_ruta, p_nombre_ruta
    );

    for v_hito in select * from jsonb_array_elements(p_hitos)
    loop
        insert into "experienciaHito" (
            titulo, "fechaActivacion",
            "nombreEstado", "nombreMunicipio", "nombreParroquia", "nombreHito"
        ) values (
            p_titulo, p_fecha_activacion,
            v_hito->>'nombreEstado',
            v_hito->>'nombreMunicipio',
            v_hito->>'nombreParroquia',
            v_hito->>'nombreHito'
        );
    end loop;

    foreach v_serv in array p_servicios
    loop
        insert into "experienciaServicio" (
            titulo, "fechaActivacion", rif, "nombreServicio"
        ) values (
            p_titulo, p_fecha_activacion, p_rif, v_serv
        );
    end loop;

    return 'Experiencia "' || p_titulo || '" creada exitosamente.';
end;
$$;

-- Vincular un hito adicional a una experiencia existente (HU-45)
create or replace function sp_vincular_hito_experiencia(
    p_titulo           varchar(120),
    p_fecha_activacion date,
    p_estado_hito      varchar(60),
    p_municipio_hito   varchar(60),
    p_parroquia        varchar(60),
    p_nombre_hito      varchar(120)
)
returns text
language plpgsql
as $$
begin
    insert into "experienciaHito" (
        titulo, "fechaActivacion",
        "nombreEstado", "nombreMunicipio", "nombreParroquia", "nombreHito"
    ) values (
        p_titulo, p_fecha_activacion,
        p_estado_hito, p_municipio_hito, p_parroquia, p_nombre_hito
    );

    return 'Hito "' || p_nombre_hito || '" vinculado a la experiencia.';
end;
$$;

-- Vincular un servicio adicional a una experiencia existente (HU-45)
create or replace function sp_vincular_servicio_experiencia(
    p_titulo           varchar(120),
    p_fecha_activacion date,
    p_rif              varchar(20),
    p_nombre_servicio  varchar(120)
)
returns text
language plpgsql
as $$
begin
    insert into "experienciaServicio" (
        titulo, "fechaActivacion", rif, "nombreServicio"
    ) values (
        p_titulo, p_fecha_activacion, p_rif, p_nombre_servicio
    );

    return 'Servicio "' || p_nombre_servicio || '" vinculado a la experiencia.';
end;
$$;

-- Consultar experiencias promocionales vigentes por ruta o estado (HU-46, HU-69-C, P05)
create or replace function fn_consultar_experiencias_vigentes(
    p_estado_ruta    varchar(60) default null,
    p_municipio_ruta varchar(60) default null,
    p_nombre_ruta    varchar(120) default null
)
returns table (
    titulo                varchar(120),
    "fechaActivacion"     date,
    descripcion           text,
    "precioTotal"         numeric(10,2),
    "cupoMaximo"          integer,
    "porcentajeDescuento" numeric(5,2),
    "fechaVencimiento"    date,
    "codigoPromocional"   varchar(30),
    "nombreComercio"      varchar(120),
    "nombreGuia"          varchar(120),
    "nombreRuta"          varchar(120)
)
language sql
stable
as $$
    select
        e.titulo,
        e."fechaActivacion",
        e.descripcion,
        e."precioTotal",
        e."cupoMaximo",
        e."porcentajeDescuento",
        e."fechaVencimiento",
        e."codigoPromocional",
        c."razonSocial"    as "nombreComercio",
        g."nombreCompleto" as "nombreGuia",
        e."nombreRuta"
    from experiencia e
    join comercio c
        on c.rif = e.rif
    join guia g
        on g.rtn = e.rtn
       and g."codigoLicencia" = e."codigoLicencia"
    where (current_timestamp at time zone 'America/Caracas')::date
          between e."fechaActivacion" and e."fechaVencimiento"
      and (p_estado_ruta is null or e."nombreEstadoRuta" = p_estado_ruta)
      and (p_municipio_ruta is null or e."nombreMunicipioRuta" = p_municipio_ruta)
      and (p_nombre_ruta is null or e."nombreRuta" = p_nombre_ruta)
    order by e."fechaVencimiento" asc, e."porcentajeDescuento" desc;
$$;

-- Actualizar precio, cupo, descuento o vencimiento de una experiencia (HU-47)
create or replace function sp_actualizar_experiencia(
    p_titulo               varchar(120),
    p_fecha_activacion     date,
    p_descripcion          text,
    p_precio_total         numeric(10,2),
    p_cupo_maximo          integer,
    p_porcentaje_descuento numeric(5,2),
    p_fecha_vencimiento    date
)
returns text
language plpgsql
as $$
begin
    update experiencia
    set descripcion           = p_descripcion,
        "precioTotal"         = p_precio_total,
        "cupoMaximo"          = p_cupo_maximo,
        "porcentajeDescuento" = p_porcentaje_descuento,
        "fechaVencimiento"    = p_fecha_vencimiento
    where titulo = p_titulo
      and "fechaActivacion" = p_fecha_activacion;

    if not found then
        raise exception 'No se encontro la experiencia "%" activada el %.', p_titulo, p_fecha_activacion;
    end if;

    return 'Experiencia "' || p_titulo || '" actualizada correctamente.';
end;
$$;

-- Eliminar una experiencia promocional (HU-48)
create or replace function sp_eliminar_experiencia(
    p_titulo           varchar(120),
    p_fecha_activacion date
)
returns text
language plpgsql
as $$
begin
    delete from experiencia
    where titulo = p_titulo
      and "fechaActivacion" = p_fecha_activacion;

    if not found then
        raise exception 'No se encontro la experiencia "%" activada el %.', p_titulo, p_fecha_activacion;
    end if;

    return 'Experiencia "' || p_titulo || '" eliminada.';
end;
$$;
