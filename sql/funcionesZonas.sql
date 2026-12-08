-- funciones de division territorial (estado, municipio, parroquia)
-- HU-09 registrar, HU-10 consultar, HU-11 actualizar, HU-12 eliminar


-- registrar una zona: crea lo que falte de la cadena estado > municipio > parroquia
create or replace function "registrarZona"(
    pEstado varchar, pMunicipio varchar default null, pParroquia varchar default null)
returns void
language plpgsql
as $$
begin
    if pParroquia is not null and pMunicipio is null then
        raise exception 'Para registrar una parroquia hay que indicar su municipio';
    end if;

    insert into estado ("nombreEstado") values (pEstado)
    on conflict do nothing;

    if pMunicipio is not null then
        insert into municipio ("nombreEstado", "nombreMunicipio")
        values (pEstado, pMunicipio) on conflict do nothing;
    end if;

    if pParroquia is not null then
        insert into parroquia ("nombreEstado", "nombreMunicipio", "nombreParroquia")
        values (pEstado, pMunicipio, pParroquia) on conflict do nothing;
    end if;
end;
$$;


-- consultar todas las zonas y cuantos hitos tiene cada parroquia
create or replace function "consultarZonas"()
returns table (estado varchar, municipio varchar, parroquia varchar, cantidadHitos bigint)
language sql
as $$
    select p."nombreEstado", p."nombreMunicipio", p."nombreParroquia", count(h."nombreHito")
    from parroquia p
    left join hito h on h."nombreEstado" = p."nombreEstado"
        and h."nombreMunicipio" = p."nombreMunicipio"
        and h."nombreParroquia" = p."nombreParroquia"
    group by p."nombreEstado", p."nombreMunicipio", p."nombreParroquia"
    order by 1, 2, 3;
$$;


-- actualizar el nombre o la delimitacion de una zona
-- los cambios pasan solos a las otras tablas por el on update cascade
create or replace function "actualizarZona"(
    pEstado varchar, pMunicipio varchar default null, pParroquia varchar default null,
    pNuevoNombre varchar default null,
    pNuevoEstado varchar default null,
    pNuevoMunicipio varchar default null)
returns void
language plpgsql
as $$
begin
    if pParroquia is not null then
        update parroquia set
            "nombreParroquia" = coalesce(pNuevoNombre, "nombreParroquia"),
            "nombreEstado" = coalesce(pNuevoEstado, "nombreEstado"),
            "nombreMunicipio" = coalesce(pNuevoMunicipio, "nombreMunicipio")
        where "nombreEstado" = pEstado and "nombreMunicipio" = pMunicipio
        and "nombreParroquia" = pParroquia;
    elsif pMunicipio is not null then
        update municipio set
            "nombreMunicipio" = coalesce(pNuevoNombre, "nombreMunicipio"),
            "nombreEstado" = coalesce(pNuevoEstado, "nombreEstado")
        where "nombreEstado" = pEstado and "nombreMunicipio" = pMunicipio;
    else
        update estado set "nombreEstado" = coalesce(pNuevoNombre, "nombreEstado")
        where "nombreEstado" = pEstado;
    end if;

    if not found then
        raise exception 'No existe esa zona';
    end if;
end;
$$;


-- eliminar una zona solo si no tiene hitos
-- si esta usada en otras tablas (rutas, competencias, etc.) tampoco se puede borrar
create or replace function "eliminarZona"(
    pEstado varchar, pMunicipio varchar default null, pParroquia varchar default null)
returns void
language plpgsql
as $$
begin
    if exists (select 1 from hito
               where "nombreEstado" = pEstado
               and (pMunicipio is null or "nombreMunicipio" = pMunicipio)
               and (pParroquia is null or "nombreParroquia" = pParroquia)) then
        raise exception 'No se puede eliminar, la zona tiene hitos registrados';
    end if;

    if pParroquia is not null then
        delete from parroquia where "nombreEstado" = pEstado
            and "nombreMunicipio" = pMunicipio and "nombreParroquia" = pParroquia;
    elsif pMunicipio is not null then
        delete from parroquia where "nombreEstado" = pEstado and "nombreMunicipio" = pMunicipio;
        delete from municipio where "nombreEstado" = pEstado and "nombreMunicipio" = pMunicipio;
    else
        delete from parroquia where "nombreEstado" = pEstado;
        delete from municipio where "nombreEstado" = pEstado;
        delete from estado where "nombreEstado" = pEstado;
    end if;

    if not found then
        raise exception 'No existe esa zona';
    end if;
exception
    when foreign_key_violation then
        raise exception 'No se puede eliminar la zona, esta siendo usada en rutas u otros registros';
end;
$$;
