-- funciones para registrar, consultar, actualizar y eliminar categorias


-- registrar una categoria nueva
create or replace function "registrarCategoria"(pNombre varchar, pDescripcion varchar)
returns void
language plpgsql
as $$
begin
    if exists (select 1 from categoria where "nombreCategoria" = pNombre) then
        raise exception 'Ya existe la categoria %', pNombre;
    end if;

    insert into categoria ("nombreCategoria", descripcion)
    values (pNombre, pDescripcion);
end;
$$;


-- consultar las categorias y cuantos hitos tiene cada una
create or replace function "consultarCategorias"()
returns table (categoria varchar, descripcion varchar, cantidadHitos bigint)
language sql
as $$
    select c."nombreCategoria", c.descripcion, count(hc."nombreHito")
    from categoria c
    left join "hitoCategoria" hc on hc."nombreCategoria" = c."nombreCategoria"
    group by c."nombreCategoria", c.descripcion
    order by c."nombreCategoria";
$$;


-- actualizar la descripcion de una categoria
create or replace function "actualizarCategoria"(pNombre varchar, pDescripcion varchar)
returns void
language plpgsql
as $$
begin
    update categoria set descripcion = pDescripcion
    where "nombreCategoria" = pNombre;

    if not found then
        raise exception 'No existe la categoria %', pNombre;
    end if;
end;
$$;


-- eliminar una categoria sin dejar hitos sin categoria (RR-19)
-- si ya esta usada en otras tablas tampoco se puede borrar
create or replace function "eliminarCategoria"(pNombre varchar)
returns void
language plpgsql
as $$
begin
    if not exists (select 1 from categoria where "nombreCategoria" = pNombre) then
        raise exception 'No existe la categoria %', pNombre;
    end if;

    -- busca si algun hito tiene solo esta categoria
    if exists (
        select 1 from "hitoCategoria" hc
        where hc."nombreCategoria" = pNombre
        and not exists (
            select 1 from "hitoCategoria" otra
            where otra."nombreEstado" = hc."nombreEstado"
            and otra."nombreMunicipio" = hc."nombreMunicipio"
            and otra."nombreParroquia" = hc."nombreParroquia"
            and otra."nombreHito" = hc."nombreHito"
            and otra."nombreCategoria" <> pNombre)
    ) then
        raise exception 'No se puede eliminar %, hay hitos que quedarian sin categoria (RR-19)', pNombre;
    end if;

    delete from "hitoCategoria" where "nombreCategoria" = pNombre;
    delete from categoria where "nombreCategoria" = pNombre;
exception
    when foreign_key_violation then
        raise exception 'No se puede eliminar la categoria %, esta siendo usada en otros registros', pNombre;
end;
$$;
