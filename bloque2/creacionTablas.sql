
-- 0. TABLAS DE APOYO TEMPORALES DEL BLOQUE 3 (Via y ParadaTransporte)
--    Usan IF NOT EXISTS para permitir pruebas independientes sin borrar las
--    tablas definitivas de Leonardo cuando se integre todo el proyecto.

create table if not exists via (
    "codigoVia"        varchar(20)  not null,
    "nombreVia"        varchar(100) not null,
    "tipoVia"          varchar(50)  not null,
    "condicionTerreno" varchar(50)  not null,
    desnivel           numeric(8,2),
    "estadoVia"        varchar(30)  not null,
    constraint pk_via primary key ("codigoVia"),
    constraint dom_via__estado check (
        "estadoVia" in ('habilitada', 'cierreTotal', 'cerradaPermanentemente')
    )
);

create table if not exists "paradaTransporte" (
    "codigoOficial"           varchar(20)   not null,
    "nombreParada"            varchar(150)  not null,
    "tarifaBasica"            numeric(12,2) not null,
    "modalidadTrans"          varchar(50)   not null,
    "disponibilidadOperativa" varchar(30)   not null,
    "nivelAccesibilidad"      varchar(30)   not null,
    "frecuenciaPaso"          numeric(8,2)  not null,
    "capacidadAforo"          integer       not null,
    latitud                   numeric(9,6)  not null,
    longitud                  numeric(9,6)  not null,
    elevacion                 numeric(8,2)  not null,
    "alturaEstructura"        numeric(6,2)  not null default 0,
    constraint pk_parada_transporte primary key ("codigoOficial"),
    constraint dom_parada__disponibilidad check (
        "disponibilidadOperativa" in ('activa', 'enMantenimiento', 'fueraDeServicio')
    ),
    constraint dom_parada__tarifa     check ("tarifaBasica" >= 0),
    constraint dom_parada__frecuencia check ("frecuenciaPaso" > 0),
    constraint dom_parada__aforo      check ("capacidadAforo" >= 1),
    constraint dom_parada__latitud    check (latitud between -90 and 90),
    constraint dom_parada__longitud   check (longitud between -180 and 180),
    constraint dom_parada__altura     check ("alturaEstructura" >= 0)
);

-- ============================================================================
-- 1. LIMPIEZA DE TABLAS DEL BLOQUE 2 (en orden inverso de dependencia)
-- ============================================================================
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
drop table if exists tematica cascade;
drop table if exists "preferenciaTransporte" cascade;
drop table if exists "rutaDinamica" cascade;
drop table if exists "rutaFija" cascade;
drop table if exists ruta cascade;
drop table if exists "idiomaGuia" cascade;
drop table if exists "especialidadGuia" cascade;

-- ============================================================================
-- 2. ATRIBUTOS MULTIVALUADOS DE GUÍA
-- ============================================================================
create table "especialidadGuia" (
    rtn              varchar(20)  not null,
    "codigoLicencia" varchar(20)  not null,
    especialidad     varchar(100) not null,
    constraint pk_especialidad_guia primary key (rtn, "codigoLicencia", especialidad),
    constraint fk_especialidad_guia__guia foreign key (rtn, "codigoLicencia")
        references guia (rtn, "codigoLicencia")
        on update cascade on delete cascade
);

create table "idiomaGuia" (
    rtn              varchar(20) not null,
    "codigoLicencia" varchar(20) not null,
    idioma           varchar(80) not null,
    constraint pk_idioma_guia primary key (rtn, "codigoLicencia", idioma),
    constraint fk_idioma_guia__guia foreign key (rtn, "codigoLicencia")
        references guia (rtn, "codigoLicencia")
        on update cascade on delete cascade
);

-- ============================================================================
-- 3. RUTA Y SU ESPECIALIZACIÓN TOTAL Y DISJUNTA (RutaFija / RutaDinamica)
--    Implementa: [RR-25] (con trigger) y [RR-26]
-- ============================================================================
create table ruta (
    "nombreEstado"       varchar(60)  not null,
    "nombreMunicipio"    varchar(80)  not null,
    "nombreRuta"         varchar(200) not null,
    "duracionEstimada"   numeric(8,2) not null,
    "mejorHorarioInicio" time         not null,
    "nivelDificultad"    varchar(30)  not null,
    "tipoRuta"           varchar(10)  not null,
    constraint pk_ruta primary key ("nombreEstado", "nombreMunicipio", "nombreRuta"),
    constraint fk_ruta__municipio foreign key ("nombreEstado", "nombreMunicipio")
        references municipio ("nombreEstado", "nombreMunicipio")
        on update cascade on delete restrict,
    constraint exp_ruta_rr26_duracion check ("duracionEstimada" > 0),
    constraint dom_ruta__tipo         check ("tipoRuta" in ('fija', 'dinamica')),
    constraint dom_ruta__dificultad   check (
        "nivelDificultad" in ('facil', 'moderado', 'dificil', 'experto')
    )
);

create table "rutaFija" (
    "nombreEstado"    varchar(60)  not null,
    "nombreMunicipio" varchar(80)  not null,
    "nombreRuta"      varchar(200) not null,
    constraint pk_ruta_fija primary key ("nombreEstado", "nombreMunicipio", "nombreRuta"),
    constraint fk_ruta_fija__ruta foreign key ("nombreEstado", "nombreMunicipio", "nombreRuta")
        references ruta ("nombreEstado", "nombreMunicipio", "nombreRuta")
        on update cascade on delete cascade
);

create table "rutaDinamica" (
    "nombreEstado"    varchar(60)  not null,
    "nombreMunicipio" varchar(80)  not null,
    "nombreRuta"      varchar(200) not null,
    "tipoDocumento"   varchar(20)  not null,
    "numeroDocumento" varchar(30)  not null,
    constraint pk_ruta_dinamica primary key ("nombreEstado", "nombreMunicipio", "nombreRuta"),
    constraint fk_ruta_dinamica__ruta foreign key ("nombreEstado", "nombreMunicipio", "nombreRuta")
        references ruta ("nombreEstado", "nombreMunicipio", "nombreRuta")
        on update cascade on delete cascade,
    constraint fk_ruta_dinamica__visitante foreign key ("tipoDocumento", "numeroDocumento")
        references visitante ("tipoDocumento", "numeroDocumento")
        on update cascade on delete restrict
);

-- ============================================================================
-- 4. PREFERENCIAS DE TRANSPORTE, TEMÁTICAS Y ASIGNACIÓN DE GUÍAS
-- ============================================================================
create table "preferenciaTransporte" (
    "nombreEstado"          varchar(60)  not null,
    "nombreMunicipio"       varchar(80)  not null,
    "nombreRuta"            varchar(200) not null,
    "preferenciaTransporte" varchar(80)  not null,
    constraint pk_preferencia_transporte primary key (
        "nombreEstado", "nombreMunicipio", "nombreRuta", "preferenciaTransporte"
    ),
    constraint fk_pref_transporte__ruta foreign key ("nombreEstado", "nombreMunicipio", "nombreRuta")
        references ruta ("nombreEstado", "nombreMunicipio", "nombreRuta")
        on update cascade on delete cascade
);

create table tematica (
    "nombreEstado"    varchar(60)  not null,
    "nombreMunicipio" varchar(80)  not null,
    "nombreRuta"      varchar(200) not null,
    "nombreCategoria" varchar(60)  not null,
    constraint pk_tematica primary key (
        "nombreEstado", "nombreMunicipio", "nombreRuta", "nombreCategoria"
    ),
    constraint fk_tematica__ruta foreign key ("nombreEstado", "nombreMunicipio", "nombreRuta")
        references ruta ("nombreEstado", "nombreMunicipio", "nombreRuta")
        on update cascade on delete cascade,
    constraint fk_tematica__categoria foreign key ("nombreCategoria")
        references categoria ("nombreCategoria")
        on update cascade on delete restrict
);

create table "guiaRuta" (
    rtn               varchar(20)  not null,
    "codigoLicencia"  varchar(20)  not null,
    "nombreEstado"    varchar(60)  not null,
    "nombreMunicipio" varchar(80)  not null,
    "nombreRuta"      varchar(200) not null,
    constraint pk_guia_ruta primary key (
        rtn, "codigoLicencia", "nombreEstado", "nombreMunicipio", "nombreRuta"
    ),
    constraint fk_guia_ruta__guia foreign key (rtn, "codigoLicencia")
        references guia (rtn, "codigoLicencia")
        on update cascade on delete restrict,
    constraint fk_guia_ruta__ruta foreign key ("nombreEstado", "nombreMunicipio", "nombreRuta")
        references ruta ("nombreEstado", "nombreMunicipio", "nombreRuta")
        on update cascade on delete cascade
);

-- ============================================================================
-- 5. ETAPA DE RUTA (Secuencia ordenada de Hitos y Paradas de Transporte)
--    Implementa: [RR-28], [RR-29], [RR-30] (parcial), [RR-32]
-- ============================================================================
create table etapa (
    "nombreEstadoRuta"    varchar(60)  not null,
    "nombreMunicipioRuta" varchar(80)  not null,
    "nombreRuta"          varchar(200) not null,
    "numeroSecuencia"     integer      not null,
    "modoTransporte"      varchar(50),
    "tiempoDesdeAnterior" numeric(8,2),
    -- Arco hacia Hito (4 columnas)
    "nombreEstadoHito"    varchar(60),
    "nombreMunicipioHito" varchar(80),
    "nombreParroquia"     varchar(80),
    "nombreHito"          varchar(120),
    -- Arco hacia ParadaTransporte (1 columna)
    "codigoOficial"       varchar(20),
    -- Vía de acceso (obligatoria desde la etapa 2)
    "codigoVia"           varchar(20),

    constraint pk_etapa primary key (
        "nombreEstadoRuta", "nombreMunicipioRuta", "nombreRuta", "numeroSecuencia"
    ),
    constraint fk_etapa__ruta foreign key ("nombreEstadoRuta", "nombreMunicipioRuta", "nombreRuta")
        references ruta ("nombreEstado", "nombreMunicipio", "nombreRuta")
        on update cascade on delete cascade,
    constraint fk_etapa__hito foreign key (
        "nombreEstadoHito", "nombreMunicipioHito", "nombreParroquia", "nombreHito"
    )
        references hito ("nombreEstado", "nombreMunicipio", "nombreParroquia", "nombreHito")
        on update cascade on delete restrict,
    constraint fk_etapa__parada foreign key ("codigoOficial")
        references "paradaTransporte" ("codigoOficial")
        on update cascade on delete restrict,
    constraint fk_etapa__via foreign key ("codigoVia")
        references via ("codigoVia")
        on update cascade on delete restrict,

    -- [RR-28] Las 4 columnas de Hito son todas nulas o ninguna lo es
    constraint exp_etapa_rr28_hito_completo check (
        ("nombreEstadoHito" is null and "nombreMunicipioHito" is null
         and "nombreParroquia" is null and "nombreHito" is null)
        or
        ("nombreEstadoHito" is not null and "nombreMunicipioHito" is not null
         and "nombreParroquia" is not null and "nombreHito" is not null)
    ),
    -- [RR-29] Arco exclusivo: Hito XOR ParadaTransporte
    constraint exp_etapa_rr29_arco_exclusivo check (
        ("nombreHito" is not null and "codigoOficial" is null)
        or
        ("nombreHito" is null and "codigoOficial" is not null)
    ),
    -- [RR-30] Número de secuencia mayor o igual a 1
    constraint exp_etapa_rr30_secuencia check ("numeroSecuencia" >= 1),
    -- [RR-32] Desde etapa 2: vía, modo de transporte y tiempo obligatorios
    constraint exp_etapa_rr32_desde_segunda check (
        "numeroSecuencia" = 1
        or (
            "numeroSecuencia" > 1
            and "codigoVia" is not null
            and "modoTransporte" is not null
            and "tiempoDesdeAnterior" is not null
            and "tiempoDesdeAnterior" >= 0
        )
    ),
    constraint dom_etapa__tiempo check (
        "tiempoDesdeAnterior" is null or "tiempoDesdeAnterior" >= 0
    )
);

-- ============================================================================
-- 6. RECORRIDO DE RUTA Y VISITA A HITO (Historial verificado del Visitante)
--    Implementa: [RR-33]
-- ============================================================================
create table recorrido (
    "codigoRecorrido"     varchar(30)  not null,
    "fechaRealizacion"    date         not null,
    "estadoRecorrido"     varchar(20)  not null,
    "tipoDocumento"       varchar(20)  not null,
    "numeroDocumento"     varchar(30)  not null,
    "nombreEstadoRuta"    varchar(60)  not null,
    "nombreMunicipioRuta" varchar(80)  not null,
    "nombreRuta"          varchar(200) not null,
    constraint pk_recorrido primary key ("codigoRecorrido"),
    constraint fk_recorrido__visitante foreign key ("tipoDocumento", "numeroDocumento")
        references visitante ("tipoDocumento", "numeroDocumento")
        on update cascade on delete restrict,
    constraint fk_recorrido__ruta foreign key ("nombreEstadoRuta", "nombreMunicipioRuta", "nombreRuta")
        references ruta ("nombreEstado", "nombreMunicipio", "nombreRuta")
        on update cascade on delete restrict,
    constraint exp_recorrido_rr33_estado check (
        "estadoRecorrido" in ('enCurso', 'completado')
    )
);

create table "visitaHito" (
    "tipoDocumento"       varchar(20)  not null,
    "numeroDocumento"     varchar(30)  not null,
    "fechaHora"           timestamp    not null,
    "nombreEstadoHito"    varchar(60)  not null,
    "nombreMunicipioHito" varchar(80)  not null,
    "nombreParroquia"     varchar(80)  not null,
    "nombreHito"          varchar(120) not null,
    constraint pk_visita_hito primary key (
        "tipoDocumento", "numeroDocumento", "fechaHora",
        "nombreEstadoHito", "nombreMunicipioHito", "nombreParroquia", "nombreHito"
    ),
    constraint fk_visita_hito__visitante foreign key ("tipoDocumento", "numeroDocumento")
        references visitante ("tipoDocumento", "numeroDocumento")
        on update cascade on delete restrict,
    constraint fk_visita_hito__hito foreign key (
        "nombreEstadoHito", "nombreMunicipioHito", "nombreParroquia", "nombreHito"
    )
        references hito ("nombreEstado", "nombreMunicipio", "nombreParroquia", "nombreHito")
        on update cascade on delete restrict
);

-- ============================================================================
-- 7. EVALUACIÓN DE EXPERIENCIA (Inmutable ante UPDATE)
--    Implementa: [RR-34], [RR-35], [RR-36] (y [RR-37], [RR-38] por trigger)
-- ============================================================================
create table evaluacion (
    "codigoResena"          varchar(30) not null,
    calificacion            integer     not null,
    "indiceSeguridad"       integer     not null,
    "fechaEmision"          date        not null,
    opinion                 text        not null,
    "verificacionRecorrido" boolean     not null default false,
    "tipoDocumento"         varchar(20) not null,
    "numeroDocumento"       varchar(30) not null,
    -- Arco hacia Hito (4 columnas)
    "nombreEstadoHito"      varchar(60),
    "nombreMunicipioHito"   varchar(80),
    "nombreParroquia"       varchar(80),
    "nombreHito"            varchar(120),
    -- Arco hacia Ruta (3 columnas)
    "nombreEstadoRuta"      varchar(60),
    "nombreMunicipioRuta"   varchar(80),
    "nombreRuta"            varchar(200),

    constraint pk_evaluacion primary key ("codigoResena"),
    constraint fk_evaluacion__visitante foreign key ("tipoDocumento", "numeroDocumento")
        references visitante ("tipoDocumento", "numeroDocumento")
        on update cascade on delete restrict,
    constraint fk_evaluacion__hito foreign key (
        "nombreEstadoHito", "nombreMunicipioHito", "nombreParroquia", "nombreHito"
    )
        references hito ("nombreEstado", "nombreMunicipio", "nombreParroquia", "nombreHito")
        on update cascade on delete restrict,
    constraint fk_evaluacion__ruta foreign key ("nombreEstadoRuta", "nombreMunicipioRuta", "nombreRuta")
        references ruta ("nombreEstado", "nombreMunicipio", "nombreRuta")
        on update cascade on delete restrict,

    -- [RR-36] Escala de 1 a 5
    constraint exp_evaluacion_rr36_calificacion check (calificacion between 1 and 5),
    constraint exp_evaluacion_rr36_seguridad    check ("indiceSeguridad" between 1 and 5),
    -- [RR-34] Clave foránea de Hito completa o nula
    constraint exp_evaluacion_rr34_hito_completo check (
        ("nombreEstadoHito" is null and "nombreMunicipioHito" is null
         and "nombreParroquia" is null and "nombreHito" is null)
        or
        ("nombreEstadoHito" is not null and "nombreMunicipioHito" is not null
         and "nombreParroquia" is not null and "nombreHito" is not null)
    ),
    -- [RR-34] Clave foránea de Ruta completa o nula
    constraint exp_evaluacion_rr34_ruta_completa check (
        ("nombreEstadoRuta" is null and "nombreMunicipioRuta" is null and "nombreRuta" is null)
        or
        ("nombreEstadoRuta" is not null and "nombreMunicipioRuta" is not null and "nombreRuta" is not null)
    ),
    -- [RR-35] Arco exclusivo: Hito XOR Ruta
    constraint exp_evaluacion_rr35_arco_exclusivo check (
        ("nombreHito" is not null and "nombreRuta" is null)
        or
        ("nombreHito" is null and "nombreRuta" is not null)
    )
);

-- ============================================================================
-- 8. SERVICIO COMERCIAL Y EXPERIENCIA PROMOCIONAL
--    Implementa: [RR-39], [RR-40], [RR-41]
-- ============================================================================
create table servicio (
    rif              varchar(20)   not null,
    "nombreServicio" varchar(150)  not null,
    tipologia        varchar(80)   not null,
    precio           numeric(12,2) not null,
    constraint pk_servicio primary key (rif, "nombreServicio"),
    constraint fk_servicio__comercio foreign key (rif)
        references comercio (rif)
        on update cascade on delete cascade,
    constraint exp_servicio_rr39_precio check (precio >= 0)
);

create table experiencia (
    titulo                varchar(200)  not null,
    "fechaActivacion"     date          not null,
    descripcion           text          not null,
    "precioTotal"         numeric(12,2) not null,
    "cupoMaximo"          integer       not null,
    "porcentajeDescuento" numeric(5,2)  not null,
    "fechaVencimiento"    date          not null,
    "codigoPromocional"   varchar(50),
    rif                   varchar(20)   not null,
    rtn                   varchar(20)   not null,
    "codigoLicencia"      varchar(20)   not null,
    "nombreEstadoRuta"    varchar(60)   not null,
    "nombreMunicipioRuta" varchar(80)   not null,
    "nombreRuta"          varchar(200)  not null,

    constraint pk_experiencia primary key (titulo, "fechaActivacion"),
    constraint fk_experiencia__comercio foreign key (rif)
        references comercio (rif)
        on update cascade on delete restrict,
    constraint fk_experiencia__guia foreign key (rtn, "codigoLicencia")
        references guia (rtn, "codigoLicencia")
        on update cascade on delete restrict,
    constraint fk_experiencia__ruta foreign key ("nombreEstadoRuta", "nombreMunicipioRuta", "nombreRuta")
        references ruta ("nombreEstado", "nombreMunicipio", "nombreRuta")
        on update cascade on delete restrict,

    -- [RR-40] Vencimiento posterior a activación
    constraint exp_experiencia_rr40_fechas    check ("fechaVencimiento" > "fechaActivacion"),
    -- [RR-41] Cupo, precio y descuento válidos
    constraint exp_experiencia_rr41_precio    check ("precioTotal" >= 0),
    constraint exp_experiencia_rr41_cupo      check ("cupoMaximo" >= 1),
    constraint exp_experiencia_rr41_descuento check ("porcentajeDescuento" between 0 and 100)
);

create table "experienciaHito" (
    titulo            varchar(200) not null,
    "fechaActivacion" date         not null,
    "nombreEstado"    varchar(60)  not null,
    "nombreMunicipio" varchar(80)  not null,
    "nombreParroquia" varchar(80)  not null,
    "nombreHito"      varchar(120) not null,
    constraint pk_experiencia_hito primary key (
        titulo, "fechaActivacion", "nombreEstado", "nombreMunicipio", "nombreParroquia", "nombreHito"
    ),
    constraint fk_exp_hito__experiencia foreign key (titulo, "fechaActivacion")
        references experiencia (titulo, "fechaActivacion")
        on update cascade on delete cascade,
    constraint fk_exp_hito__hito foreign key (
        "nombreEstado", "nombreMunicipio", "nombreParroquia", "nombreHito"
    )
        references hito ("nombreEstado", "nombreMunicipio", "nombreParroquia", "nombreHito")
        on update cascade on delete restrict
);

create table "experienciaServicio" (
    titulo            varchar(200) not null,
    "fechaActivacion" date         not null,
    rif               varchar(20)  not null,
    "nombreServicio"  varchar(150) not null,
    constraint pk_experiencia_servicio primary key (titulo, "fechaActivacion", rif, "nombreServicio"),
    constraint fk_exp_servicio__experiencia foreign key (titulo, "fechaActivacion")
        references experiencia (titulo, "fechaActivacion")
        on update cascade on delete cascade,
    constraint fk_exp_servicio__servicio foreign key (rif, "nombreServicio")
        references servicio (rif, "nombreServicio")
        on update cascade on delete restrict
);

-- ============================================================================
-- 9. CREDENCIAL DIGITAL DE ACCESO (Protegida contra DELETE)
--    Implementa: [RR-42], [RR-43], [RR-45], [RR-46] (parcial), [RR-48]
-- ============================================================================
create table credencial (
    "codigoVerificacion"    varchar(50)   not null,
    "fechaProgramada"       date          not null,
    "horaProgramada"        time          not null,
    "montoAbonado"          numeric(12,2) not null,
    "cantidadBeneficiarios" integer       not null,
    "estadoPase"            varchar(20)   not null,
    "horaInicio"            time          not null,
    "horaFin"               time          not null,
    "fechaHoraCanje"        timestamp,
    "tipoDocumento"         varchar(20)   not null,
    "numeroDocumento"       varchar(30)   not null,
    -- Arco hacia Hito (4 columnas)
    "nombreEstadoHito"      varchar(60),
    "nombreMunicipioHito"   varchar(80),
    "nombreParroquia"       varchar(80),
    "nombreHito"            varchar(120),
    -- Arco hacia Servicio (2 columnas)
    rif                     varchar(20),
    "nombreServicio"        varchar(150),
    -- Usuario validador (Comercio o Guía)
    "idUsuarioValida"       integer,

    constraint pk_credencial primary key ("codigoVerificacion"),
    constraint fk_credencial__visitante foreign key ("tipoDocumento", "numeroDocumento")
        references visitante ("tipoDocumento", "numeroDocumento")
        on update cascade on delete restrict,
    constraint fk_credencial__hito foreign key (
        "nombreEstadoHito", "nombreMunicipioHito", "nombreParroquia", "nombreHito"
    )
        references hito ("nombreEstado", "nombreMunicipio", "nombreParroquia", "nombreHito")
        on update cascade on delete restrict,
    constraint fk_credencial__servicio foreign key (rif, "nombreServicio")
        references servicio (rif, "nombreServicio")
        on update cascade on delete restrict,
    constraint fk_credencial__usuario_valida foreign key ("idUsuarioValida")
        references usuario ("idUsuario")
        on update cascade on delete restrict,

    -- [RR-45] Estados válidos del pase
    constraint exp_credencial_rr45_estado check (
        "estadoPase" in ('emitido', 'canjeado', 'cancelado', 'vencido')
    ),
    -- [RR-48] Horario autorizado, beneficiarios y monto
    constraint exp_credencial_rr48_horario       check ("horaInicio" < "horaFin"),
    constraint exp_credencial_rr48_beneficiarios check ("cantidadBeneficiarios" >= 1),
    constraint exp_credencial_rr48_monto         check ("montoAbonado" >= 0),
    -- [RR-42] Clave foránea de Hito completa o nula
    constraint exp_credencial_rr42_hito_completo check (
        ("nombreEstadoHito" is null and "nombreMunicipioHito" is null
         and "nombreParroquia" is null and "nombreHito" is null)
        or
        ("nombreEstadoHito" is not null and "nombreMunicipioHito" is not null
         and "nombreParroquia" is not null and "nombreHito" is not null)
    ),
    -- [RR-42] Clave foránea de Servicio completa o nula
    constraint exp_credencial_rr42_serv_completo check (
        (rif is null and "nombreServicio" is null)
        or
        (rif is not null and "nombreServicio" is not null)
    ),
    -- [RR-43] Arco exclusivo: Hito XOR Servicio
    constraint exp_credencial_rr43_arco_exclusivo check (
        ("nombreHito" is not null and "nombreServicio" is null)
        or
        ("nombreHito" is null and "nombreServicio" is not null)
    ),
    -- [RR-46] Canjeado si y solo si tiene validador y fecha/hora de canje
    constraint exp_credencial_rr46_canje_completo check (
        ("estadoPase" = 'canjeado') = ("idUsuarioValida" is not null and "fechaHoraCanje" is not null)
    )
);
