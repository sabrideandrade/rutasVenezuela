-- Proyecto RutasVenezuela - Bloque 1
-- Iliany Rodriguez
-- Agregar o quitar categorias de un hito y cambiar su horario (HU-15)


-- agregar una categoria a un hito que ya existe
create or replace function "agregarCategoriaHito"(
    pEstado varchar, pMunicipio varchar, pParroquia varchar, pHito varchar, pCategoria varchar)
returns void
language plpgsql
as $$
begin
    if not exists (select 1 from hito
                   where "nombreEstado" = pEstado and "nombreMunicipio" = pMunicipio
                   and "nombreParroquia" = pParroquia and "nombreHito" = pHito) then
        raise exception 'No existe el hito %', pHito;
    end if;

    if not exists (select 1 from categoria where "nombreCategoria" = pCategoria) then
        raise exception 'No existe la categoria %', pCategoria;
    end if;

    if exists (select 1 from "hitoCategoria"
               where "nombreEstado" = pEstado and "nombreMunicipio" = pMunicipio
               and "nombreParroquia" = pParroquia and "nombreHito" = pHito
               and "nombreCategoria" = pCategoria) then
        raise exception 'El hito % ya tiene la categoria %', pHito, pCategoria;
    end if;

    insert into "hitoCategoria"
    values (pEstado, pMunicipio, pParroquia, pHito, pCategoria);
end;
$$;


-- quitar una categoria de un hito, siempre le tiene que quedar al menos una (RR-19)
create or replace function "quitarCategoriaHito"(
    pEstado varchar, pMunicipio varchar, pParroquia varchar, pHito varchar, pCategoria varchar)
returns void
language plpgsql
as $$
begin
    if not exists (select 1 from "hitoCategoria"
                   where "nombreEstado" = pEstado and "nombreMunicipio" = pMunicipio
                   and "nombreParroquia" = pParroquia and "nombreHito" = pHito
                   and "nombreCategoria" = pCategoria) then
        raise exception 'El hito % no tiene la categoria %', pHito, pCategoria;
    end if;

    if (select count(*) from "hitoCategoria"
        where "nombreEstado" = pEstado and "nombreMunicipio" = pMunicipio
        and "nombreParroquia" = pParroquia and "nombreHito" = pHito) <= 1 then
        raise exception 'No se puede quitar la categoria %, el hito % debe tener al menos una (RR-19)',
            pCategoria, pHito;
    end if;

    delete from "hitoCategoria"
    where "nombreEstado" = pEstado and "nombreMunicipio" = pMunicipio
    and "nombreParroquia" = pParroquia and "nombreHito" = pHito
    and "nombreCategoria" = pCategoria;
end;
$$;


-- cambiar el horario de un hito, el nuevo horario reemplaza al anterior
-- los dias se mandan en un arreglo, por ejemplo array['lunes', 'martes']
create or replace function "cambiarHorarioHito"(
    pEstado varchar, pMunicipio varchar, pParroquia varchar, pHito varchar,
    pDias text[], pHoraApertura time default null, pHoraCierre time default null)
returns void
language plpgsql
as $$
declare
    vLibre boolean;
begin
    select "libreAcceso" into vLibre from hito
    where "nombreEstado" = pEstado and "nombreMunicipio" = pMunicipio
    and "nombreParroquia" = pParroquia and "nombreHito" = pHito;

    if not found then
        raise exception 'No existe el hito %', pHito;
    end if;

    -- sin dias solo se puede dejar vacio si el hito es de libre acceso
    if pDias is null or array_length(pDias, 1) is null then
        if vLibre = false then
            raise exception 'El hito no es de libre acceso y debe tener horario (RR-20)';
        end if;

        delete from "horarioHito"
        where "nombreEstado" = pEstado and "nombreMunicipio" = pMunicipio
        and "nombreParroquia" = pParroquia and "nombreHito" = pHito;
        return;
    end if;

    -- RR-21
    if pHoraApertura is null or pHoraCierre is null or pHoraApertura >= pHoraCierre then
        raise exception 'La hora de apertura debe ser menor que la de cierre (RR-21)';
    end if;

    delete from "horarioHito"
    where "nombreEstado" = pEstado and "nombreMunicipio" = pMunicipio
    and "nombreParroquia" = pParroquia and "nombreHito" = pHito;

    insert into "horarioHito"
    select distinct pEstado, pMunicipio, pParroquia, pHito, d, pHoraApertura, pHoraCierre
    from unnest(pDias) as d;
end;
$$;
