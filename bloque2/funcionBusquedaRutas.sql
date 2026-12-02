-- Buscador avanzado de rutas con filtros, ordenamiento dinamico y paginado

drop function if exists fn_buscar_rutas(varchar, varchar, varchar, varchar, varchar, varchar, varchar, varchar, integer, integer);

create or replace function fn_buscar_rutas(
    p_texto       varchar default null,
    p_estado      varchar default null,
    p_municipio   varchar default null,
    p_categoria   varchar default null,
    p_dificultad  varchar default null,
    p_tipo_ruta   varchar default null,
    p_ordenar_por varchar default 'nombreRuta',
    p_direccion   varchar default 'asc',
    p_pagina      integer default 1,
    p_tamano      integer default 10
)
returns table (
    "nombreEstado"         varchar(60),
    "nombreMunicipio"      varchar(60),
    "nombreRuta"           varchar(120),
    "duracionEstimada"     integer,
    "mejorHorarioInicio"   time,
    "nivelDificultad"      varchar(20),
    "tipoRuta"             varchar(15),
    categorias             text,
    "calificacionPromedio" numeric(4,2),
    "totalRegistros"       bigint
)
language plpgsql
stable
as $$
declare
    v_columna   text;
    v_direccion text;
begin
    if p_ordenar_por in ('nombreRuta', 'nombreEstado', 'nombreMunicipio',
                         'duracionEstimada', 'nivelDificultad', 'tipoRuta') then
        v_columna := p_ordenar_por;
    else
        v_columna := 'nombreRuta';
    end if;

    if lower(p_direccion) = 'desc' then
        v_direccion := 'desc';
    else
        v_direccion := 'asc';
    end if;

    if p_pagina is null or p_pagina < 1 then
        p_pagina := 1;
    end if;

    if p_tamano is null or p_tamano < 1 then
        p_tamano := 10;
    end if;

    return query execute format(
        'select
            r."nombreEstado",
            r."nombreMunicipio",
            r."nombreRuta",
            r."duracionEstimada",
            r."mejorHorarioInicio",
            r."nivelDificultad",
            r."tipoRuta",
            (select string_agg(ct."nombreCategoria", '', '' order by ct."nombreCategoria")
             from "categoriaTematica" ct
             where ct."nombreEstado" = r."nombreEstado"
               and ct."nombreMunicipio" = r."nombreMunicipio"
               and ct."nombreRuta" = r."nombreRuta") as categorias,
            coalesce((select round(avg(e.calificacion), 2)
                      from evaluacion e
                      where e."nombreEstadoRuta" = r."nombreEstado"
                        and e."nombreMunicipioRuta" = r."nombreMunicipio"
                        and e."nombreRuta" = r."nombreRuta"), 0.00) as "calificacionPromedio",
            count(*) over () as "totalRegistros"
         from ruta r
         where ($1 is null or r."nombreRuta" ilike ''%%'' || $1 || ''%%'')
           and ($2 is null or r."nombreEstado" = $2)
           and ($3 is null or r."nombreMunicipio" = $3)
           and ($4 is null or exists (
                select 1 from "categoriaTematica" ct
                where ct."nombreEstado" = r."nombreEstado"
                  and ct."nombreMunicipio" = r."nombreMunicipio"
                  and ct."nombreRuta" = r."nombreRuta"
                  and ct."nombreCategoria" = $4))
           and ($5 is null or r."nivelDificultad" = $5)
           and ($6 is null or r."tipoRuta" = $6)
         order by r.%I %s
         limit $7 offset $8',
        v_columna, v_direccion)
    using p_texto, p_estado, p_municipio, p_categoria, p_dificultad, p_tipo_ruta,
          p_tamano, (p_pagina - 1) * p_tamano;
end;
$$;
