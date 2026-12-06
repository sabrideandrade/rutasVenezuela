-- funciones para registrar, consultar, actualizar y eliminar puntos de anclaje
-- el numero del punto se asigna solo dentro de cada hito

-- se borra la version vieja de consultar, que buscaba solo por nombre del hito
drop function if exists "consultarAnclajes"(varchar);


-- registrar un punto de anclaje en un hito
create or replace function "registrarAnclaje"(
    pEstado varchar, pMunicipio varchar, pParroquia varchar, pHito varchar,
    pLatitud numeric, pLongitud numeric, pAltitud numeric,
    pAzimut numeric, pInclinacion numeric, pRotacion numeric,
    pRecurso3D varchar, pRadio numeric, pEscala numeric)
returns integer
language plpgsql
as $$
declare
    vNumero integer;
begin
    if not exists (select 1 from hito
                   where "nombreEstado" = pEstado and "nombreMunicipio" = pMunicipio
                   and "nombreParroquia" = pParroquia and "nombreHito" = pHito) then
        raise exception 'No existe el hito %', pHito;
    end if;

    select coalesce(max("numeroPunto"), 0) + 1 into vNumero
    from "puntoAnclaje"
    where "nombreEstado" = pEstado and "nombreMunicipio" = pMunicipio
    and "nombreParroquia" = pParroquia and "nombreHito" = pHito;

    insert into "puntoAnclaje"
    values (pEstado, pMunicipio, pParroquia, pHito, vNumero,
            pLatitud, pLongitud, pAltitud, pAzimut, pInclinacion, pRotacion,
            pRecurso3D, pRadio, pEscala);

    return vNumero;
end;
$$;


-- consultar los puntos de anclaje de un hito
create or replace function "consultarAnclajes"(
    pEstado varchar, pMunicipio varchar, pParroquia varchar, pHito varchar)
returns table (numero integer, latitud numeric, longitud numeric, recurso3D varchar,
               radio numeric, escala numeric)
language sql
as $$
    select "numeroPunto", latitud, longitud, "idRecurso3D", "radioActivacion", "escalaVisualizacion"
    from "puntoAnclaje"
    where "nombreEstado" = pEstado and "nombreMunicipio" = pMunicipio
    and "nombreParroquia" = pParroquia and "nombreHito" = pHito
    order by "numeroPunto";
$$;


-- actualizar un punto, solo cambia lo que se manda
create or replace function "actualizarAnclaje"(
    pEstado varchar, pMunicipio varchar, pParroquia varchar, pHito varchar, pNumero integer,
    pLatitud numeric default null, pLongitud numeric default null, pAltitud numeric default null,
    pAzimut numeric default null, pInclinacion numeric default null, pRotacion numeric default null,
    pRecurso3D varchar default null, pRadio numeric default null, pEscala numeric default null)
returns void
language plpgsql
as $$
begin
    update "puntoAnclaje" set
        latitud = coalesce(pLatitud, latitud),
        longitud = coalesce(pLongitud, longitud),
        altitud = coalesce(pAltitud, altitud),
        azimut = coalesce(pAzimut, azimut),
        inclinacion = coalesce(pInclinacion, inclinacion),
        rotacion = coalesce(pRotacion, rotacion),
        "idRecurso3D" = coalesce(pRecurso3D, "idRecurso3D"),
        "radioActivacion" = coalesce(pRadio, "radioActivacion"),
        "escalaVisualizacion" = coalesce(pEscala, "escalaVisualizacion")
    where "nombreEstado" = pEstado and "nombreMunicipio" = pMunicipio
    and "nombreParroquia" = pParroquia and "nombreHito" = pHito and "numeroPunto" = pNumero;

    if not found then
        raise exception 'No existe el punto % del hito %', pNumero, pHito;
    end if;
end;
$$;


-- eliminar un punto de anclaje
create or replace function "eliminarAnclaje"(
    pEstado varchar, pMunicipio varchar, pParroquia varchar, pHito varchar, pNumero integer)
returns void
language plpgsql
as $$
begin
    delete from "puntoAnclaje"
    where "nombreEstado" = pEstado and "nombreMunicipio" = pMunicipio
    and "nombreParroquia" = pParroquia and "nombreHito" = pHito and "numeroPunto" = pNumero;

    if not found then
        raise exception 'No existe el punto % del hito %', pNumero, pHito;
    end if;
end;
$$;
