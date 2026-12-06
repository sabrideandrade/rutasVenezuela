--  Transporte, Vias e Incidencias: triggers
--  Las funciones de trigger son "security definer": validan con los permisos
--  del dueno de las tablas, sin importar con que rol se conecte la aplicacion.

-- ---------------------------------------------------------------------
-- RR-51: toda via tiene al menos un tramo.
-- Constraint trigger diferido: se valida al hacer COMMIT, para poder
-- insertar la via y luego sus tramos en la misma transaccion.
-- ---------------------------------------------------------------------
create or replace function fn_via_tiene_tramo() returns trigger
language plpgsql security definer set search_path = public as $$
declare
    v_codigo varchar;
begin
    if tg_table_name = 'via' then
        v_codigo := new."codigoVia";
    else
        v_codigo := old."codigoVia";
    end if;

    if exists (select 1 from via where "codigoVia" = v_codigo)
       and not exists (select 1 from tramo where "codigoVia" = v_codigo) then
        raise exception 'RR-51: la via % debe tener al menos un tramo', v_codigo;
    end if;
    return null;
end;
$$;

drop trigger if exists trg_via_tiene_tramo on via;
create constraint trigger trg_via_tiene_tramo
    after insert on via
    deferrable initially deferred
    for each row execute function fn_via_tiene_tramo();

drop trigger if exists trg_tramo_via_no_vacia on tramo;
create constraint trigger trg_tramo_via_no_vacia
    after delete or update of "codigoVia" on tramo
    deferrable initially deferred
    for each row execute function fn_via_tiene_tramo();

-- ---------------------------------------------------------------------
-- RR-56: toda parada esta asociada al menos a una via que no este
-- cerrada permanentemente. Tambien diferido.
-- ---------------------------------------------------------------------
create or replace function fn_validar_via_parada(p_codigo_oficial varchar)
returns void
language plpgsql security definer set search_path = public as $$
begin
    if exists (select 1 from "paradaTransporte" where "codigoOficial" = p_codigo_oficial)
       and not exists (select 1
                         from "paradaVia" pv
                         join via v on v."codigoVia" = pv."codigoVia"
                        where pv."codigoOficial" = p_codigo_oficial
                          and v."estadoVia" <> 'cerradaPermanentemente') then
        raise exception 'RR-56: la parada % debe estar asociada a una via que no este cerrada permanentemente',
                        p_codigo_oficial;
    end if;
end;
$$;

create or replace function fn_parada_tiene_via() returns trigger
language plpgsql security definer set search_path = public as $$
declare
    -- cursor explicito con parametro: paradas que usan una via
    c_paradas cursor (p_via varchar) for
        select "codigoOficial" from "paradaVia" where "codigoVia" = p_via;
begin
    if tg_table_name = 'paradaTransporte' then
        perform fn_validar_via_parada(new."codigoOficial");
    elsif tg_table_name = 'paradaVia' then
        perform fn_validar_via_parada(old."codigoOficial");
    else  -- cambio de estado de una via: revisar todas sus paradas
        for r in c_paradas(new."codigoVia") loop
            perform fn_validar_via_parada(r."codigoOficial");
        end loop;
    end if;
    return null;
end;
$$;

drop trigger if exists trg_parada_tiene_via on "paradaTransporte";
create constraint trigger trg_parada_tiene_via
    after insert on "paradaTransporte"
    deferrable initially deferred
    for each row execute function fn_parada_tiene_via();

drop trigger if exists trg_paradavia_no_huerfana on "paradaVia";
create constraint trigger trg_paradavia_no_huerfana
    after delete or update on "paradaVia"
    deferrable initially deferred
    for each row execute function fn_parada_tiene_via();

drop trigger if exists trg_via_cerrada_paradas on via;
create constraint trigger trg_via_cerrada_paradas
    after update of "estadoVia" on via
    deferrable initially deferred
    for each row
    when (new."estadoVia" = 'cerradaPermanentemente')
    execute function fn_parada_tiene_via();

-- ---------------------------------------------------------------------
-- RR-57 (parte 1): cuando una via pasa a cierre total, sus paradas
-- activas pasan automaticamente a mantenimiento.
-- ---------------------------------------------------------------------
create or replace function fn_cierre_via_paradas() returns trigger
language plpgsql security definer set search_path = public as $$
declare
    v_afectadas integer;
begin
    update "paradaTransporte" p
       set "disponibilidadOperativa" = 'enMantenimiento'
     where p."disponibilidadOperativa" = 'activa'
       and exists (select 1 from "paradaVia" pv
                    where pv."codigoOficial" = p."codigoOficial"
                      and pv."codigoVia" = new."codigoVia");
    get diagnostics v_afectadas = row_count;
    if v_afectadas > 0 then
        raise notice 'RR-57: la via % tiene cierre total; % parada(s) pasaron a mantenimiento',
                     new."codigoVia", v_afectadas;
    end if;
    return null;
end;
$$;

drop trigger if exists trg_cierre_via_paradas on via;
create trigger trg_cierre_via_paradas
    after update of "estadoVia" on via
    for each row
    when (new."estadoVia" = 'cierreTotal' and old."estadoVia" is distinct from 'cierreTotal')
    execute function fn_cierre_via_paradas();

-- ---------------------------------------------------------------------
-- RR-57 (parte 2): una parada no puede quedar activa si alguna de sus
-- vias adyacentes tiene cierre total.
-- ---------------------------------------------------------------------
-- funcion comun: devuelve una via con cierre total adyacente a la parada
create or replace function fn_via_cierre_total_de(p_codigo_oficial varchar)
returns varchar
language plpgsql stable security definer set search_path = public as $$
declare
    v_via varchar;
begin
    select pv."codigoVia" into v_via
      from "paradaVia" pv
      join via v on v."codigoVia" = pv."codigoVia"
     where pv."codigoOficial" = p_codigo_oficial
       and v."estadoVia" = 'cierreTotal'
     limit 1;
    return v_via;
end;
$$;

-- al activar una parada
create or replace function fn_parada_activa_sin_cierre() returns trigger
language plpgsql security definer set search_path = public as $$
declare
    v_via varchar;
begin
    v_via := fn_via_cierre_total_de(new."codigoOficial");
    if v_via is not null then
        raise exception 'RR-57: la parada % no puede estar activa porque la via % tiene cierre total',
                        new."codigoOficial", v_via;
    end if;
    return new;
end;
$$;

drop trigger if exists trg_parada_activa_sin_cierre on "paradaTransporte";
create trigger trg_parada_activa_sin_cierre
    before update of "disponibilidadOperativa" on "paradaTransporte"
    for each row
    when (new."disponibilidadOperativa" = 'activa')
    execute function fn_parada_activa_sin_cierre();

-- al asociar una parada activa con una via
create or replace function fn_paradavia_sin_cierre() returns trigger
language plpgsql security definer set search_path = public as $$
begin
    if exists (select 1
                 from "paradaTransporte" p
                 join via v on v."codigoVia" = new."codigoVia"
                where p."codigoOficial" = new."codigoOficial"
                  and p."disponibilidadOperativa" = 'activa'
                  and v."estadoVia" = 'cierreTotal') then
        raise exception 'RR-57: la parada activa % no puede asociarse a la via % porque tiene cierre total',
                        new."codigoOficial", new."codigoVia";
    end if;
    return new;
end;
$$;

drop trigger if exists trg_paradavia_sin_cierre on "paradaVia";
create trigger trg_paradavia_sin_cierre
    before insert or update on "paradaVia"
    for each row execute function fn_paradavia_sin_cierre();

-- ---------------------------------------------------------------------
-- RR-66 y RR-67: al registrar una incidencia
--   * solo la reporta un visitante, un guia o una institucion
--   * si reporta un visitante o un guia queda preliminar
--   * si reporta una institucion queda confirmada y activa de una vez
-- ---------------------------------------------------------------------
create or replace function fn_incidencia_registro() returns trigger
language plpgsql security definer set search_path = public as $$
declare
    v_tipo varchar;
    v_rif varchar;
begin
    v_tipo := tipo_usuario(new."idUsuarioReporta");

    if v_tipo is null or v_tipo not in ('visitante', 'guia', 'institucion') then
        raise exception 'RR-66: solo un visitante, un guia o una institucion puede reportar incidencias (el usuario % es %)',
                        new."idUsuarioReporta", coalesce(v_tipo, 'desconocido');
    end if;

    if v_tipo = 'institucion' then
        select rif into v_rif from institucion where "idUsuario" = new."idUsuarioReporta";
        new."estadoConfirmacion" := 'confirmado';
        new."estadoReporte" := 'activo';
        new."rifConfirma" := v_rif;
    else
        new."estadoConfirmacion" := 'preliminar';
        new."estadoReporte" := null;
        new."rifConfirma" := null;
    end if;
    new."rifCierra" := null;

    -- RR-68: no se registra como activa una incidencia ya vencida
    if new."estadoReporte" = 'activo' and new."fechaEstimadaResolucion" < now() then
        raise exception 'RR-68: la fecha estimada de resolucion (%) ya paso', new."fechaEstimadaResolucion";
    end if;

    return new;
end;
$$;

drop trigger if exists trg_incidencia_registro on incidencia;
create trigger trg_incidencia_registro
    before insert on incidencia
    for each row execute function fn_incidencia_registro();

-- ---------------------------------------------------------------------
-- Reglas al actualizar una incidencia
--   * no se cambia quien la reporto
--   * una incidencia resuelta no se reabre ni se modifica
--   * RR-68: no se puede confirmar (activar) una incidencia vencida
-- ---------------------------------------------------------------------
create or replace function fn_incidencia_actualizacion() returns trigger
language plpgsql security definer set search_path = public as $$
begin
    if new."idUsuarioReporta" <> old."idUsuarioReporta" then
        raise exception 'No se puede cambiar el usuario que reporto la incidencia %', old."numeroReporte";
    end if;

    if old."estadoReporte" = 'resuelto' then
        raise exception 'La incidencia % ya fue cerrada por la institucion % y no puede modificarse',
                        old."numeroReporte", old."rifCierra";
    end if;

    if new."estadoReporte" = 'activo' and old."estadoReporte" is null
       and fecha_resolucion_vigente(old."numeroReporte") < now() then
        raise exception 'RR-68: la incidencia % esta vencida; registre una prorroga antes de confirmarla',
                        old."numeroReporte";
    end if;

    return new;
end;
$$;

drop trigger if exists trg_incidencia_actualizacion on incidencia;
create trigger trg_incidencia_actualizacion
    before update on incidencia
    for each row execute function fn_incidencia_actualizacion();

-- ---------------------------------------------------------------------
-- RR-70: la nueva fecha de una prorroga es posterior a la fecha estimada
-- de resolucion (y a la ultima prorroga). Solo se prorroga lo que no
-- esta resuelto.
-- ---------------------------------------------------------------------
create or replace function fn_validar_prorroga() returns trigger
language plpgsql security definer set search_path = public as $$
declare
    v_inc incidencia%rowtype;
    v_ultima timestamptz;
begin
    select * into v_inc from incidencia where "numeroReporte" = new."numeroReporte";

    if v_inc."estadoReporte" = 'resuelto' then
        raise exception 'La incidencia % ya esta resuelta; no admite prorrogas', new."numeroReporte";
    end if;

    if new."nuevaFecha" <= v_inc."fechaEstimadaResolucion" then
        raise exception 'RR-70: la prorroga (%) debe ser posterior a la fecha estimada de resolucion (%)',
                        new."nuevaFecha", v_inc."fechaEstimadaResolucion";
    end if;

    select max("nuevaFecha") into v_ultima
      from "prorrogaIncidencia"
     where "numeroReporte" = new."numeroReporte"
       and "nuevaFecha" <> coalesce(old."nuevaFecha", 'infinity');

    if v_ultima is not null and new."nuevaFecha" <= v_ultima then
        raise exception 'La prorroga (%) debe ser posterior a la ultima prorroga registrada (%)',
                        new."nuevaFecha", v_ultima;
    end if;

    if trim(new.justificacion) = '' then
        raise exception 'Toda prorroga requiere una justificacion';
    end if;

    return new;
end;
$$;

drop trigger if exists trg_validar_prorroga on "prorrogaIncidencia";
create trigger trg_validar_prorroga
    before insert or update on "prorrogaIncidencia"
    for each row execute function fn_validar_prorroga();
