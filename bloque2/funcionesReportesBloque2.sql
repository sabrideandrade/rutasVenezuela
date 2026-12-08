-- Reporte REP04 (HU-79-R / Pantalla P08): Ranking de rutas por calidad y seguridad

drop function if exists fn_ranking_rutas(varchar, varchar, integer);

create or replace function fn_ranking_rutas(
    p_estado    varchar(60) default null,
    p_categoria varchar(60) default null,
    p_min_eval  integer     default 0
)
returns table (
    "nombreRuta"            varchar(120),
    "nombreEstado"          varchar(60),
    "nombreMunicipio"       varchar(60),
    "tipoRuta"              varchar(15),
    "nivelDificultad"       varchar(20),
    "cantidadEvaluaciones"  bigint,
    "promedioCalificacion"  numeric(4,2),
    "promedioSeguridad"     numeric(4,2),
    "recorridosCompletados" bigint
)
language sql
stable
as $$
    with stats_eval as (
        select
            "nombreEstadoRuta",
            "nombreMunicipioRuta",
            "nombreRuta",
            count(*) as cant_eval,
            round(avg(calificacion), 2) as prom_calif,
            round(avg("indiceSeguridad"), 2) as prom_seg
        from evaluacion
        where "nombreRuta" is not null
        group by "nombreEstadoRuta", "nombreMunicipioRuta", "nombreRuta"
    ),
    stats_rec as (
        select
            "nombreEstadoRuta",
            "nombreMunicipioRuta",
            "nombreRuta",
            count(*) filter (where "estadoRecorrido" = 'completado') as rec_comp
        from recorrido
        group by "nombreEstadoRuta", "nombreMunicipioRuta", "nombreRuta"
    )
    select
        r."nombreRuta",
        r."nombreEstado",
        r."nombreMunicipio",
        r."tipoRuta",
        r."nivelDificultad",
        coalesce(se.cant_eval, 0)      as "cantidadEvaluaciones",
        coalesce(se.prom_calif, 0.00)  as "promedioCalificacion",
        coalesce(se.prom_seg, 0.00)    as "promedioSeguridad",
        coalesce(sr.rec_comp, 0)       as "recorridosCompletados"
    from ruta r
    left join stats_eval se
        on se."nombreEstadoRuta" = r."nombreEstado"
       and se."nombreMunicipioRuta" = r."nombreMunicipio"
       and se."nombreRuta" = r."nombreRuta"
    left join stats_rec sr
        on sr."nombreEstadoRuta" = r."nombreEstado"
       and sr."nombreMunicipioRuta" = r."nombreMunicipio"
       and sr."nombreRuta" = r."nombreRuta"
    where (p_estado is null or r."nombreEstado" = p_estado)
      and (
          p_categoria is null
          or exists (
              select 1 from "categoriaTematica" ct
              where ct."nombreEstado" = r."nombreEstado"
                and ct."nombreMunicipio" = r."nombreMunicipio"
                and ct."nombreRuta" = r."nombreRuta"
                and ct."nombreCategoria" = p_categoria
          )
      )
      and coalesce(se.cant_eval, 0) >= p_min_eval
    order by "promedioCalificacion" desc, "promedioSeguridad" desc, "cantidadEvaluaciones" desc;
$$;
