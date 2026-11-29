-- Limpieza previa para permitir re-ejecución limpia
drop trigger if exists trg_ruta_subtipo on ruta;
drop trigger if exists trg_ruta_fija_subtipo on "rutaFija";
drop trigger if exists trg_ruta_dinamica_subtipo on "rutaDinamica";
drop trigger if exists trg_ruta_min_etapas on ruta;
drop trigger if exists trg_etapa_min_etapas on etapa;
drop trigger if exists trg_etapa_secuencia on etapa;
drop trigger if exists trg_etapa_extremos_hito on etapa;
drop trigger if exists trg_eval_no_update on evaluacion;
drop trigger if exists trg_eval_verificacion on evaluacion;
drop trigger if exists trg_cred_no_delete on credencial;
drop trigger if exists trg_cred_hito_libre_acceso on credencial;
drop trigger if exists trg_cred_validador_autorizado on credencial;
drop trigger if exists trg_cred_canje_fecha_hora on credencial;

drop function if exists fn_validar_ruta_subtipo() cascade;
drop function if exists fn_validar_ruta_min_etapas() cascade;
drop function if exists fn_validar_etapa_secuencia() cascade;
drop function if exists fn_validar_etapa_extremos_hito() cascade;
drop function if exists fn_bloquear_update_evaluacion() cascade;
drop function if exists fn_verificar_evaluacion() cascade;
drop function if exists fn_bloquear_delete_credencial() cascade;
drop function if exists fn_validar_credencial_hito() cascade;
drop function if exists fn_validar_credencial_validador() cascade;
drop function if exists fn_validar_credencial_canje() cascade;
drop procedure if exists sp_crear_ruta_completa(varchar, varchar, varchar, numeric, time, varchar, varchar, varchar, varchar, jsonb, text[], text[]);
drop procedure if exists sp_canjear_credencial(varchar, integer);
drop function if exists fn_itinerario_ruta(varchar, varchar, varchar);
drop function if exists fn_ranking_rutas(varchar, varchar, integer);

-- ============================================================================
-- TRIGGER 1 [RR-25]: Especialización total y disjunta de Ruta
-- Verifica al final de la transacción (DEFERRABLE) que cada ruta exista
-- únicamente en rutaFija o en rutaDinamica según su columna tipoRuta.
-- ============================================================================
create or replace function fn_validar_ruta_subtipo()
returns trigger
language plpgsql
as $$
declare
    v_estado    varchar(60);
    v_municipio varchar(80);
    v_ruta      varchar(200);
    v_tipo      varchar(10);
    v_en_fija   integer;
    v_en_din    integer;
begin
    if tg_table_name = 'ruta' then
        if tg_op = 'DELETE' then
            return null;
        end if;
        v_estado    := new."nombreEstado";
        v_municipio := new."nombreMunicipio";
        v_ruta      := new."nombreRuta";
    else
        v_estado    := coalesce(new."nombreEstado", old."nombreEstado");
        v_municipio := coalesce(new."nombreMunicipio", old."nombreMunicipio");
        v_ruta      := coalesce(new."nombreRuta", old."nombreRuta");
    end if;

    select "tipoRuta" into v_tipo
    from ruta
    where "nombreEstado" = v_estado
      and "nombreMunicipio" = v_municipio
      and "nombreRuta" = v_ruta;

    if not found then
        return null;
    end if;

    select count(*) into v_en_fija
    from "rutaFija"
    where "nombreEstado" = v_estado
      and "nombreMunicipio" = v_municipio
      and "nombreRuta" = v_ruta;

    select count(*) into v_en_din
    from "rutaDinamica"
    where "nombreEstado" = v_estado
      and "nombreMunicipio" = v_municipio
      and "nombreRuta" = v_ruta;

    if (v_en_fija + v_en_din) <> 1 then
        raise exception 'RR-25: La ruta "%" (%, %) debe pertenecer exactamente a rutaFija o rutaDinamica (fija=%, dinamica=%).',
            v_ruta, v_estado, v_municipio, v_en_fija, v_en_din;
    end if;

    if v_tipo = 'fija' and v_en_fija <> 1 then
        raise exception 'RR-25: La ruta "%" tiene tipoRuta=''fija'', pero no está en rutaFija.', v_ruta;
    end if;

    if v_tipo = 'dinamica' and v_en_din <> 1 then
        raise exception 'RR-25: La ruta "%" tiene tipoRuta=''dinamica'', pero no está en rutaDinamica.', v_ruta;
    end if;

    return null;
end;
$$;

create constraint trigger trg_ruta_subtipo
after insert or update on ruta
deferrable initially deferred
for each row execute function fn_validar_ruta_subtipo();

create constraint trigger trg_ruta_fija_subtipo
after insert or update or delete on "rutaFija"
deferrable initially deferred
for each row execute function fn_validar_ruta_subtipo();

create constraint trigger trg_ruta_dinamica_subtipo
after insert or update or delete on "rutaDinamica"
deferrable initially deferred
for each row execute function fn_validar_ruta_subtipo();

-- ============================================================================
-- TRIGGER 2 [RR-27]: Toda ruta debe tener al menos 2 etapas (origen y destino)
-- ============================================================================
create or replace function fn_validar_ruta_min_etapas()
returns trigger
language plpgsql
as $$
declare
    v_estado    varchar(60);
    v_municipio varchar(80);
    v_ruta      varchar(200);
    v_existe    boolean;
    v_total     integer;
begin
    if tg_table_name = 'ruta' then
        v_estado    := new."nombreEstado";
        v_municipio := new."nombreMunicipio";
        v_ruta      := new."nombreRuta";
    else
        v_estado    := coalesce(new."nombreEstadoRuta", old."nombreEstadoRuta");
        v_municipio := coalesce(new."nombreMunicipioRuta", old."nombreMunicipioRuta");
        v_ruta      := coalesce(new."nombreRuta", old."nombreRuta");
    end if;

    select exists(
        select 1 from ruta
        where "nombreEstado" = v_estado
          and "nombreMunicipio" = v_municipio
          and "nombreRuta" = v_ruta
    ) into v_existe;

    if not v_existe then
        return null;
    end if;

    select count(*) into v_total
    from etapa
    where "nombreEstadoRuta" = v_estado
      and "nombreMunicipioRuta" = v_municipio
      and "nombreRuta" = v_ruta;

    if v_total < 2 then
        raise exception 'RR-27: La ruta "%" (%, %) debe tener al menos 2 etapas (actual: %).',
            v_ruta, v_estado, v_municipio, v_total;
    end if;

    return null;
end;
$$;

create constraint trigger trg_ruta_min_etapas
after insert on ruta
deferrable initially deferred
for each row execute function fn_validar_ruta_min_etapas();

create constraint trigger trg_etapa_min_etapas
after insert or delete on etapa
deferrable initially deferred
for each row execute function fn_validar_ruta_min_etapas();

-- ============================================================================
-- TRIGGER 3 [RR-30]: Etapas numeradas consecutivamente desde 1 sin saltos
-- ============================================================================
create or replace function fn_validar_etapa_secuencia()
returns trigger
language plpgsql
as $$
declare
    v_estado    varchar(60);
    v_municipio varchar(80);
    v_ruta      varchar(200);
    v_total     integer;
    v_min       integer;
    v_max       integer;
begin
    v_estado    := coalesce(new."nombreEstadoRuta", old."nombreEstadoRuta");
    v_municipio := coalesce(new."nombreMunicipioRuta", old."nombreMunicipioRuta");
    v_ruta      := coalesce(new."nombreRuta", old."nombreRuta");

    select count(*), min("numeroSecuencia"), max("numeroSecuencia")
    into v_total, v_min, v_max
    from etapa
    where "nombreEstadoRuta" = v_estado
      and "nombreMunicipioRuta" = v_municipio
      and "nombreRuta" = v_ruta;

    if v_total = 0 then
        return null;
    end if;

    if v_min <> 1 or v_max <> v_total then
        raise exception 'RR-30: Las etapas de "%" deben numerarse consecutivamente desde 1 sin saltos (min=%, max=%, total=%).',
            v_ruta, v_min, v_max, v_total;
    end if;

    return null;
end;
$$;

create constraint trigger trg_etapa_secuencia
after insert or update or delete on etapa
deferrable initially deferred
for each row execute function fn_validar_etapa_secuencia();

-- ============================================================================
-- TRIGGER 4 [RR-31]: La primera y última etapa de toda ruta deben ser Hitos
-- ============================================================================
create or replace function fn_validar_etapa_extremos_hito()
returns trigger
language plpgsql
as $$
declare
    v_estado   varchar(60);
    v_municipio varchar(80);
    v_ruta     varchar(200);
    v_max      integer;
    v_hito_ini varchar(120);
    v_hito_fin varchar(120);
begin
    v_estado    := coalesce(new."nombreEstadoRuta", old."nombreEstadoRuta");
    v_municipio := coalesce(new."nombreMunicipioRuta", old."nombreMunicipioRuta");
    v_ruta      := coalesce(new."nombreRuta", old."nombreRuta");

    select max("numeroSecuencia") into v_max
    from etapa
    where "nombreEstadoRuta" = v_estado
      and "nombreMunicipioRuta" = v_municipio
      and "nombreRuta" = v_ruta;

    if v_max is null then
        return null;
    end if;

    select "nombreHito" into v_hito_ini
    from etapa
    where "nombreEstadoRuta" = v_estado
      and "nombreMunicipioRuta" = v_municipio
      and "nombreRuta" = v_ruta
      and "numeroSecuencia" = 1;

    if v_hito_ini is null then
        raise exception 'RR-31: La etapa inicial (secuencia 1) de "%" debe ser un hito, no una parada.', v_ruta;
    end if;

    select "nombreHito" into v_hito_fin
    from etapa
    where "nombreEstadoRuta" = v_estado
      and "nombreMunicipioRuta" = v_municipio
      and "nombreRuta" = v_ruta
      and "numeroSecuencia" = v_max;

    if v_hito_fin is null then
        raise exception 'RR-31: La etapa final (secuencia %) de "%" debe ser un hito, no una parada.', v_max, v_ruta;
    end if;

    return null;
end;
$$;

create constraint trigger trg_etapa_extremos_hito
after insert or update or delete on etapa
deferrable initially deferred
for each row execute function fn_validar_etapa_extremos_hito();

-- ============================================================================
-- TRIGGER 5: Inmutabilidad de Evaluación (bloquea UPDATE)
-- ============================================================================
create or replace function fn_bloquear_update_evaluacion()
returns trigger
language plpgsql
as $$
begin
    raise exception 'Regla de negocio: Las evaluaciones son inmutables y no pueden editarse (codigoResena=%).',
        old."codigoResena";
end;
$$;

create trigger trg_eval_no_update
before update on evaluacion
for each row execute function fn_bloquear_update_evaluacion();

-- ============================================================================
-- TRIGGER 6 [RR-37 / RR-38]: Solo se evalúan rutas completadas o hitos visitados
-- ============================================================================
create or replace function fn_verificar_evaluacion()
returns trigger
language plpgsql
as $$
declare
    v_verificado boolean := false;
begin
    if new."nombreRuta" is not null then
        select exists(
            select 1 from recorrido r
            where r."tipoDocumento" = new."tipoDocumento"
              and r."numeroDocumento" = new."numeroDocumento"
              and r."nombreEstadoRuta" = new."nombreEstadoRuta"
              and r."nombreMunicipioRuta" = new."nombreMunicipioRuta"
              and r."nombreRuta" = new."nombreRuta"
              and r."estadoRecorrido" = 'completado'
        ) into v_verificado;

        if not v_verificado then
            raise exception 'RR-37: El visitante %-% no ha completado la ruta "%".',
                new."tipoDocumento", new."numeroDocumento", new."nombreRuta";
        end if;
    elsif new."nombreHito" is not null then
        select exists(
            select 1 from "visitaHito" vh
            where vh."tipoDocumento" = new."tipoDocumento"
              and vh."numeroDocumento" = new."numeroDocumento"
              and vh."nombreEstadoHito" = new."nombreEstadoHito"
              and vh."nombreMunicipioHito" = new."nombreMunicipioHito"
              and vh."nombreParroquia" = new."nombreParroquia"
              and vh."nombreHito" = new."nombreHito"
        ) into v_verificado;

        if not v_verificado then
            raise exception 'RR-38: El visitante %-% no tiene visita registrada en "%".',
                new."tipoDocumento", new."numeroDocumento", new."nombreHito";
        end if;
    end if;

    new."verificacionRecorrido" := true;
    return new;
end;
$$;

create trigger trg_eval_verificacion
before insert on evaluacion
for each row execute function fn_verificar_evaluacion();

-- ============================================================================
-- TRIGGER 7 [RR-45]: Bloqueo de DELETE sobre Credencial (comprobante financiero)
-- ============================================================================
create or replace function fn_bloquear_delete_credencial()
returns trigger
language plpgsql
as $$
begin
    raise exception 'RR-45: No se permite eliminar credenciales (%). Cambie estadoPase a ''cancelado''.',
        old."codigoVerificacion";
end;
$$;

create trigger trg_cred_no_delete
before delete on credencial
for each row execute function fn_bloquear_delete_credencial();

-- ============================================================================
-- TRIGGER 8 [RR-44]: Credencial de hito solo para recintos pagados (libreAcceso = false)
-- ============================================================================
create or replace function fn_validar_credencial_hito()
returns trigger
language plpgsql
as $$
declare
    v_libre_acceso boolean;
begin
    if new."nombreHito" is not null then
        select "libreAcceso" into v_libre_acceso
        from hito
        where "nombreEstado" = new."nombreEstadoHito"
          and "nombreMunicipio" = new."nombreMunicipioHito"
          and "nombreParroquia" = new."nombreParroquia"
          and "nombreHito" = new."nombreHito";

        if v_libre_acceso is true then
            raise exception 'RR-44: El hito "%" es de libre acceso y no requiere credencial digital.',
                new."nombreHito";
        end if;
    end if;

    return new;
end;
$$;

create trigger trg_cred_hito_libre_acceso
before insert or update on credencial
for each row execute function fn_validar_credencial_hito();

-- ============================================================================
-- TRIGGER 9 [RR-49]: Solo el Comercio dueño del servicio o un Guía valida
-- ============================================================================
create or replace function fn_validar_credencial_validador()
returns trigger
language plpgsql
as $$
declare
    v_autorizado boolean := false;
begin
    if new."idUsuarioValida" is not null then
        if new.rif is not null then
            -- Credencial de servicio: solo valida el comercio dueño del servicio o un guía
            select (
                exists(
                    select 1 from comercio c
                    where c."idUsuario" = new."idUsuarioValida"
                      and c.rif = new.rif
                )
                or exists(
                    select 1 from guia g
                    where g."idUsuario" = new."idUsuarioValida"
                )
            ) into v_autorizado;
        else
            -- Credencial de hito pagado: valida cualquier comercio aliado o guía certificado
            select (
                exists(select 1 from comercio c where c."idUsuario" = new."idUsuarioValida")
                or exists(select 1 from guia g where g."idUsuario" = new."idUsuarioValida")
            ) into v_autorizado;
        end if;

        if not v_autorizado then
            raise exception 'RR-49: El usuario % no está autorizado para validar esta credencial.',
                new."idUsuarioValida";
        end if;
    end if;

    return new;
end;
$$;

create trigger trg_cred_validador_autorizado
before insert or update on credencial
for each row execute function fn_validar_credencial_validador();

-- ============================================================================
-- TRIGGER 10 [RR-46 / RR-47]: Canje único, irreversible y dentro de horario
-- ============================================================================
create or replace function fn_validar_credencial_canje()
returns trigger
language plpgsql
as $$
begin
    if tg_op = 'UPDATE' and old."estadoPase" = 'canjeado' then
        raise exception 'RR-46: La credencial % ya fue canjeada y no puede modificarse.',
            old."codigoVerificacion";
    end if;

    if new."estadoPase" = 'canjeado' then
        if new."fechaHoraCanje"::date <> new."fechaProgramada" then
            raise exception 'RR-47: La fecha de canje (%) no coincide con la fecha programada (%).',
                new."fechaHoraCanje"::date, new."fechaProgramada";
        end if;

        if new."fechaHoraCanje"::time < new."horaInicio"
           or new."fechaHoraCanje"::time >= new."horaFin" then
            raise exception 'RR-47: La hora de canje (%) está fuera del rango autorizado [% - %).',
                new."fechaHoraCanje"::time, new."horaInicio", new."horaFin";
        end if;
    end if;

    return new;
end;
$$;

create trigger trg_cred_canje_fecha_hora
before insert or update on credencial
for each row execute function fn_validar_credencial_canje();

-- ============================================================================
-- PROCEDIMIENTO ALMACENADO 1: sp_crear_ruta_completa
-- Crea una ruta completa (Ruta + Subtipo + Etapas + Temáticas + Preferencias)
-- en una única operación atómica e idempotente.
-- ============================================================================
create or replace procedure sp_crear_ruta_completa(
    p_estado           varchar(60),
    p_municipio        varchar(80),
    p_nombre_ruta      varchar(200),
    p_duracion         numeric(8,2),
    p_horario_inicio   time,
    p_nivel_dificultad varchar(30),
    p_tipo_ruta        varchar(10),
    p_tipo_doc         varchar(20),
    p_num_doc          varchar(30),
    p_etapas           jsonb,
    p_categorias       text[] default '{}',
    p_preferencias     text[] default '{}'
)
language plpgsql
as $$
declare
    v_etapa jsonb;
    v_cat   text;
    v_pref  text;
begin
    -- Evita error si la ruta ya existe al re-ejecutar scripts de carga
    if exists (
        select 1 from ruta
        where "nombreEstado" = p_estado
          and "nombreMunicipio" = p_municipio
          and "nombreRuta" = p_nombre_ruta
    ) then
        return;
    end if;

    insert into ruta (
        "nombreEstado", "nombreMunicipio", "nombreRuta",
        "duracionEstimada", "mejorHorarioInicio", "nivelDificultad", "tipoRuta"
    ) values (
        p_estado, p_municipio, p_nombre_ruta,
        p_duracion, p_horario_inicio, p_nivel_dificultad, p_tipo_ruta
    );

    if p_tipo_ruta = 'fija' then
        insert into "rutaFija" ("nombreEstado", "nombreMunicipio", "nombreRuta")
        values (p_estado, p_municipio, p_nombre_ruta);
    elsif p_tipo_ruta = 'dinamica' then
        insert into "rutaDinamica" (
            "nombreEstado", "nombreMunicipio", "nombreRuta",
            "tipoDocumento", "numeroDocumento"
        ) values (
            p_estado, p_municipio, p_nombre_ruta,
            p_tipo_doc, p_num_doc
        );
    end if;

    for v_etapa in select * from jsonb_array_elements(p_etapas)
    loop
        insert into etapa (
            "nombreEstadoRuta", "nombreMunicipioRuta", "nombreRuta",
            "numeroSecuencia", "modoTransporte", "tiempoDesdeAnterior",
            "nombreEstadoHito", "nombreMunicipioHito", "nombreParroquia", "nombreHito",
            "codigoOficial", "codigoVia"
        ) values (
            p_estado, p_municipio, p_nombre_ruta,
            (v_etapa->>'numeroSecuencia')::integer,
            v_etapa->>'modoTransporte',
            (v_etapa->>'tiempoDesdeAnterior')::numeric,
            v_etapa->>'nombreEstadoHito',
            v_etapa->>'nombreMunicipioHito',
            v_etapa->>'nombreParroquia',
            v_etapa->>'nombreHito',
            v_etapa->>'codigoOficial',
            v_etapa->>'codigoVia'
        );
    end loop;

    foreach v_cat in array p_categorias
    loop
        insert into tematica ("nombreEstado", "nombreMunicipio", "nombreRuta", "nombreCategoria")
        values (p_estado, p_municipio, p_nombre_ruta, v_cat);
    end loop;

    foreach v_pref in array p_preferencias
    loop
        insert into "preferenciaTransporte" (
            "nombreEstado", "nombreMunicipio", "nombreRuta", "preferenciaTransporte"
        ) values (
            p_estado, p_municipio, p_nombre_ruta, v_pref
        );
    end loop;
end;
$$;

-- ============================================================================
-- PROCEDIMIENTO ALMACENADO 2: sp_canjear_credencial
-- Ejecuta el canje único de una credencial usando la hora oficial de Venezuela
-- (UTC-4) para evitar desfases con el reloj UTC de Supabase.
-- ============================================================================
create or replace procedure sp_canjear_credencial(
    p_codigo            varchar(50),
    p_id_usuario_valida integer
)
language plpgsql
as $$
declare
    v_estado_actual varchar(20);
begin
    select "estadoPase" into v_estado_actual
    from credencial
    where "codigoVerificacion" = p_codigo
    for update;

    if not found then
        raise exception 'No existe la credencial con código "%".', p_codigo;
    end if;

    if v_estado_actual <> 'emitido' then
        raise exception 'La credencial "%" no puede canjearse porque su estado es "%".',
            p_codigo, v_estado_actual;
    end if;

    update credencial
    set "estadoPase"      = 'canjeado',
        "idUsuarioValida" = p_id_usuario_valida,
        "fechaHoraCanje"  = (current_timestamp at time zone 'America/Caracas')
    where "codigoVerificacion" = p_codigo;
end;
$$;

-- ============================================================================
-- FUNCIÓN ALMACENADA 1 (Pantalla P05 - Cursor): fn_itinerario_ruta
-- Recorre las etapas de una ruta mediante un cursor FOR y acumula el tiempo
-- estimado de llegada desde el punto de inicio (HU-32 / HU-68-C).
-- ============================================================================
create or replace function fn_itinerario_ruta(
    p_estado      varchar(60),
    p_municipio   varchar(80),
    p_nombre_ruta varchar(200)
)
returns table (
    numero_secuencia      integer,
    tipo_paso             varchar(20),
    nombre_punto          varchar(150),
    via_acceso            varchar(100),
    modo_transporte       varchar(50),
    minutos_tramo         numeric(8,2),
    minutos_acumulados    numeric(8,2)
)
language plpgsql
stable
as $$
declare
    r_etapa     record;
    v_acumulado numeric(8,2) := 0;
begin
    for r_etapa in
        select
            e."numeroSecuencia"     as seq,
            e."nombreHito"          as hito,
            pt."nombreParada"       as parada,
            v."nombreVia"           as via,
            e."modoTransporte"      as modo,
            coalesce(e."tiempoDesdeAnterior", 0) as mins
        from etapa e
        left join "paradaTransporte" pt
            on pt."codigoOficial" = e."codigoOficial"
        left join via v
            on v."codigoVia" = e."codigoVia"
        where e."nombreEstadoRuta" = p_estado
          and e."nombreMunicipioRuta" = p_municipio
          and e."nombreRuta" = p_nombre_ruta
        order by e."numeroSecuencia" asc
    loop
        v_acumulado := v_acumulado + r_etapa.mins;

        numero_secuencia   := r_etapa.seq;
        tipo_paso          := case when r_etapa.hito is not null then 'Hito' else 'Parada' end;
        nombre_punto       := coalesce(r_etapa.hito, r_etapa.parada);
        via_acceso         := coalesce(r_etapa.via, 'Inicio del recorrido');
        modo_transporte    := coalesce(r_etapa.modo, 'Punto de partida');
        minutos_tramo      := r_etapa.mins;
        minutos_acumulados := v_acumulado;

        return next;
    end loop;
end;
$$;

-- ============================================================================
-- FUNCIÓN ALMACENADA 2 (Reporte REP04 / Pantalla P08): fn_ranking_rutas
-- Genera el ranking de rutas por calidad, seguridad y recorridos completados
-- (HU-79-R), pre-agregando métricas para evitar duplicación de filas.
-- ============================================================================
create or replace function fn_ranking_rutas(
    p_estado    varchar(60) default null,
    p_categoria varchar(60) default null,
    p_min_eval  integer     default 0
)
returns table (
    "nombreRuta"            varchar(200),
    "nombreEstado"          varchar(60),
    "nombreMunicipio"       varchar(80),
    "tipoRuta"              varchar(10),
    "nivelDificultad"       varchar(30),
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
              select 1 from tematica t
              where t."nombreEstado" = r."nombreEstado"
                and t."nombreMunicipio" = r."nombreMunicipio"
                and t."nombreRuta" = r."nombreRuta"
                and t."nombreCategoria" = p_categoria
          )
      )
      and coalesce(se.cant_eval, 0) >= p_min_eval
    order by "promedioCalificacion" desc, "promedioSeguridad" desc, "cantidadEvaluaciones" desc;
$$;
