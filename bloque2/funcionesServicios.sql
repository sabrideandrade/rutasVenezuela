-- Gestion de Servicios Comerciales y consulta en ruta (HU-68-C, Pantalla P05)

drop function if exists sp_crear_servicio(varchar, varchar, varchar, numeric);
drop function if exists fn_consultar_servicios_ruta(varchar, varchar, varchar, varchar);
drop function if exists sp_actualizar_servicio(varchar, varchar, varchar, numeric);
drop function if exists sp_eliminar_servicio(varchar, varchar);

-- Registrar servicio ofrecido por un comercio
create or replace function sp_crear_servicio(
    p_rif             varchar(20),
    p_nombre_servicio varchar(120),
    p_tipologia       varchar(50),
    p_precio          numeric(10,2)
)
returns text
language plpgsql
as $$
begin
    insert into servicio (rif, "nombreServicio", tipologia, precio)
    values (p_rif, p_nombre_servicio, p_tipologia, p_precio);

    return 'Servicio "' || p_nombre_servicio || '" registrado exitosamente.';
end;
$$;

-- Consultar servicios disponibles en una ruta filtrados por tipologia (HU-68-C, P05)
create or replace function fn_consultar_servicios_ruta(
    p_estado_ruta    varchar(60),
    p_municipio_ruta varchar(60),
    p_nombre_ruta    varchar(120),
    p_tipologia      varchar(50) default null
)
returns table (
    rif               varchar(20),
    "razonSocial"     varchar(120),
    "nombreServicio"  varchar(120),
    tipologia         varchar(50),
    precio            numeric(10,2)
)
language sql
stable
as $$
    select distinct
        s.rif,
        c."razonSocial",
        s."nombreServicio",
        s.tipologia,
        s.precio
    from servicio s
    join comercio c
        on c.rif = s.rif
    join experiencia exp
        on exp.rif = c.rif
    where exp."nombreEstadoRuta" = p_estado_ruta
      and exp."nombreMunicipioRuta" = p_municipio_ruta
      and exp."nombreRuta" = p_nombre_ruta
      and (p_tipologia is null or s.tipologia ilike p_tipologia)
    order by s.precio asc, s."nombreServicio" asc;
$$;

-- Actualizar tipologia o precio de un servicio
create or replace function sp_actualizar_servicio(
    p_rif             varchar(20),
    p_nombre_servicio varchar(120),
    p_tipologia       varchar(50),
    p_precio          numeric(10,2)
)
returns text
language plpgsql
as $$
begin
    update servicio
    set tipologia = p_tipologia,
        precio    = p_precio
    where rif = p_rif
      and "nombreServicio" = p_nombre_servicio;

    if not found then
        raise exception 'No se encontro el servicio "%" para el comercio %.', p_nombre_servicio, p_rif;
    end if;

    return 'Servicio "' || p_nombre_servicio || '" actualizado.';
end;
$$;

-- Eliminar un servicio
create or replace function sp_eliminar_servicio(
    p_rif             varchar(20),
    p_nombre_servicio varchar(120)
)
returns text
language plpgsql
as $$
begin
    delete from servicio
    where rif = p_rif
      and "nombreServicio" = p_nombre_servicio;

    if not found then
        raise exception 'No se encontro el servicio "%" para el comercio %.', p_nombre_servicio, p_rif;
    end if;

    return 'Servicio "' || p_nombre_servicio || '" eliminado.';
end;
$$;
