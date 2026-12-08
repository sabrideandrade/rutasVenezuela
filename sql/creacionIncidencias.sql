-- Proyecto RutasVenezuela
-- Tablas tramo e incidencia del bloque 3 (Leonardo)
-- Copiadas tal cual de su creacionTransporte.sql, sin el drop y sin sus triggers.
-- Se agregan porque el reporte de conservacion del patrimonio (P07) necesita las incidencias.
-- No toca las tablas via ni paradaTransporte que ya existen.

create table if not exists tramo (
    "codigoVia" varchar(30) references via on delete cascade on update cascade,
    "numeroTramo" integer,
    "inicioLatitud" numeric(9,6) not null,
    "inicioLongitud" numeric(9,6) not null,
    "inicioElevacion" numeric(8,2) not null,
    "finLatitud" numeric(9,6) not null,
    "finLongitud" numeric(9,6) not null,
    "finElevacion" numeric(8,2) not null,
    primary key ("codigoVia", "numeroTramo"),
    constraint rr52_coordenadas_tramo check ("inicioLatitud" between -90 and 90 and "inicioLongitud" between -180 and 180
           and "finLatitud" between -90 and 90 and "finLongitud" between -180 and 180)  -- RR-52
);

create table if not exists incidencia (
    "numeroReporte" integer generated always as identity primary key,
    "tipoIncidencia" varchar(40) not null,
    "fechaHoraDeteccion" timestamptz not null default now(),
    "fechaEstimadaResolucion" timestamptz not null,
    narrativa text not null,
    severidad varchar(10) not null,
    "estadoReporte" varchar(10),
    "estadoConfirmacion" varchar(12) not null default 'preliminar',
    "idUsuarioReporta" integer not null references usuario,
    "rifConfirma" varchar(15) references institucion on update cascade,
    "rifCierra" varchar(15) references institucion on update cascade,
    -- hito afectado (opcional)
    "nombreEstadoHito" varchar(60),
    "nombreMunicipioHito" varchar(80),
    "nombreParroquia" varchar(80),
    "nombreHito" varchar(120),
    -- tramo afectado (opcional)
    "codigoVia" varchar(30),
    "numeroTramo" integer,
    foreign key ("nombreEstadoHito", "nombreMunicipioHito", "nombreParroquia", "nombreHito")
        references hito on delete cascade on update cascade,
    foreign key ("codigoVia", "numeroTramo")
        references tramo on delete cascade on update cascade,
    -- RR-61: cada clave foranea es completa o totalmente nula
    constraint rr61_fk_hito_completa check (num_nulls("nombreEstadoHito", "nombreMunicipioHito", "nombreParroquia", "nombreHito") in (0, 4)),
    constraint rr61_fk_tramo_completa check (num_nulls("codigoVia", "numeroTramo") in (0, 2)),
    -- RR-62: afecta a un hito o a un tramo, exactamente uno
    constraint rr62_hito_o_tramo check (("nombreHito" is not null) <> ("numeroTramo" is not null)),
    -- RR-63
    constraint rr63_severidad check (severidad in ('bajo', 'medio', 'critico')),
    constraint rr63_confirmacion check ("estadoConfirmacion" in ('preliminar', 'confirmado')),
    -- RR-64
    constraint rr64_preliminar_sin_estado check (("estadoConfirmacion" = 'preliminar') = ("estadoReporte" is null)),
    constraint rr64_estado_reporte check ("estadoReporte" is null or "estadoReporte" in ('activo', 'resuelto')),
    -- RR-65
    constraint rr65_fechas check ("fechaHoraDeteccion" <= "fechaEstimadaResolucion"),
    -- RR-67: confirmado si y solo si una institucion lo verifico
    constraint rr67_confirmada_por_institucion check (("estadoConfirmacion" = 'confirmado') = ("rifConfirma" is not null)),
    -- RR-69: resuelto si y solo si una institucion ejecuto el cierre
    constraint rr69_cerrada_por_institucion check (("estadoReporte" = 'resuelto') = ("rifCierra" is not null))
);

create index if not exists "idxIncidenciaEstado" on incidencia ("estadoReporte", "estadoConfirmacion");
create index if not exists "idxIncidenciaTramo" on incidencia ("codigoVia", "numeroTramo");
create index if not exists "idxIncidenciaHito" on incidencia ("nombreEstadoHito", "nombreMunicipioHito", "nombreParroquia", "nombreHito");
create index if not exists "idxIncidenciaReporta" on incidencia ("idUsuarioReporta");

-- permisos de lectura, igual que las demas tablas
alter table tramo disable row level security;
alter table incidencia disable row level security;
grant select on tramo, incidencia to anon, authenticated;

do $$
declare
    r text;
begin
    foreach r in array array['rol_visitante', 'rol_guia', 'rol_comercio', 'rol_institucion', 'rol_administrador'] loop
        if exists (select 1 from pg_roles where rolname = r) then
            execute format('grant select on tramo, incidencia to %I', r);
        end if;
    end loop;
end
$$;
