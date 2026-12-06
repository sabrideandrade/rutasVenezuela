--  Transporte, Vias e Incidencias

-- LIMPIEZA DE TABLAS PROPIAS DEL BLOQUE 3
drop table if exists "prorrogaIncidencia", incidencia, "cercanaA", "paradaVia",
    equipamiento, "horarioParada", "paradaTransporte", tramo, "modoVia", via cascade;

-- ---------------------------------------------------------------------
-- via
-- ---------------------------------------------------------------------
create table via (
    "codigoVia" varchar(30) primary key,
    "nombreVia" varchar(120) not null,
    "tipoVia" varchar(40) not null,
    "condicionTerreno" varchar(40) not null,
    desnivel numeric(8,2),
    "estadoVia" varchar(25) not null default 'habilitada',
    constraint rr50_estado_via check ("estadoVia" in ('habilitada', 'cierreTotal', 'cerradaPermanentemente'))  -- RR-50
);
-- RR-51 (toda via tiene al menos un tramo): trigger diferido en triggersTransporte.sql

-- atributo multivaluado modosRecorrido
create table "modoVia" (
    "codigoVia" varchar(30) references via on delete cascade on update cascade,
    "modosRecorrido" varchar(30),
    primary key ("codigoVia", "modosRecorrido")
);

-- entidad debil de via
create table tramo (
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

-- ---------------------------------------------------------------------
-- parada de transporte
-- ---------------------------------------------------------------------
create table "paradaTransporte" (
    "codigoOficial" varchar(30) primary key,
    "nombreParada" varchar(120) not null,
    "modalidadTrans" varchar(40) not null,
    "tarifaBasica" numeric(10,2) not null,
    "nivelAccesibilidad" varchar(40) not null,
    "disponibilidadOperativa" varchar(20) not null default 'activa',
    "frecuenciaPaso" integer not null,
    "capacidadAforo" integer not null,
    latitud numeric(9,6) not null,
    longitud numeric(9,6) not null,
    elevacion numeric(8,2) not null,
    "alturaEstructura" numeric(8,2) not null,
    constraint rr53_disponibilidad check ("disponibilidadOperativa" in ('activa', 'enMantenimiento', 'fueraDeServicio')),  -- RR-53
    constraint rr54_valores_parada check ("tarifaBasica" >= 0 and "capacidadAforo" >= 1 and "frecuenciaPaso" > 0),         -- RR-54
    constraint rr55_ubicacion_parada check (latitud between -90 and 90 and longitud between -180 and 180
           and "alturaEstructura" >= 0)                                                   -- RR-55
);
-- RR-56 y RR-57: triggers en triggersTransporte.sql

create table "horarioParada" (
    "codigoOficial" varchar(30) references "paradaTransporte" on delete cascade on update cascade,
    "horaApertura" time,
    "horaCierre" time not null,
    primary key ("codigoOficial", "horaApertura"),
    constraint rr58_horario_parada check ("horaApertura" < "horaCierre")                                                 -- RR-58
);

create table equipamiento (
    "codigoOficial" varchar(30) references "paradaTransporte" on delete cascade on update cascade,
    "tipoEquipamiento" varchar(30),
    primary key ("codigoOficial", "tipoEquipamiento"),
    constraint rr59_tipo_equipamiento check ("tipoEquipamiento" in ('techo', 'marquesina', 'iluminacionNocturna', 'puntoVenta',
                                  'taquilla', 'vigilancia', 'estacionamiento',
                                  'moduloBicicletas'))                                     -- RR-59
);

create table "paradaVia" (
    "codigoOficial" varchar(30) references "paradaTransporte" on delete cascade on update cascade,
    "codigoVia" varchar(30) references via on delete cascade on update cascade,
    primary key ("codigoOficial", "codigoVia")
);

create table "cercanaA" (
    "codigoOficial" varchar(30) references "paradaTransporte" on delete cascade on update cascade,
    "nombreEstado" varchar(60),
    "nombreMunicipio" varchar(80),
    "nombreParroquia" varchar(80),
    "nombreHito" varchar(120),
    "distanciaMetros" numeric(10,2) not null,
    primary key ("codigoOficial", "nombreEstado", "nombreMunicipio", "nombreParroquia", "nombreHito"),
    foreign key ("nombreEstado", "nombreMunicipio", "nombreParroquia", "nombreHito")
        references hito on delete cascade on update cascade,
    constraint rr60_distancia check ("distanciaMetros" >= 0)                                                        -- RR-60
);

-- ---------------------------------------------------------------------
-- incidencia
-- ---------------------------------------------------------------------
create table incidencia (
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
    -- (cuando reporta una institucion, el trigger coloca su propio RIF en rifConfirma)
    constraint rr67_confirmada_por_institucion check (("estadoConfirmacion" = 'confirmado') = ("rifConfirma" is not null)),
    -- RR-69: resuelto si y solo si una institucion ejecuto el cierre
    constraint rr69_cerrada_por_institucion check (("estadoReporte" = 'resuelto') = ("rifCierra" is not null))
);
-- RR-66, RR-67 (tipo de quien reporta) y RR-68: triggers y funciones en los otros archivos

create table "prorrogaIncidencia" (
    "numeroReporte" integer references incidencia on delete cascade,
    "nuevaFecha" timestamptz,
    justificacion text not null,
    primary key ("numeroReporte", "nuevaFecha")
);
-- RR-70: trigger en triggersTransporte.sql

-- ---------------------------------------------------------------------
-- integracion con el bloque 2: si la tabla etapa ya existe, se restauran
-- sus llaves foraneas hacia via y "paradaTransporte" (el drop ... cascade
-- de arriba las elimina cuando este script se ejecuta despues del bloque 2)
-- ---------------------------------------------------------------------
do $$
begin
    if to_regclass('public.etapa') is not null then
        if not exists (select 1 from pg_constraint where conname = 'fk_etapa_via') then
            alter table etapa add constraint fk_etapa_via foreign key ("codigoVia")
                references via ("codigoVia") on update cascade on delete restrict;
        end if;
        if not exists (select 1 from pg_constraint where conname = 'fk_etapa_parada_transporte') then
            alter table etapa add constraint fk_etapa_parada_transporte foreign key ("codigoOficial")
                references "paradaTransporte" ("codigoOficial") on update cascade on delete restrict;
        end if;
    end if;
end;
$$;

-- ---------------------------------------------------------------------
-- indices (consultas de cercania y de incidencias)
-- ---------------------------------------------------------------------
create index "idxParadaUbicacion" on "paradaTransporte" (latitud, longitud);
create index "idxParadaViaVia" on "paradaVia" ("codigoVia");
create index "idxCercanaHito" on "cercanaA" ("nombreEstado", "nombreMunicipio", "nombreParroquia", "nombreHito");
create index "idxIncidenciaEstado" on incidencia ("estadoReporte", "estadoConfirmacion");
create index "idxIncidenciaTramo" on incidencia ("codigoVia", "numeroTramo");
create index "idxIncidenciaHito" on incidencia ("nombreEstadoHito", "nombreMunicipioHito", "nombreParroquia", "nombreHito");
create index "idxIncidenciaReporta" on incidencia ("idUsuarioReporta");
