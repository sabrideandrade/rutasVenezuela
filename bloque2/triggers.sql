-- LIMPIEZA PREVIA PARA RE-EJECUCION LIMPIA
-- ============================================================================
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

-- ============================================================================
-- TRIGGER 1 [RR-25]: Especializacion total y disjunta de Ruta
-- Verifica al final de la transaccion (DEFERRABLE) que cada ruta exista
-- unicamente en rutaFija o en rutaDinamica segun su columna tipoRuta.
-- ============================================================================
create or replace function fn_validar_ruta_subtipo()
returns trigger
language plpgsql
as $$
declare
    v_estado    varchar(60);
    v_municipio varchar(80);
    v_ruta      varchar(120);
    v_tipo      varchar(15);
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
        raise exception 'RR-25: La ruta "%" tiene tipoRuta=''fija'', pero no esta en rutaFija.', v_ruta;
    end if;

    if v_tipo = 'dinamica' and v_en_din <> 1 then
        raise exception 'RR-25: La ruta "%" tiene tipoRuta=''dinamica'', pero no esta en rutaDinamica.', v_ruta;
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
    v_ruta      varchar(120);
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
    v_ruta      varchar(120);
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
-- TRIGGER 4 [RR-31]: La primera y ultima etapa de toda ruta deben ser Hitos
-- ============================================================================
create or replace function fn_validar_etapa_extremos_hito()
returns trigger
language plpgsql
as $$
declare
    v_estado    varchar(60);
    v_municipio varchar(80);
    v_ruta      varchar(120);
    v_max       integer;
    v_hito_ini  varchar(120);
    v_hito_fin  varchar(120);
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
-- TRIGGER 5: Inmutabilidad de Evaluacion (bloquea UPDATE)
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
-- TRIGGER 6 [RR-37 / RR-38]: Solo se evaluan rutas completadas o hitos visitados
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
-- TRIGGER 9 [RR-49]: Solo el Comercio dueno del servicio o un Guia valida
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
            -- Credencial de servicio: solo valida el comercio dueno del servicio o un guia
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
            -- Credencial de hito pagado: valida cualquier comercio aliado o guia certificado
            select (
                exists(select 1 from comercio c where c."idUsuario" = new."idUsuarioValida")
                or exists(select 1 from guia g where g."idUsuario" = new."idUsuarioValida")
            ) into v_autorizado;
        end if;

        if not v_autorizado then
            raise exception 'RR-49: El usuario % no esta autorizado para validar esta credencial.',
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
-- TRIGGER 10 [RR-45 / RR-46 / RR-47]: Estados terminales irreversibles y canje
-- dentro de fecha y rango horario autorizado
-- ============================================================================
create or replace function fn_validar_credencial_canje()
returns trigger
language plpgsql
as $$
begin
    if tg_op = 'UPDATE' and old."estadoPase" in ('canjeado', 'cancelado', 'vencido') then
        raise exception 'RR-45 / RR-46: La credencial % se encuentra en estado "%" y no puede modificarse.',
            old."codigoVerificacion", old."estadoPase";
    end if;

    if new."estadoPase" = 'canjeado' then
        if new."fechaHoraCanje"::date <> new."fechaProgramada" then
            raise exception 'RR-47: La fecha de canje (%) no coincide con la fecha programada (%).',
                new."fechaHoraCanje"::date, new."fechaProgramada";
        end if;

        if new."fechaHoraCanje"::time < new."horaInicio"
           or new."fechaHoraCanje"::time >= new."horaFin" then
            raise exception 'RR-47: La hora de canje (%) esta fuera del rango autorizado [% - %).',
                new."fechaHoraCanje"::time, new."horaInicio", new."horaFin";
        end if;
    end if;

    return new;
end;
$$;

create trigger trg_cred_canje_fecha_hora
before insert or update on credencial
for each row execute function fn_validar_credencial_canje();
