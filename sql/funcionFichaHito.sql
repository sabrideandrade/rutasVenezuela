-- Proyecto RutasVenezuela - Bloque 1
-- Iliany Rodriguez
-- Ficha completa de un hito (HU-14)

create or replace function "fichaHito"(
    pEstado varchar, pMunicipio varchar, pParroquia varchar, pHito varchar)
returns table (
    "nombreEstado" varchar,
    "nombreMunicipio" varchar,
    "nombreParroquia" varchar,
    "nombreHito" varchar,
    "estadoOperativo" varchar,
    "estadoConservacion" varchar,
    "libreAcceso" boolean,
    latitud numeric,
    longitud numeric,
    elevacion numeric,
    "alturaEstructura" numeric,
    categorias text,
    horarios text,
    "cantidadActividades" bigint,
    "cantidadAnclajes" bigint)
language sql
as $$
    select h."nombreEstado", h."nombreMunicipio", h."nombreParroquia", h."nombreHito",
           h."estadoOperativo", h."estadoConservacion", h."libreAcceso",
           h.latitud, h.longitud, h.elevacion, h."alturaEstructura",
           (select string_agg(hc."nombreCategoria", ', ' order by hc."nombreCategoria")
            from "hitoCategoria" hc
            where hc."nombreEstado" = h."nombreEstado"
            and hc."nombreMunicipio" = h."nombreMunicipio"
            and hc."nombreParroquia" = h."nombreParroquia"
            and hc."nombreHito" = h."nombreHito"),
           (select string_agg(ho.dia || ' ' || left(ho."horaApertura"::text, 5) || '-' || left(ho."horaCierre"::text, 5), ', '
                              order by array_position(array['lunes', 'martes', 'miercoles', 'jueves',
                                                            'viernes', 'sabado', 'domingo']::text[], ho.dia::text))
            from "horarioHito" ho
            where ho."nombreEstado" = h."nombreEstado"
            and ho."nombreMunicipio" = h."nombreMunicipio"
            and ho."nombreParroquia" = h."nombreParroquia"
            and ho."nombreHito" = h."nombreHito"),
           (select count(*) from "actividadCultural" a
            where a."nombreEstado" = h."nombreEstado"
            and a."nombreMunicipio" = h."nombreMunicipio"
            and a."nombreParroquia" = h."nombreParroquia"
            and a."nombreHito" = h."nombreHito"),
           (select count(*) from "puntoAnclaje" p
            where p."nombreEstado" = h."nombreEstado"
            and p."nombreMunicipio" = h."nombreMunicipio"
            and p."nombreParroquia" = h."nombreParroquia"
            and p."nombreHito" = h."nombreHito")
    from hito h
    where h."nombreEstado" = pEstado and h."nombreMunicipio" = pMunicipio
    and h."nombreParroquia" = pParroquia and h."nombreHito" = pHito;
$$;
