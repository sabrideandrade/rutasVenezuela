-- funciones para registrar, actualizar y eliminar hitos
-- un hito se identifica por estado, municipio, parroquia y nombre


-- registrar un hito nuevo con sus categorias y su horario
create or replace function "registrarHito"(
    pEstado varchar, pMunicipio varchar, pParroquia varchar, pNombre varchar,
    pLibreAcceso boolean, pLatitud numeric, pLongitud numeric, pElevacion numeric,
    pCategorias text[],
    pAlturaEstructura numeric default 0,
    pEstadoConservacion varchar default null,
    pDias text[] default null,
    pHoraApertura time default null,
    pHoraCierre time default null)
returns void
language plpgsql
as $$
begin
    -- RR-19: todo hito necesita al menos una categoria
    if pCategorias is null or array_length(pCategorias, 1) is null then
        raise exception 'El hito debe tener al menos una categoria (RR-19)';
    end if;

    -- RR-20: si no es de libre acceso tiene que tener horario
    if pLibreAcceso = false and (pDias is null or array_length(pDias, 1) is null
                                 or pHoraApertura is null or pHoraCierre is null) then
        raise exception 'El hito no es de libre acceso y debe tener horario (RR-20)';
    end if;

    insert into hito ("nombreEstado", "nombreMunicipio", "nombreParroquia", "nombreHito",
                      "estadoOperativo", "estadoConservacion", "libreAcceso",
                      latitud, longitud, elevacion, "alturaEstructura")
    values (pEstado, pMunicipio, pParroquia, pNombre,
            'disponible', pEstadoConservacion, pLibreAcceso,
            pLatitud, pLongitud, pElevacion, pAlturaEstructura);

    insert into "hitoCategoria"
    select pEstado, pMunicipio, pParroquia, pNombre, unnest(pCategorias);

    if pDias is not null then
        insert into "horarioHito"
        select pEstado, pMunicipio, pParroquia, pNombre, unnest(pDias), pHoraApertura, pHoraCierre;
    end if;
end;
$$;


-- actualizar un hito, solo cambia lo que se manda, lo demas queda igual
create or replace function "actualizarHito"(
    pEstado varchar, pMunicipio varchar, pParroquia varchar, pNombre varchar,
    pEstadoOperativo varchar default null,
    pEstadoConservacion varchar default null,
    pLibreAcceso boolean default null,
    pLatitud numeric default null,
    pLongitud numeric default null,
    pElevacion numeric default null,
    pAlturaEstructura numeric default null)
returns void
language plpgsql
as $$
begin
    update hito set
        "estadoOperativo" = coalesce(pEstadoOperativo, "estadoOperativo"),
        "estadoConservacion" = coalesce(pEstadoConservacion, "estadoConservacion"),
        "libreAcceso" = coalesce(pLibreAcceso, "libreAcceso"),
        latitud = coalesce(pLatitud, latitud),
        longitud = coalesce(pLongitud, longitud),
        elevacion = coalesce(pElevacion, elevacion),
        "alturaEstructura" = coalesce(pAlturaEstructura, "alturaEstructura")
    where "nombreEstado" = pEstado and "nombreMunicipio" = pMunicipio
    and "nombreParroquia" = pParroquia and "nombreHito" = pNombre;

    if not found then
        raise exception 'No existe el hito %', pNombre;
    end if;
end;
$$;


-- eliminar un hito
-- si ya esta usado en otras tablas (rutas, evaluaciones, etc.) no se puede borrar
create or replace function "eliminarHito"(
    pEstado varchar, pMunicipio varchar, pParroquia varchar, pNombre varchar)
returns void
language plpgsql
as $$
begin
    delete from hito
    where "nombreEstado" = pEstado and "nombreMunicipio" = pMunicipio
    and "nombreParroquia" = pParroquia and "nombreHito" = pNombre;

    if not found then
        raise exception 'No existe el hito %', pNombre;
    end if;
exception
    when foreign_key_violation then
        raise exception 'No se puede eliminar el hito %, esta siendo usado en rutas u otros registros', pNombre;
end;
$$;
