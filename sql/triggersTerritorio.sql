-- Proyecto RutasVenezuela - Bloque 1
-- Iliany Rodriguez
-- Triggers para las reglas RR-15 y RR-16


-- RR-15: todo estado debe tener al menos un municipio

create or replace function "validarEstadoMunicipio"()
returns trigger as $$
declare
    vEstado varchar(60);
begin
    if tg_op = 'INSERT' then
        vEstado := new."nombreEstado";
    else
        vEstado := old."nombreEstado";
    end if;

    -- si el estado ya no existe no hay nada que validar
    if not exists (select 1 from estado where "nombreEstado" = vEstado) then
        return null;
    end if;

    if not exists (select 1 from municipio where "nombreEstado" = vEstado) then
        raise exception 'El estado % debe tener al menos un municipio (RR-15)', vEstado;
    end if;

    return null;
end;
$$ language plpgsql;

drop trigger if exists "trgEstadoMunicipioInsert" on estado;
create constraint trigger "trgEstadoMunicipioInsert"
after insert on estado
deferrable initially deferred
for each row execute function "validarEstadoMunicipio"();

drop trigger if exists "trgEstadoMunicipioDelete" on municipio;
create constraint trigger "trgEstadoMunicipioDelete"
after delete or update on municipio
deferrable initially deferred
for each row execute function "validarEstadoMunicipio"();


-- RR-16: todo municipio debe tener al menos una parroquia

create or replace function "validarMunicipioParroquia"()
returns trigger as $$
declare
    vEstado varchar(60);
    vMunicipio varchar(80);
begin
    if tg_op = 'INSERT' then
        vEstado := new."nombreEstado";
        vMunicipio := new."nombreMunicipio";
    else
        vEstado := old."nombreEstado";
        vMunicipio := old."nombreMunicipio";
    end if;

    -- si el municipio ya no existe no hay nada que validar
    if not exists (select 1 from municipio
                   where "nombreEstado" = vEstado and "nombreMunicipio" = vMunicipio) then
        return null;
    end if;

    if not exists (select 1 from parroquia
                   where "nombreEstado" = vEstado and "nombreMunicipio" = vMunicipio) then
        raise exception 'El municipio % debe tener al menos una parroquia (RR-16)', vMunicipio;
    end if;

    return null;
end;
$$ language plpgsql;

drop trigger if exists "trgMunicipioParroquiaInsert" on municipio;
create constraint trigger "trgMunicipioParroquiaInsert"
after insert on municipio
deferrable initially deferred
for each row execute function "validarMunicipioParroquia"();

drop trigger if exists "trgMunicipioParroquiaDelete" on parroquia;
create constraint trigger "trgMunicipioParroquiaDelete"
after delete or update on parroquia
deferrable initially deferred
for each row execute function "validarMunicipioParroquia"();
