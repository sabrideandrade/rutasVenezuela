-- funciones para registrar, consultar, actualizar y eliminar actividades culturales
-- una actividad se identifica por su hito, su nombre y su fecha de inicio

-- se borra la version vieja de consultar, que buscaba solo por nombre del hito
drop function if exists "consultarActividades"(varchar);


-- registrar una actividad en un hito
create or replace function "registrarActividad"(
    pEstado varchar, pMunicipio varchar, pParroquia varchar, pHito varchar,
    pNombre varchar, pFechaInicio date, pFechaFin date, pDescripcion varchar default null)
returns void
language plpgsql
as $$
begin
    if not exists (select 1 from hito
                   where "nombreEstado" = pEstado and "nombreMunicipio" = pMunicipio
                   and "nombreParroquia" = pParroquia and "nombreHito" = pHito) then
        raise exception 'No existe el hito %', pHito;
    end if;

    -- RR-22: la fecha de inicio no puede ser despues de la de fin
    if pFechaInicio > pFechaFin then
        raise exception 'La fecha de inicio no puede ser despues de la fecha de fin (RR-22)';
    end if;

    insert into "actividadCultural"
    values (pEstado, pMunicipio, pParroquia, pHito, pNombre, pFechaInicio, pFechaFin, pDescripcion);
end;
$$;


-- consultar las actividades vigentes o proximas
-- si no se manda ningun hito devuelve las de todos
create or replace function "consultarActividades"(
    pEstado varchar default null, pMunicipio varchar default null,
    pParroquia varchar default null, pHito varchar default null)
returns table (estado varchar, municipio varchar, parroquia varchar, hito varchar,
               actividad varchar, inicio date, fin date, descripcion varchar)
language sql
as $$
    select "nombreEstado", "nombreMunicipio", "nombreParroquia", "nombreHito",
           "nombreActividad", "fechaInicio", "fechaFin", descripcion
    from "actividadCultural"
    where "fechaFin" >= current_date
    and (pEstado is null or "nombreEstado" = pEstado)
    and (pMunicipio is null or "nombreMunicipio" = pMunicipio)
    and (pParroquia is null or "nombreParroquia" = pParroquia)
    and (pHito is null or "nombreHito" = pHito)
    order by "fechaInicio";
$$;


-- actualizar fechas o descripcion, solo cambia lo que se manda
create or replace function "actualizarActividad"(
    pEstado varchar, pMunicipio varchar, pParroquia varchar, pHito varchar,
    pNombre varchar, pFechaInicio date,
    pNuevaFechaInicio date default null,
    pNuevaFechaFin date default null,
    pNuevaDescripcion varchar default null)
returns void
language plpgsql
as $$
begin
    update "actividadCultural" set
        "fechaInicio" = coalesce(pNuevaFechaInicio, "fechaInicio"),
        "fechaFin" = coalesce(pNuevaFechaFin, "fechaFin"),
        descripcion = coalesce(pNuevaDescripcion, descripcion)
    where "nombreEstado" = pEstado and "nombreMunicipio" = pMunicipio
    and "nombreParroquia" = pParroquia and "nombreHito" = pHito
    and "nombreActividad" = pNombre and "fechaInicio" = pFechaInicio;

    if not found then
        raise exception 'No existe la actividad %', pNombre;
    end if;
end;
$$;


-- eliminar una actividad
create or replace function "eliminarActividad"(
    pEstado varchar, pMunicipio varchar, pParroquia varchar, pHito varchar,
    pNombre varchar, pFechaInicio date)
returns void
language plpgsql
as $$
begin
    delete from "actividadCultural"
    where "nombreEstado" = pEstado and "nombreMunicipio" = pMunicipio
    and "nombreParroquia" = pParroquia and "nombreHito" = pHito
    and "nombreActividad" = pNombre and "fechaInicio" = pFechaInicio;

    if not found then
        raise exception 'No existe la actividad %', pNombre;
    end if;
end;
$$;
