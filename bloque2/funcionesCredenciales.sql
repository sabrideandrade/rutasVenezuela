-- Gestion de Credenciales Digitales (HU-49 a HU-52, Pantalla P06)
-- Nota: Credencial no posee funcion DELETE porque es un comprobante financiero.

drop function if exists sp_adquirir_credencial(varchar, date, time, numeric, integer, time, time, varchar, varchar, varchar, varchar, varchar, varchar, varchar, varchar);
drop function if exists fn_consultar_credencial(varchar);
drop function if exists sp_canjear_credencial(varchar, integer);
drop function if exists sp_cancelar_credencial(varchar);

--  Adquirir credencial digital para un hito pagado o un servicio (HU-49)
create or replace function sp_adquirir_credencial(
    p_codigo_verificacion    varchar(30),
    p_fecha_programada       date,
    p_hora_programada        time,
    p_monto_abonado          numeric(10,2),
    p_cantidad_beneficiarios integer,
    p_hora_inicio            time,
    p_hora_fin               time,
    p_tipo_doc               varchar(10),
    p_num_doc                varchar(20),
    p_estado_hito            varchar(60) default null,
    p_municipio_hito         varchar(60) default null,
    p_parroquia              varchar(60) default null,
    p_nombre_hito            varchar(120) default null,
    p_rif                    varchar(20) default null,
    p_nombre_servicio        varchar(120) default null
)
returns text
language plpgsql
as $$
begin
    insert into credencial (
        "codigoVerificacion", "fechaProgramada", "horaProgramada",
        "montoAbonado", "cantidadBeneficiarios", "estadoPase",
        "horaInicio", "horaFin", "tipoDocumento", "numeroDocumento",
        "nombreEstadoHito", "nombreMunicipioHito", "nombreParroquia", "nombreHito",
        rif, "nombreServicio"
    ) values (
        p_codigo_verificacion, p_fecha_programada, p_hora_programada,
        p_monto_abonado, p_cantidad_beneficiarios, 'emitido',
        p_hora_inicio, p_hora_fin, p_tipo_doc, p_num_doc,
        p_estado_hito, p_municipio_hito, p_parroquia, p_nombre_hito,
        p_rif, p_nombre_servicio
    );

    return 'Credencial ' || p_codigo_verificacion || ' emitida exitosamente.';
end;
$$;

-- Consultar estado y detalles de una credencial por su codigo (HU-50, HU-69-C, P06)
create or replace function fn_consultar_credencial(
    p_codigo varchar(30)
)
returns table (
    "codigoVerificacion"    varchar(30),
    "tipoDocumento"         varchar(10),
    "numeroDocumento"       varchar(20),
    destino_o_servicio      varchar(150),
    "fechaProgramada"       date,
    "horaProgramada"        time,
    "horaInicio"            time,
    "horaFin"               time,
    "cantidadBeneficiarios" integer,
    "montoAbonado"          numeric(10,2),
    "estadoPase"            varchar(20),
    "fechaHoraCanje"        timestamp
)
language sql
stable
as $$
    select
        c."codigoVerificacion",
        c."tipoDocumento",
        c."numeroDocumento",
        coalesce(c."nombreHito", c."nombreServicio") as destino_o_servicio,
        c."fechaProgramada",
        c."horaProgramada",
        c."horaInicio",
        c."horaFin",
        c."cantidadBeneficiarios",
        c."montoAbonado",
        c."estadoPase",
        c."fechaHoraCanje"
    from credencial c
    where c."codigoVerificacion" = p_codigo;
$$;

-- Validar y canjear una credencial digital en horario autorizado (HU-51, P06)
create or replace function sp_canjear_credencial(
    p_codigo            varchar(30),
    p_id_usuario_valida integer
)
returns text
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
        raise exception 'No existe la credencial con codigo "%".', p_codigo;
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

    return 'Credencial ' || p_codigo || ' canjeada exitosamente.';
end;
$$;

-- Cancelar una credencial emitida antes de su uso (HU-52)
create or replace function sp_cancelar_credencial(
    p_codigo varchar(30)
)
returns text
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
        raise exception 'No existe la credencial con codigo "%".', p_codigo;
    end if;

    if v_estado_actual <> 'emitido' then
        raise exception 'Solo se pueden cancelar credenciales en estado "emitido" (estado actual: "%").',
            v_estado_actual;
    end if;

    update credencial
    set "estadoPase" = 'cancelado'
    where "codigoVerificacion" = p_codigo;

    return 'Credencial ' || p_codigo || ' cancelada exitosamente.';
end;
$$;
