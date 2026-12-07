--  Rutas, Guias, Evaluaciones, Experiencias y Credenciales

-- LIMPIEZA DE TABLAS PROPIAS DEL BLOQUE 2
drop table if exists credencial cascade;
drop table if exists "experienciaServicio" cascade;
drop table if exists "experienciaHito" cascade;
drop table if exists experiencia cascade;
drop table if exists servicio cascade;
drop table if exists evaluacion cascade;
drop table if exists "visitaHito" cascade;
drop table if exists recorrido cascade;
drop table if exists etapa cascade;
drop table if exists "guiaRuta" cascade;
drop table if exists "categoriaTematica" cascade;
drop table if exists "preferenciaTransporte" cascade;
drop table if exists "rutaDinamica" cascade;
drop table if exists "rutaFija" cascade;
drop table if exists ruta cascade;

-- TABLAS DE APOYO DEL BLOQUE 3 (MINIMAS PARA ETAPA MIENTRAS SE INTEGRA)
create table if not exists via (
    "codigoVia" varchar(30) not null,
    "nombreVia" varchar(120) not null,
    "tipoVia" varchar(40) not null,
    "condicionTerreno" varchar(40) not null,
    desnivel numeric(6,2),
    "estadoVia" varchar(30) not null default 'habilitada',
    constraint pk_via primary key ("codigoVia")
);

create table if not exists "paradaTransporte" (
    "codigoOficial" varchar(30) not null,
    "nombreParada" varchar(120) not null,
    "modalidadTrans" varchar(40) not null,
    "tarifaBasica" numeric(10,2) not null,
    "nivelAccesibilidad" varchar(40) not null,
    "disponibilidadOperativa" varchar(30) not null default 'activa',
    "frecuenciaPaso" integer not null,
    "capacidadAforo" integer not null,
    latitud numeric(9,6) not null,
    longitud numeric(9,6) not null,
    elevacion numeric(8,2) not null,
    "alturaEstructura" numeric(6,2) not null default 0,
    constraint pk_parada_transporte primary key ("codigoOficial")
);

-- TABLAS DEL BLOQUE 2
create table ruta (
    "nombreEstado" varchar(60) not null,
    "nombreMunicipio" varchar(60) not null,
    "nombreRuta" varchar(120) not null,
    "duracionEstimada" integer not null,
    "mejorHorarioInicio" time not null,
    "nivelDificultad" varchar(20) not null,
    "tipoRuta" varchar(15) not null,
    constraint pk_ruta primary key ("nombreEstado", "nombreMunicipio", "nombreRuta"),
    constraint fk_ruta_municipio foreign key ("nombreEstado", "nombreMunicipio")
        references municipio ("nombreEstado", "nombreMunicipio") on update cascade on delete restrict,
    constraint dom_ruta__duracion_estimada check ("duracionEstimada" > 0),
    constraint dom_ruta__nivel_dificultad check ("nivelDificultad" in ('baja', 'media', 'alta')),
    constraint dom_ruta__tipo_ruta check ("tipoRuta" in ('fija', 'dinamica'))
);

create table "rutaFija" (
    "nombreEstado" varchar(60) not null,
    "nombreMunicipio" varchar(60) not null,
    "nombreRuta" varchar(120) not null,
    constraint pk_ruta_fija primary key ("nombreEstado", "nombreMunicipio", "nombreRuta"),
    constraint fk_ruta_fija_ruta foreign key ("nombreEstado", "nombreMunicipio", "nombreRuta")
        references ruta ("nombreEstado", "nombreMunicipio", "nombreRuta") on update cascade on delete cascade
);

create table "rutaDinamica" (
    "nombreEstado" varchar(60) not null,
    "nombreMunicipio" varchar(60) not null,
    "nombreRuta" varchar(120) not null,
    "tipoDocumento" varchar(10) not null,
    "numeroDocumento" varchar(20) not null,
    constraint pk_ruta_dinamica primary key ("nombreEstado", "nombreMunicipio", "nombreRuta"),
    constraint fk_ruta_dinamica_ruta foreign key ("nombreEstado", "nombreMunicipio", "nombreRuta")
        references ruta ("nombreEstado", "nombreMunicipio", "nombreRuta") on update cascade on delete cascade,
    constraint fk_ruta_dinamica_visitante foreign key ("tipoDocumento", "numeroDocumento")
        references visitante ("tipoDocumento", "numeroDocumento") on update cascade on delete cascade
);

create table "preferenciaTransporte" (
    "nombreEstado" varchar(60) not null,
    "nombreMunicipio" varchar(60) not null,
    "nombreRuta" varchar(120) not null,
    "preferenciaTransporte" varchar(40) not null,
    constraint pk_preferencia_transporte primary key
        ("nombreEstado", "nombreMunicipio", "nombreRuta", "preferenciaTransporte"),
    constraint fk_preferencia_transporte_ruta_dinamica foreign key ("nombreEstado", "nombreMunicipio", "nombreRuta")
        references "rutaDinamica" ("nombreEstado", "nombreMunicipio", "nombreRuta") on update cascade on delete cascade
);

create table "categoriaTematica" (
    "nombreEstado" varchar(60) not null,
    "nombreMunicipio" varchar(60) not null,
    "nombreRuta" varchar(120) not null,
    "nombreCategoria" varchar(60) not null,
    constraint pk_categoria_tematica primary key
        ("nombreEstado", "nombreMunicipio", "nombreRuta", "nombreCategoria"),
    constraint fk_categoria_tematica_ruta foreign key ("nombreEstado", "nombreMunicipio", "nombreRuta")
        references ruta ("nombreEstado", "nombreMunicipio", "nombreRuta") on update cascade on delete cascade,
    constraint fk_categoria_tematica_categoria foreign key ("nombreCategoria")
        references categoria ("nombreCategoria") on update cascade on delete restrict
);

create table "guiaRuta" (
    rtn varchar(20) not null,
    "codigoLicencia" varchar(20) not null,
    "nombreEstado" varchar(60) not null,
    "nombreMunicipio" varchar(60) not null,
    "nombreRuta" varchar(120) not null,
    constraint pk_guia_ruta primary key
        (rtn, "codigoLicencia", "nombreEstado", "nombreMunicipio", "nombreRuta"),
    constraint fk_guia_ruta_guia foreign key (rtn, "codigoLicencia")
        references guia (rtn, "codigoLicencia") on update cascade on delete cascade,
    constraint fk_guia_ruta_ruta foreign key ("nombreEstado", "nombreMunicipio", "nombreRuta")
        references ruta ("nombreEstado", "nombreMunicipio", "nombreRuta") on update cascade on delete cascade
);

create table etapa (
    "nombreEstadoRuta" varchar(60) not null,
    "nombreMunicipioRuta" varchar(60) not null,
    "nombreRuta" varchar(120) not null,
    "numeroSecuencia" integer not null,
    "modoTransporte" varchar(30),
    "tiempoDesdeAnterior" integer,
    "nombreEstadoHito" varchar(60),
    "nombreMunicipioHito" varchar(80),
    "nombreParroquia" varchar(80),
    "nombreHito" varchar(120),
    "codigoOficial" varchar(30),
    "codigoVia" varchar(30),
    constraint pk_etapa primary key
        ("nombreEstadoRuta", "nombreMunicipioRuta", "nombreRuta", "numeroSecuencia"),
    constraint fk_etapa_ruta foreign key ("nombreEstadoRuta", "nombreMunicipioRuta", "nombreRuta")
        references ruta ("nombreEstado", "nombreMunicipio", "nombreRuta") on update cascade on delete cascade,
    constraint fk_etapa_hito foreign key ("nombreEstadoHito", "nombreMunicipioHito", "nombreParroquia", "nombreHito")
        references hito ("nombreEstado", "nombreMunicipio", "nombreParroquia", "nombreHito") on update cascade on delete restrict,
    constraint fk_etapa_parada_transporte foreign key ("codigoOficial")
        references "paradaTransporte" ("codigoOficial") on update cascade on delete restrict,
    constraint fk_etapa_via foreign key ("codigoVia")
        references via ("codigoVia") on update cascade on delete restrict,
    constraint dom_etapa__numero_secuencia check ("numeroSecuencia" >= 1),
    constraint exp_etapa_r_28 check (
        ("nombreEstadoHito" is null and "nombreMunicipioHito" is null and "nombreParroquia" is null and "nombreHito" is null)
        or
        ("nombreEstadoHito" is not null and "nombreMunicipioHito" is not null and "nombreParroquia" is not null and "nombreHito" is not null)
    ),
    constraint exp_etapa_r_29 check (
        ("nombreHito" is not null and "codigoOficial" is null)
        or
        ("nombreHito" is null and "codigoOficial" is not null)
    ),
    constraint exp_etapa_r_32 check (
        "numeroSecuencia" = 1
        or
        ("codigoVia" is not null and "modoTransporte" is not null and "tiempoDesdeAnterior" is not null and "tiempoDesdeAnterior" >= 0)
    )
);

create table recorrido (
    "codigoRecorrido" serial not null,
    "fechaRealizacion" date not null,
    "estadoRecorrido" varchar(20) not null default 'enCurso',
    "tipoDocumento" varchar(10) not null,
    "numeroDocumento" varchar(20) not null,
    "nombreEstadoRuta" varchar(60) not null,
    "nombreMunicipioRuta" varchar(60) not null,
    "nombreRuta" varchar(120) not null,
    constraint pk_recorrido primary key ("codigoRecorrido"),
    constraint fk_recorrido_visitante foreign key ("tipoDocumento", "numeroDocumento")
        references visitante ("tipoDocumento", "numeroDocumento") on update cascade on delete cascade,
    constraint fk_recorrido_ruta foreign key ("nombreEstadoRuta", "nombreMunicipioRuta", "nombreRuta")
        references ruta ("nombreEstado", "nombreMunicipio", "nombreRuta") on update cascade on delete restrict,
    constraint dom_recorrido__estado_recorrido check ("estadoRecorrido" in ('enCurso', 'completado'))
);

create table "visitaHito" (
    "tipoDocumento" varchar(10) not null,
    "numeroDocumento" varchar(20) not null,
    "fechaHora" timestamp not null default current_timestamp,
    "nombreEstadoHito" varchar(60) not null,
    "nombreMunicipioHito" varchar(80) not null,
    "nombreParroquia" varchar(80) not null,
    "nombreHito" varchar(120) not null,
    constraint pk_visita_hito primary key
        ("tipoDocumento", "numeroDocumento", "fechaHora", "nombreEstadoHito", "nombreMunicipioHito", "nombreParroquia", "nombreHito"),
    constraint fk_visita_hito_visitante foreign key ("tipoDocumento", "numeroDocumento")
        references visitante ("tipoDocumento", "numeroDocumento") on update cascade on delete cascade,
    constraint fk_visita_hito_hito foreign key ("nombreEstadoHito", "nombreMunicipioHito", "nombreParroquia", "nombreHito")
        references hito ("nombreEstado", "nombreMunicipio", "nombreParroquia", "nombreHito") on update cascade on delete restrict
);

create table evaluacion (
    "codigoResena" serial not null,
    calificacion integer not null,
    "indiceSeguridad" integer not null,
    "fechaEmision" date not null default current_date,
    opinion varchar(1000) not null,
    "verificacionRecorrido" boolean not null,
    "tipoDocumento" varchar(10) not null,
    "numeroDocumento" varchar(20) not null,
    "nombreEstadoHito" varchar(60),
    "nombreMunicipioHito" varchar(80),
    "nombreParroquia" varchar(80),
    "nombreHito" varchar(120),
    "nombreEstadoRuta" varchar(60),
    "nombreMunicipioRuta" varchar(60),
    "nombreRuta" varchar(120),
    constraint pk_evaluacion primary key ("codigoResena"),
    constraint fk_evaluacion_visitante foreign key ("tipoDocumento", "numeroDocumento")
        references visitante ("tipoDocumento", "numeroDocumento") on update cascade on delete cascade,
    constraint fk_evaluacion_hito foreign key ("nombreEstadoHito", "nombreMunicipioHito", "nombreParroquia", "nombreHito")
        references hito ("nombreEstado", "nombreMunicipio", "nombreParroquia", "nombreHito") on update cascade on delete restrict,
    constraint fk_evaluacion_ruta foreign key ("nombreEstadoRuta", "nombreMunicipioRuta", "nombreRuta")
        references ruta ("nombreEstado", "nombreMunicipio", "nombreRuta") on update cascade on delete restrict,
    constraint dom_evaluacion__calificacion check (calificacion between 1 and 5),
    constraint dom_evaluacion__indice_seguridad check ("indiceSeguridad" between 1 and 5),
    constraint exp_evaluacion_r_34 check (
        (
            ("nombreEstadoHito" is null and "nombreMunicipioHito" is null and "nombreParroquia" is null and "nombreHito" is null)
            or
            ("nombreEstadoHito" is not null and "nombreMunicipioHito" is not null and "nombreParroquia" is not null and "nombreHito" is not null)
        )
        and
        (
            ("nombreEstadoRuta" is null and "nombreMunicipioRuta" is null and "nombreRuta" is null)
            or
            ("nombreEstadoRuta" is not null and "nombreMunicipioRuta" is not null and "nombreRuta" is not null)
        )
    ),
    constraint exp_evaluacion_r_35 check (
        ("nombreHito" is not null and "nombreRuta" is null)
        or
        ("nombreHito" is null and "nombreRuta" is not null)
    )
);

create table servicio (
    rif varchar(15) not null,
    "nombreServicio" varchar(100) not null,
    tipologia varchar(40) not null,
    precio numeric(10,2) not null,
    constraint pk_servicio primary key (rif, "nombreServicio"),
    constraint fk_servicio_comercio foreign key (rif)
        references comercio (rif) on update cascade on delete cascade,
    constraint dom_servicio__precio check (precio >= 0)
);

create table experiencia (
    titulo varchar(120) not null,
    "fechaActivacion" date not null,
    descripcion varchar(500) not null,
    "precioTotal" numeric(10,2) not null,
    "cupoMaximo" integer not null,
    "porcentajeDescuento" numeric(5,2) not null,
    "fechaVencimiento" date not null,
    "codigoPromocional" varchar(30),
    rif varchar(15) not null,
    rtn varchar(20) not null,
    "codigoLicencia" varchar(20) not null,
    "nombreEstadoRuta" varchar(60) not null,
    "nombreMunicipioRuta" varchar(60) not null,
    "nombreRuta" varchar(120) not null,
    constraint pk_experiencia primary key (titulo, "fechaActivacion"),
    constraint fk_experiencia_comercio foreign key (rif)
        references comercio (rif) on update cascade on delete cascade,
    constraint fk_experiencia_guia foreign key (rtn, "codigoLicencia")
        references guia (rtn, "codigoLicencia") on update cascade on delete restrict,
    constraint fk_experiencia_ruta foreign key ("nombreEstadoRuta", "nombreMunicipioRuta", "nombreRuta")
        references ruta ("nombreEstado", "nombreMunicipio", "nombreRuta") on update cascade on delete restrict,
    constraint dom_experiencia__cupo_maximo check ("cupoMaximo" >= 1),
    constraint dom_experiencia__precio_total check ("precioTotal" >= 0),
    constraint dom_experiencia__porcentaje_descuento check ("porcentajeDescuento" between 0 and 100),
    constraint exp_experiencia_r_40 check ("fechaVencimiento" > "fechaActivacion")
);

create table "experienciaHito" (
    titulo varchar(120) not null,
    "fechaActivacion" date not null,
    "nombreEstado" varchar(60) not null,
    "nombreMunicipio" varchar(80) not null,
    "nombreParroquia" varchar(80) not null,
    "nombreHito" varchar(120) not null,
    constraint pk_experiencia_hito primary key
        (titulo, "fechaActivacion", "nombreEstado", "nombreMunicipio", "nombreParroquia", "nombreHito"),
    constraint fk_experiencia_hito_experiencia foreign key (titulo, "fechaActivacion")
        references experiencia (titulo, "fechaActivacion") on update cascade on delete cascade,
    constraint fk_experiencia_hito_hito foreign key ("nombreEstado", "nombreMunicipio", "nombreParroquia", "nombreHito")
        references hito ("nombreEstado", "nombreMunicipio", "nombreParroquia", "nombreHito") on update cascade on delete restrict
);

create table "experienciaServicio" (
    titulo varchar(120) not null,
    "fechaActivacion" date not null,
    rif varchar(15) not null,
    "nombreServicio" varchar(100) not null,
    constraint pk_experiencia_servicio primary key
        (titulo, "fechaActivacion", rif, "nombreServicio"),
    constraint fk_experiencia_servicio_experiencia foreign key (titulo, "fechaActivacion")
        references experiencia (titulo, "fechaActivacion") on update cascade on delete cascade,
    constraint fk_experiencia_servicio_servicio foreign key (rif, "nombreServicio")
        references servicio (rif, "nombreServicio") on update cascade on delete restrict
);

create table credencial (
    "codigoVerificacion" varchar(30) not null,
    "fechaProgramada" date not null,
    "horaProgramada" time not null,
    "montoAbonado" numeric(10,2) not null,
    "cantidadBeneficiarios" integer not null,
    "estadoPase" varchar(20) not null default 'emitido',
    "horaInicio" time not null,
    "horaFin" time not null,
    "fechaHoraCanje" timestamp,
    "tipoDocumento" varchar(10) not null,
    "numeroDocumento" varchar(20) not null,
    "nombreEstadoHito" varchar(60),
    "nombreMunicipioHito" varchar(80),
    "nombreParroquia" varchar(80),
    "nombreHito" varchar(120),
    rif varchar(15),
    "nombreServicio" varchar(100),
    "idUsuarioValida" integer,
    constraint pk_credencial primary key ("codigoVerificacion"),
    constraint fk_credencial_visitante foreign key ("tipoDocumento", "numeroDocumento")
        references visitante ("tipoDocumento", "numeroDocumento") on update cascade on delete restrict,
    constraint fk_credencial_hito foreign key ("nombreEstadoHito", "nombreMunicipioHito", "nombreParroquia", "nombreHito")
        references hito ("nombreEstado", "nombreMunicipio", "nombreParroquia", "nombreHito") on update cascade on delete restrict,
    constraint fk_credencial_servicio foreign key (rif, "nombreServicio")
        references servicio (rif, "nombreServicio") on update cascade on delete restrict,
    constraint fk_credencial_usuario foreign key ("idUsuarioValida")
        references usuario ("idUsuario") on update cascade on delete restrict,
    constraint dom_credencial__estado_pase check ("estadoPase" in ('emitido', 'canjeado', 'cancelado', 'vencido')),
    constraint exp_credencial_r_42 check (
        (
            ("nombreEstadoHito" is null and "nombreMunicipioHito" is null and "nombreParroquia" is null and "nombreHito" is null)
            or
            ("nombreEstadoHito" is not null and "nombreMunicipioHito" is not null and "nombreParroquia" is not null and "nombreHito" is not null)
        )
        and
        (
            (rif is null and "nombreServicio" is null)
            or
            (rif is not null and "nombreServicio" is not null)
        )
    ),
    constraint exp_credencial_r_43 check (
        ("nombreHito" is not null and "nombreServicio" is null)
        or
        ("nombreHito" is null and "nombreServicio" is not null)
    ),
    constraint exp_credencial_r_46 check (
        ("estadoPase" = 'canjeado' and "idUsuarioValida" is not null and "fechaHoraCanje" is not null)
        or
        ("estadoPase" <> 'canjeado' and "idUsuarioValida" is null and "fechaHoraCanje" is null)
    )
);

-- SENTENCIAS ALTER TABLE PARA RESTRICCIONES EXPLICITAS ADICIONALES [RR-47, RR-48]
alter table credencial
    add constraint exp_credencial_r_47 check (
        "estadoPase" <> 'canjeado'
        or (
            "fechaHoraCanje"::date = "fechaProgramada"
            and "fechaHoraCanje"::time >= "horaInicio"
            and "fechaHoraCanje"::time < "horaFin"
        )
    );

alter table credencial
    add constraint exp_credencial_r_48 check (
        "horaInicio" < "horaFin"
        and "cantidadBeneficiarios" >= 1
        and "montoAbonado" >= 0
    );

-- INDICES EXPLICITOS SOBRE LLAVES FORANEAS (OPTIMIZACION DE CONSULTAS Y JOINS)

create index if not exists idx_etapa_hito
    on etapa ("nombreEstadoHito", "nombreMunicipioHito", "nombreParroquia", "nombreHito");
create index if not exists idx_etapa_via
    on etapa ("codigoVia");
create index if not exists idx_etapa_parada
    on etapa ("codigoOficial");
create index if not exists idx_evaluacion_ruta
    on evaluacion ("nombreEstadoRuta", "nombreMunicipioRuta", "nombreRuta");
create index if not exists idx_evaluacion_hito
    on evaluacion ("nombreEstadoHito", "nombreMunicipioHito", "nombreParroquia", "nombreHito");
create index if not exists idx_recorrido_ruta
    on recorrido ("nombreEstadoRuta", "nombreMunicipioRuta", "nombreRuta");
create index if not exists idx_credencial_visitante
    on credencial ("tipoDocumento", "numeroDocumento");


-- VISTA GERENCIAL PARA RANKING DE RUTAS (REPORTES Y JASPERSOFT)
create or replace view vw_ranking_rutas as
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
    coalesce(se.cant_eval, 0)     as "cantidadEvaluaciones",
    coalesce(se.prom_calif, 0.00) as "promedioCalificacion",
    coalesce(se.prom_seg, 0.00)   as "promedioSeguridad",
    coalesce(sr.rec_comp, 0)      as "recorridosCompletados"
from ruta r
left join stats_eval se
    on se."nombreEstadoRuta" = r."nombreEstado"
   and se."nombreMunicipioRuta" = r."nombreMunicipio"
   and se."nombreRuta" = r."nombreRuta"
left join stats_rec sr
    on sr."nombreEstadoRuta" = r."nombreEstado"
   and sr."nombreMunicipioRuta" = r."nombreMunicipio"
   and sr."nombreRuta" = r."nombreRuta";
