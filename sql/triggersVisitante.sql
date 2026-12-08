-- Proyecto RutasVenezuela - Bloque 1
-- Iliany Rodriguez
-- Correccion del ERE: un visitante puede tener maximo dos nombres y dos apellidos


create or replace function "validarNombresVisitante"()
returns trigger as $$
declare
    vCantidad integer;
begin
    select count(*) into vCantidad from "nombreVisitante"
    where "tipoDocumento" = new."tipoDocumento"
    and "numeroDocumento" = new."numeroDocumento";

    if vCantidad > 2 then
        raise exception 'Un visitante puede tener maximo dos nombres';
    end if;

    return null;
end;
$$ language plpgsql;

drop trigger if exists "trgNombresVisitante" on "nombreVisitante";
create trigger "trgNombresVisitante"
after insert or update on "nombreVisitante"
for each row execute function "validarNombresVisitante"();


create or replace function "validarApellidosVisitante"()
returns trigger as $$
declare
    vCantidad integer;
begin
    select count(*) into vCantidad from "apellidoVisitante"
    where "tipoDocumento" = new."tipoDocumento"
    and "numeroDocumento" = new."numeroDocumento";

    if vCantidad > 2 then
        raise exception 'Un visitante puede tener maximo dos apellidos';
    end if;

    return null;
end;
$$ language plpgsql;

drop trigger if exists "trgApellidosVisitante" on "apellidoVisitante";
create trigger "trgApellidosVisitante"
after insert or update on "apellidoVisitante"
for each row execute function "validarApellidosVisitante"();
