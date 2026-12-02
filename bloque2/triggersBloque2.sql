-- Triggers para reglas de integridad del Bloque 2

-- 0. LIMPIEZA DE TRIGGERS PREVIOS

drop trigger if exists trg_b2_ruta_especializacion on ruta;
drop trigger if exists trg_b2_ruta_fija_tipo on "rutaFija";
drop trigger if exists trg_b2_ruta_dinamica_tipo on "rutaDinamica";
drop trigger if exists trg_b2_ruta_etapas_min on ruta;
drop trigger if exists trg_b2_etapa_integridad on etapa;
drop trigger if exists trg_b2_evaluacion_verificar on evaluacion;
drop trigger if exists trg_b2_evaluacion_inmutable on evaluacion;
drop trigger if exists trg_b2_credencial_hito_pagado on credencial;
drop trigger if exists trg_b2_credencial_validacion on credencial;
drop trigger if exists trg_b2_credencial_no_eliminar on credencial;


-- 1. [RR-25] ESPECIALIZACION TOTAL Y DISJUNTA DE RUTA (FIJA VS DINAMICA)

create or replace function fn_trg_b2_ruta_especializacion()
returns trigger
language plpgsql
as $$
declare
    v_ruta        ruta%rowtype;
    v_en_fija     integer;
    v_en_dinamica integer;
begin
    select * into v_ruta
    from ruta
    where "nombreEstado" = new."nombreEstado"
      and "nombreMunicipio" = new."nombreMunicipio"
      and "nombreRuta" = new."nombreRuta";

    if not found then
        return null;
    end if;

    select count(*) into v_en_fija
    from "rutaFija"
    where "nombreEstado" = v_ruta."nombreEstado"
      and "nombreMunicipio" = v_ruta."nombreMunicipio"
      and "nombreRuta" = v_ruta."nombreRuta";

    select count(*) into v_en_dinamica
    from "rutaDinamica"
    where "nombreEstado" = v_ruta."nombreEstado"
      and "nombreMunicipio" = v_ruta."nombreMunicipio"
      and "nombreRuta" = v_ruta."nombreRuta";

    if v_ruta."tipoRuta" = 'fija' and (v_en_fija <> 1 or v_en_dinamica <> 0) then
        raise exception 'Integridad [RR-25]: La ruta fija "%" debe existir exclusivamente en rutaFija.', v_ruta."nombreRuta";
    end if;

    if v_ruta."tipoRuta" = 'dinamica' and (v_en_dinamica <> 1 or v_en_fija <> 0) then
        raise exception 'Integridad [RR-25]: La ruta dinamica "%" debe existir exclusivamente en rutaDinamica.', v_ruta."nombreRuta";
    end if;

    return null;
end;
$$;

create constraint trigger trg_b2_ruta_especializacion
after insert or update on ruta
deferrable initially deferred
for each row
execute function fn_trg_b2_ruta_especializacion();

create or replace function fn_trg_b2_ruta_subtipo_unico()
returns trigger
language plpgsql
as $$
declare
    v_tipo varchar(15);
begin
    select "tipoRuta" into v_tipo
    from ruta
    where "nombreEstado" = new."nombreEstado"
      and "nombreMunicipio" = new."nombreMunicipio"
      and "nombreRuta" = new."nombreRuta";

    if TG_TABLE_NAME = 'rutaFija' then
        if v_tipo <> 'fija' then
            raise exception 'Integridad [RR-25]: La ruta "%" no tiene tipoRuta = fija.', new."nombreRuta";
        end if;
        if exists (
            select 1 from "rutaDinamica"
            where "nombreEstado" = new."nombreEstado"
              and "nombreMunicipio" = new."nombreMunicipio"
              and "nombreRuta" = new."nombreRuta"
        ) then
            raise exception 'Integridad [RR-25]: La ruta "%" ya esta registrada como dinamica.', new."nombreRuta";
        end if;
    elsif TG_TABLE_NAME = 'rutaDinamica' then
        if v_tipo <> 'dinamica' then
            raise exception 'Integridad [RR-25]: La ruta "%" no tiene tipoRuta = dinamica.', new."nombreRuta";
        end if;
        if exists (
            select 1 from "rutaFija"
            where "nombreEstado" = new."nombreEstado"
              and "nombreMunicipio" = new."nombreMunicipio"
              and "nombreRuta" = new."nombreRuta"
        ) then
            raise exception 'Integridad [RR-25]: La ruta "%" ya esta registrada como fija.', new."nombreRuta";
        end if;
    end if;

    return new;
end;
$$;

create trigger trg_b2_ruta_fija_tipo
before insert or update on "rutaFija"
for each row
execute function fn_trg_b2_ruta_subtipo_unico();

create trigger trg_b2_ruta_dinamica_tipo
before insert or update on "rutaDinamica"
for each row
execute function fn_trg_b2_ruta_subtipo_unico();


-- 2. [RR-27, RR-30, RR-31] INTEGRIDAD DE ETAPAS DE RUTA
--    - Minimo 2 etapas por ruta
--    - Numeracion consecutiva desde 1 sin saltos
--    - Primera y ultima etapa son hitos

create or replace function fn_trg_b2_etapa_integridad()
returns trigger
language plpgsql
as $$
declare
    v_estado    varchar(60);
    v_municipio varchar(60);
    v_ruta      varchar(120);
    v_total     integer;
    v_min_seq   integer;
    v_max_seq   integer;
    v_hito_ini  varchar(120);
    v_hito_fin  varchar(120);
begin
    if TG_TABLE_NAME = 'ruta' then
        v_estado    := new."nombreEstado";
        v_municipio := new."nombreMunicipio";
        v_ruta      := new."nombreRuta";
    else
        if TG_OP = 'DELETE' then
            v_estado    := old."nombreEstadoRuta";
            v_municipio := old."nombreMunicipioRuta";
            v_ruta      := old."nombreRuta";
        else
            v_estado    := new."nombreEstadoRuta";
            v_municipio := new."nombreMunicipioRuta";
            v_ruta      := new."nombreRuta";
        end if;
    end if;

    -- Si la ruta ya fue eliminada en cascada, no se valida
    if not exists (
        select 1 from ruta
        where "nombreEstado" = v_estado
          and "nombreMunicipio" = v_municipio
          and "nombreRuta" = v_ruta
    ) then
        return null;
    end if;

    select count(*), min("numeroSecuencia"), max("numeroSecuencia")
      into v_total, v_min_seq, v_max_seq
    from etapa
    where "nombreEstadoRuta" = v_estado
      and "nombreMunicipioRuta" = v_municipio
      and "nombreRuta" = v_ruta;

    if v_total < 2 then
        raise exception 'Integridad [RR-27]: La ruta "%" debe tener al menos 2 etapas (origen y destino).', v_ruta;
    end if;

    if v_min_seq <> 1 or v_max_seq <> v_total then
        raise exception 'Integridad [RR-30]: Las etapas de "%" deben numerarse consecutivamente desde 1 sin saltos.', v_ruta;
    end if;

    select "nombreHito" into v_hito_ini
    from etapa
    where "nombreEstadoRuta" = v_estado
      and "nombreMunicipioRuta" = v_municipio
      and "nombreRuta" = v_ruta
      and "numeroSecuencia" = 1;

    select "nombreHito" into v_hito_fin
    from etapa
    where "nombreEstadoRuta" = v_estado
      and "nombreMunicipioRuta" = v_municipio
      and "nombreRuta" = v_ruta
      and "numeroSecuencia" = v_max_seq;

    if v_hito_ini is null or v_hito_fin is null then
        raise exception 'Integridad [RR-31]: La primera y la ultima etapa de "%" deben ser hitos turisticos.', v_ruta;
    end if;

    return null;
end;
$$;

create constraint trigger trg_b2_ruta_etapas_min
after insert on ruta
deferrable initially deferred
for each row
execute function fn_trg_b2_etapa_integridad();

create constraint trigger trg_b2_etapa_integridad
after insert or update or delete on etapa
deferrable initially deferred
for each row
execute function fn_trg_b2_etapa_integridad();


-- 3. [RR-37, RR-38] EVALUACION VERIFICADA E INMUTABILIDAD DE RESENAS

create or replace function fn_trg_b2_evaluacion_verificar()
returns trigger
language plpgsql
as $$
begin
    if new."nombreRuta" is not null then
        if not exists (
            select 1 from recorrido
            where "tipoDocumento" = new."tipoDocumento"
              and "numeroDocumento" = new."numeroDocumento"
              and "nombreEstadoRuta" = new."nombreEstadoRuta"
              and "nombreMunicipioRuta" = new."nombreMunicipioRuta"
              and "nombreRuta" = new."nombreRuta"
              and "estadoRecorrido" = 'completado'
        ) then
            raise exception 'Integridad [RR-37]: El visitante debe haber completado el recorrido de "%" antes de evaluarla.', new."nombreRuta";
        end if;
    elsif new."nombreHito" is not null then
        if not exists (
            select 1 from "visitaHito"
            where "tipoDocumento" = new."tipoDocumento"
              and "numeroDocumento" = new."numeroDocumento"
              and "nombreEstadoHito" = new."nombreEstadoHito"
              and "nombreMunicipioHito" = new."nombreMunicipioHito"
              and "nombreParroquia" = new."nombreParroquia"
              and "nombreHito" = new."nombreHito"
        ) then
            raise exception 'Integridad [RR-38]: El visitante debe haber registrado su visita al hito "%" antes de evaluarlo.', new."nombreHito";
        end if;
    end if;

    new."verificacionRecorrido" := true;
    return new;
end;
$$;

create trigger trg_b2_evaluacion_verificar
before insert on evaluacion
for each row
execute function fn_trg_b2_evaluacion_verificar();

create or replace function fn_trg_b2_evaluacion_inmutable()
returns trigger
language plpgsql
as $$
begin
    raise exception 'Regla de negocio: Las evaluaciones emitidas son registros inmutables y no pueden modificarse.';
end;
$$;

create trigger trg_b2_evaluacion_inmutable
before update on evaluacion
for each row
execute function fn_trg_b2_evaluacion_inmutable();


-- 4. [RR-44, RR-45, RR-46, RR-49] REGLAS DE CREDENCIAL DIGITAL

create or replace function fn_trg_b2_credencial_hito_pagado()
returns trigger
language plpgsql
as $$
declare
    v_libre boolean;
begin
    if new."nombreHito" is not null then
        select "libreAcceso" into v_libre
        from hito
        where "nombreEstado" = new."nombreEstadoHito"
          and "nombreMunicipio" = new."nombreMunicipioHito"
          and "nombreParroquia" = new."nombreParroquia"
          and "nombreHito" = new."nombreHito";

        if v_libre is true then
            raise exception 'Integridad [RR-44]: El hito "%" es de libre acceso y no requiere credencial digital.', new."nombreHito";
        end if;
    end if;

    return new;
end;
$$;

create trigger trg_b2_credencial_hito_pagado
before insert or update on credencial
for each row
execute function fn_trg_b2_credencial_hito_pagado();

create or replace function fn_trg_b2_credencial_validacion()
returns trigger
language plpgsql
as $$
begin
    if TG_OP = 'UPDATE' then
        if old."estadoPase" <> 'emitido' and new."estadoPase" <> old."estadoPase" then
            raise exception 'Integridad [RR-45/46]: Una credencial en estado "%" no puede cambiar a "%".',
                old."estadoPase", new."estadoPase";
        end if;
    end if;

    if new."idUsuarioValida" is not null then
        if not exists (select 1 from comercio where "idUsuario" = new."idUsuarioValida")
           and not exists (select 1 from guia where "idUsuario" = new."idUsuarioValida") then
            raise exception 'Integridad [RR-49]: Solo un comercio aliado o un guia certificado puede validar una credencial.';
        end if;

        if new.rif is not null
           and exists (select 1 from comercio where "idUsuario" = new."idUsuarioValida")
           and not exists (select 1 from comercio where rif = new.rif and "idUsuario" = new."idUsuarioValida") then
            raise exception 'Esta credencial no corresponde al comercio que intenta validarla.';
        end if;
    end if;

    return new;
end;
$$;

create trigger trg_b2_credencial_validacion
before insert or update on credencial
for each row
execute function fn_trg_b2_credencial_validacion();

create or replace function fn_trg_b2_credencial_no_eliminar()
returns trigger
language plpgsql
as $$
begin
    raise exception 'Regla de negocio: Las credenciales digitales son comprobantes financieros y no pueden eliminarse.';
end;
$$;

create trigger trg_b2_credencial_no_eliminar
before delete on credencial
for each row
execute function fn_trg_b2_credencial_no_eliminar();
