
-- Gestion de guias, rutas, etapas, recorridos, evaluaciones, experiencias y credenciales

-- ============================================================================
-- 0. LIMPIEZA DE OBJETOS PROPIOS DEL BLOQUE 2
-- ============================================================================
drop function if exists "buscarRutas" cascade;
drop function if exists "canjearCredencial" cascade;
drop function if exists "reporteRankingRutas" cascade;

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
drop table if exists "idiomaGuia" cascade;
drop table if exists "especialidadGuia" cascade;
drop table if exists guia cascade;

-- ============================================================================
-- 1. TABLAS DE DEPENDENCIA EXTERNA (PARA EJECUCION INDEPENDIENTE DE LA RAMA)
-- Al hacer el merge final con Usuarios, Bloque 1 y Bloque 3, esta seccion se omite
-- ============================================================================

-- Usuarios transversal
create table if not exists usuario (
    "idUsuario" varchar(40) not null,
    contrasena varchar(255) not null,
    constraint "pkUsuario" primary key ("idUsuario")
);

create table if not exists visitante (
    "tipoDocumento" varchar(15) not null,
    "numeroDocumento" varchar(25) not null,
    "paisOrigen" varchar(60) not null,
    "idiomaNativo" varchar(40) not null,
    "telefonoEmergencia" varchar(25) not null,
    "grupoSanguineo" varchar(5) not null,
    "idUsuario" varchar(40) not null,
    constraint "pkVisitante" primary key ("tipoDocumento", "numeroDocumento"),
    constraint "ukVisitanteUsuario" unique ("idUsuario"),
    constraint "fkVisitanteUsuario" foreign key ("idUsuario")
        references usuario ("idUsuario") on update cascade on delete cascade,
    constraint "chkVisitanteDoc" check ("tipoDocumento" in ('cedula', 'pasaporte'))
);

create table if not exists "nombreVisitante" (
    "tipoDocumento" varchar(15) not null,
    "numeroDocumento" varchar(25) not null,
    nombre varchar(60) not null,
    constraint "pkNombreVisitante" primary key ("tipoDocumento", "numeroDocumento", nombre),
    constraint "fkNvVisitante" foreign key ("tipoDocumento", "numeroDocumento")
        references visitante ("tipoDocumento", "numeroDocumento") on update cascade on delete cascade
);

create table if not exists "apellidoVisitante" (
    "tipoDocumento" varchar(15) not null,
    "numeroDocumento" varchar(25) not null,
    apellido varchar(60) not null,
    constraint "pkApellidoVisitante" primary key ("tipoDocumento", "numeroDocumento", apellido),
    constraint "fkAvVisitante" foreign key ("tipoDocumento", "numeroDocumento")
        references visitante ("tipoDocumento", "numeroDocumento") on update cascade on delete cascade
);

create table if not exists comercio (
    rif varchar(20) not null,
    "razonSocial" varchar(120) not null,
    "categoriaComercial" varchar(60) not null,
    aforo integer not null,
    "permisoSanitario" varchar(60) not null,
    "cuentaBancaria" varchar(30) not null,
    latitud numeric(9,6) not null,
    longitud numeric(9,6) not null,
    elevacion numeric(8,2) not null,
    "alturaEstructura" numeric(6,2) not null default 0,
    "idUsuario" varchar(40) not null,
    constraint "pkComercio" primary key (rif),
    constraint "ukComercioRazon" unique ("razonSocial"),
    constraint "ukComercioUsuario" unique ("idUsuario"),
    constraint "fkComercioUsuario" foreign key ("idUsuario")
        references usuario ("idUsuario") on update cascade on delete cascade,
    constraint "chkComercioAforo" check (aforo >= 1)
);

-- Bloque 1 (Iliany - estructura identica a su script)
create table if not exists estado (
    "nombreEstado" varchar(60) not null,
    constraint "pkEstado" primary key ("nombreEstado")
);

create table if not exists municipio (
    "nombreEstado" varchar(60) not null,
    "nombreMunicipio" varchar(80) not null,
    constraint "pkMunicipio" primary key ("nombreEstado", "nombreMunicipio"),
    constraint "fkMunicipioEstado" foreign key ("nombreEstado")
        references estado ("nombreEstado") on update cascade on delete restrict
);

create table if not exists parroquia (
    "nombreEstado" varchar(60) not null,
    "nombreMunicipio" varchar(80) not null,
    "nombreParroquia" varchar(80) not null,
    constraint "pkParroquia" primary key ("nombreEstado", "nombreMunicipio", "nombreParroquia"),
    constraint "fkParroquiaMunicipio" foreign key ("nombreEstado", "nombreMunicipio")
        references municipio ("nombreEstado", "nombreMunicipio") on update cascade on delete restrict
);

create table if not exists categoria (
    "nombreCategoria" varchar(60) not null,
    descripcion varchar(300),
    constraint "pkCategoria" primary key ("nombreCategoria")
);

create table if not exists hito (
    "nombreEstado" varchar(60) not null,
    "nombreMunicipio" varchar(80) not null,
    "nombreParroquia" varchar(80) not null,
    "nombreHito" varchar(120) not null,
    "estadoOperativo" varchar(30) not null default 'disponible',
    "estadoConservacion" varchar(30),
    "libreAcceso" boolean not null,
    latitud numeric(9,6) not null,
    longitud numeric(9,6) not null,
    elevacion numeric(8,2) not null,
    "alturaEstructura" numeric(6,2) not null default 0,
    constraint "pkHito" primary key ("nombreEstado", "nombreMunicipio", "nombreParroquia", "nombreHito"),
    constraint "fkHitoParroquia" foreign key ("nombreEstado", "nombreMunicipio", "nombreParroquia")
        references parroquia ("nombreEstado", "nombreMunicipio", "nombreParroquia") on update cascade on delete restrict
);

-- Bloque 3 (Leonardo - minimas para Etapa)
create table if not exists via (
    "codigoVia" varchar(30) not null,
    "nombreVia" varchar(120) not null,
    "tipoVia" varchar(40) not null,
    "condicionTerreno" varchar(40) not null,
    desnivel numeric(6,2),
    "estadoVia" varchar(30) not null default 'habilitada',
    constraint "pkVia" primary key ("codigoVia")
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
    constraint "pkParadaTransporte" primary key ("codigoOficial")
);

-- ============================================================================
-- 2. TABLAS DEL BLOQUE 2 (VERONICA BETANCOURT - 18 TABLAS)
-- ============================================================================

-- Gestion de Guias Turisticos
create table guia (
    rtn varchar(20) not null,
    "codigoLicencia" varchar(30) not null,
    "nombreCompleto" varchar(120) not null,
    "acreditacionOficial" varchar(80) not null,
    "aniosTrayectoria" integer not null,
    "tarifaHoraria" numeric(10,2) not null,
    "zonaGeografica" varchar(100) not null,
    "idUsuario" varchar(40) not null,
    constraint "pkGuia" primary key (rtn, "codigoLicencia"),
    -- RR-05
    constraint "ukGuiaUsuario" unique ("idUsuario"),
    constraint "fkGuiaUsuario" foreign key ("idUsuario")
        references usuario ("idUsuario") on update cascade on delete cascade,
    -- RR-06
    constraint "chkGuiaTrayectoria" check ("aniosTrayectoria" >= 0),
    constraint "chkGuiaTarifa" check ("tarifaHoraria" >= 0)
);

create table "especialidadGuia" (
    rtn varchar(20) not null,
    "codigoLicencia" varchar(30) not null,
    especialidad varchar(60) not null,
    constraint "pkEspecialidadGuia" primary key (rtn, "codigoLicencia", especialidad),
    constraint "fkEgGuia" foreign key (rtn, "codigoLicencia")
        references guia (rtn, "codigoLicencia") on update cascade on delete cascade
);

create table "idiomaGuia" (
    rtn varchar(20) not null,
    "codigoLicencia" varchar(30) not null,
    idioma varchar(40) not null,
    constraint "pkIdiomaGuia" primary key (rtn, "codigoLicencia", idioma),
    constraint "fkIgGuia" foreign key (rtn, "codigoLicencia")
        references guia (rtn, "codigoLicencia") on update cascade on delete cascade
);

-- Gestion de Rutas y Etapas
create table ruta (
    "nombreEstado" varchar(60) not null,
    "nombreMunicipio" varchar(80) not null,
    "nombreRuta" varchar(120) not null,
    "duracionEstimada" integer not null, -- expresada en minutos
    "mejorHorarioInicio" time not null,
    "nivelDificultad" varchar(20) not null,
    "tipoRuta" varchar(15) not null,
    constraint "pkRuta" primary key ("nombreEstado", "nombreMunicipio", "nombreRuta"),
    constraint "fkRutaMunicipio" foreign key ("nombreEstado", "nombreMunicipio")
        references municipio ("nombreEstado", "nombreMunicipio") on update cascade on delete restrict,
    -- RR-26
    constraint "chkRutaDuracion" check ("duracionEstimada" > 0),
    constraint "chkRutaDificultad" check ("nivelDificultad" in ('baja', 'media', 'alta')),
    constraint "chkRutaTipo" check ("tipoRuta" in ('fija', 'dinamica'))
);

create table "rutaFija" (
    "nombreEstado" varchar(60) not null,
    "nombreMunicipio" varchar(80) not null,
    "nombreRuta" varchar(120) not null,
    constraint "pkRutaFija" primary key ("nombreEstado", "nombreMunicipio", "nombreRuta"),
    constraint "fkRutaFijaRuta" foreign key ("nombreEstado", "nombreMunicipio", "nombreRuta")
        references ruta ("nombreEstado", "nombreMunicipio", "nombreRuta") on update cascade on delete cascade
);

create table "rutaDinamica" (
    "nombreEstado" varchar(60) not null,
    "nombreMunicipio" varchar(80) not null,
    "nombreRuta" varchar(120) not null,
    "tipoDocumento" varchar(15) not null,
    "numeroDocumento" varchar(25) not null,
    constraint "pkRutaDinamica" primary key ("nombreEstado", "nombreMunicipio", "nombreRuta"),
    constraint "fkRutaDinamicaRuta" foreign key ("nombreEstado", "nombreMunicipio", "nombreRuta")
        references ruta ("nombreEstado", "nombreMunicipio", "nombreRuta") on update cascade on delete cascade,
    constraint "fkRutaDinamicaVisitante" foreign key ("tipoDocumento", "numeroDocumento")
        references visitante ("tipoDocumento", "numeroDocumento") on update cascade on delete cascade
);

create table "preferenciaTransporte" (
    "nombreEstado" varchar(60) not null,
    "nombreMunicipio" varchar(80) not null,
    "nombreRuta" varchar(120) not null,
    "preferenciaTransporte" varchar(40) not null,
    constraint "pkPreferenciaTransporte" primary key
        ("nombreEstado", "nombreMunicipio", "nombreRuta", "preferenciaTransporte"),
    constraint "fkPtRutaDinamica" foreign key ("nombreEstado", "nombreMunicipio", "nombreRuta")
        references "rutaDinamica" ("nombreEstado", "nombreMunicipio", "nombreRuta") on update cascade on delete cascade
);

create table "categoriaTematica" (
    "nombreEstado" varchar(60) not null,
    "nombreMunicipio" varchar(80) not null,
    "nombreRuta" varchar(120) not null,
    "nombreCategoria" varchar(60) not null,
    constraint "pkCategoriaTematica" primary key
        ("nombreEstado", "nombreMunicipio", "nombreRuta", "nombreCategoria"),
    constraint "fkCtRuta" foreign key ("nombreEstado", "nombreMunicipio", "nombreRuta")
        references ruta ("nombreEstado", "nombreMunicipio", "nombreRuta") on update cascade on delete cascade,
    constraint "fkCtCategoria" foreign key ("nombreCategoria")
        references categoria ("nombreCategoria") on update cascade on delete restrict
);

create table "guiaRuta" (
    rtn varchar(20) not null,
    "codigoLicencia" varchar(30) not null,
    "nombreEstado" varchar(60) not null,
    "nombreMunicipio" varchar(80) not null,
    "nombreRuta" varchar(120) not null,
    constraint "pkGuiaRuta" primary key
        (rtn, "codigoLicencia", "nombreEstado", "nombreMunicipio", "nombreRuta"),
    constraint "fkGrGuia" foreign key (rtn, "codigoLicencia")
        references guia (rtn, "codigoLicencia") on update cascade on delete cascade,
    constraint "fkGrRuta" foreign key ("nombreEstado", "nombreMunicipio", "nombreRuta")
        references ruta ("nombreEstado", "nombreMunicipio", "nombreRuta") on update cascade on delete cascade
);

create table etapa (
    "nombreEstadoRuta" varchar(60) not null,
    "nombreMunicipioRuta" varchar(80) not null,
    "nombreRuta" varchar(120) not null,
    "numeroSecuencia" integer not null,
    "modoTransporte" varchar(30),
    "tiempoDesdeAnterior" integer, -- expresado en minutos
    "nombreEstadoHito" varchar(60),
    "nombreMunicipioHito" varchar(80),
    "nombreParroquia" varchar(80),
    "nombreHito" varchar(120),
    "codigoOficial" varchar(30),
    "codigoVia" varchar(30),
    constraint "pkEtapa" primary key
        ("nombreEstadoRuta", "nombreMunicipioRuta", "nombreRuta", "numeroSecuencia"),
    constraint "fkEtapaRuta" foreign key ("nombreEstadoRuta", "nombreMunicipioRuta", "nombreRuta")
        references ruta ("nombreEstado", "nombreMunicipio", "nombreRuta") on update cascade on delete cascade,
    constraint "fkEtapaHito" foreign key ("nombreEstadoHito", "nombreMunicipioHito", "nombreParroquia", "nombreHito")
        references hito ("nombreEstado", "nombreMunicipio", "nombreParroquia", "nombreHito") on update cascade on delete restrict,
    constraint "fkEtapaParada" foreign key ("codigoOficial")
        references "paradaTransporte" ("codigoOficial") on update cascade on delete restrict,
    constraint "fkEtapaVia" foreign key ("codigoVia")
        references via ("codigoVia") on update cascade on delete restrict,
    -- RR-28
    constraint "chkEtapaFkHito" check (
        ("nombreEstadoHito" is null and "nombreMunicipioHito" is null and "nombreParroquia" is null and "nombreHito" is null)
        or
        ("nombreEstadoHito" is not null and "nombreMunicipioHito" is not null and "nombreParroquia" is not null and "nombreHito" is not null)
    ),
    -- RR-29
    constraint "chkEtapaArcoExclusivo" check (
        ("nombreHito" is not null and "codigoOficial" is null)
        or
        ("nombreHito" is null and "codigoOficial" is not null)
    ),
    -- RR-30 (parte inferior)
    constraint "chkEtapaSecuencia" check ("numeroSecuencia" >= 1),
    -- RR-32
    constraint "chkEtapaPosteriorPrimera" check (
        "numeroSecuencia" = 1
        or
        ("codigoVia" is not null and "modoTransporte" is not null and "tiempoDesdeAnterior" is not null and "tiempoDesdeAnterior" >= 0)
    )
);

-- Recorridos, Visitas y Evaluaciones
create table recorrido (
    "codigoRecorrido" serial not null,
    "fechaRealizacion" date not null,
    "estadoRecorrido" varchar(20) not null default 'enCurso',
    "tipoDocumento" varchar(15) not null,
    "numeroDocumento" varchar(25) not null,
    "nombreEstadoRuta" varchar(60) not null,
    "nombreMunicipioRuta" varchar(80) not null,
    "nombreRuta" varchar(120) not null,
    constraint "pkRecorrido" primary key ("codigoRecorrido"),
    constraint "fkRecorridoVisitante" foreign key ("tipoDocumento", "numeroDocumento")
        references visitante ("tipoDocumento", "numeroDocumento") on update cascade on delete cascade,
    constraint "fkRecorridoRuta" foreign key ("nombreEstadoRuta", "nombreMunicipioRuta", "nombreRuta")
        references ruta ("nombreEstado", "nombreMunicipio", "nombreRuta") on update cascade on delete restrict,
    -- RR-33
    constraint "chkRecorridoEstado" check ("estadoRecorrido" in ('enCurso', 'completado'))
);

create table "visitaHito" (
    "tipoDocumento" varchar(15) not null,
    "numeroDocumento" varchar(25) not null,
    "fechaHora" timestamp not null default current_timestamp,
    "nombreEstadoHito" varchar(60) not null,
    "nombreMunicipioHito" varchar(80) not null,
    "nombreParroquia" varchar(80) not null,
    "nombreHito" varchar(120) not null,
    constraint "pkVisitaHito" primary key
        ("tipoDocumento", "numeroDocumento", "fechaHora", "nombreEstadoHito", "nombreMunicipioHito", "nombreParroquia", "nombreHito"),
    constraint "fkVhVisitante" foreign key ("tipoDocumento", "numeroDocumento")
        references visitante ("tipoDocumento", "numeroDocumento") on update cascade on delete cascade,
    constraint "fkVhHito" foreign key ("nombreEstadoHito", "nombreMunicipioHito", "nombreParroquia", "nombreHito")
        references hito ("nombreEstado", "nombreMunicipio", "nombreParroquia", "nombreHito") on update cascade on delete restrict
);

create table evaluacion (
    "codigoResena" serial not null,
    calificacion integer not null,
    "indiceSeguridad" integer not null,
    "fechaEmision" date not null default current_date,
    opinion varchar(1000) not null,
    "verificacionRecorrido" boolean not null,
    "tipoDocumento" varchar(15) not null,
    "numeroDocumento" varchar(25) not null,
    "nombreEstadoHito" varchar(60),
    "nombreMunicipioHito" varchar(80),
    "nombreParroquia" varchar(80),
    "nombreHito" varchar(120),
    "nombreEstadoRuta" varchar(60),
    "nombreMunicipioRuta" varchar(80),
    "nombreRuta" varchar(120),
    constraint "pkEvaluacion" primary key ("codigoResena"),
    constraint "fkEvaluacionVisitante" foreign key ("tipoDocumento", "numeroDocumento")
        references visitante ("tipoDocumento", "numeroDocumento") on update cascade on delete cascade,
    constraint "fkEvaluacionHito" foreign key ("nombreEstadoHito", "nombreMunicipioHito", "nombreParroquia", "nombreHito")
        references hito ("nombreEstado", "nombreMunicipio", "nombreParroquia", "nombreHito") on update cascade on delete restrict,
    constraint "fkEvaluacionRuta" foreign key ("nombreEstadoRuta", "nombreMunicipioRuta", "nombreRuta")
        references ruta ("nombreEstado", "nombreMunicipio", "nombreRuta") on update cascade on delete restrict,
    -- RR-34
    constraint "chkEvaluacionFkHito" check (
        ("nombreEstadoHito" is null and "nombreMunicipioHito" is null and "nombreParroquia" is null and "nombreHito" is null)
        or
        ("nombreEstadoHito" is not null and "nombreMunicipioHito" is not null and "nombreParroquia" is not null and "nombreHito" is not null)
    ),
    constraint "chkEvaluacionFkRuta" check (
        ("nombreEstadoRuta" is null and "nombreMunicipioRuta" is null and "nombreRuta" is null)
        or
        ("nombreEstadoRuta" is not null and "nombreMunicipioRuta" is not null and "nombreRuta" is not null)
    ),
    -- RR-35
    constraint "chkEvaluacionArcoExclusivo" check (
        ("nombreHito" is not null and "nombreRuta" is null)
        or
        ("nombreHito" is null and "nombreRuta" is not null)
    ),
    -- RR-36
    constraint "chkEvaluacionCalificacion" check (calificacion between 1 and 5),
    constraint "chkEvaluacionSeguridad" check ("indiceSeguridad" between 1 and 5)
);

-- Servicios, Experiencias Promocionales y Credenciales Digitales
create table servicio (
    rif varchar(20) not null,
    "nombreServicio" varchar(100) not null,
    tipologia varchar(40) not null,
    precio numeric(10,2) not null,
    constraint "pkServicio" primary key (rif, "nombreServicio"),
    constraint "fkServicioComercio" foreign key (rif)
        references comercio (rif) on update cascade on delete cascade,
    -- RR-39
    constraint "chkServicioPrecio" check (precio >= 0)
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
    rif varchar(20) not null,
    rtn varchar(20) not null,
    "codigoLicencia" varchar(30) not null,
    "nombreEstadoRuta" varchar(60) not null,
    "nombreMunicipioRuta" varchar(80) not null,
    "nombreRuta" varchar(120) not null,
    constraint "pkExperiencia" primary key (titulo, "fechaActivacion"),
    constraint "fkExperienciaComercio" foreign key (rif)
        references comercio (rif) on update cascade on delete cascade,
    constraint "fkExperienciaGuia" foreign key (rtn, "codigoLicencia")
        references guia (rtn, "codigoLicencia") on update cascade on delete restrict,
    constraint "fkExperienciaRuta" foreign key ("nombreEstadoRuta", "nombreMunicipioRuta", "nombreRuta")
        references ruta ("nombreEstado", "nombreMunicipio", "nombreRuta") on update cascade on delete restrict,
    -- RR-40
    constraint "chkExperienciaFechas" check ("fechaVencimiento" > "fechaActivacion"),
    -- RR-41
    constraint "chkExperienciaCupo" check ("cupoMaximo" >= 1),
    constraint "chkExperienciaPrecio" check ("precioTotal" >= 0),
    constraint "chkExperienciaDescuento" check ("porcentajeDescuento" between 0 and 100)
);

create table "experienciaHito" (
    titulo varchar(120) not null,
    "fechaActivacion" date not null,
    "nombreEstado" varchar(60) not null,
    "nombreMunicipio" varchar(80) not null,
    "nombreParroquia" varchar(80) not null,
    "nombreHito" varchar(120) not null,
    constraint "pkExperienciaHito" primary key
        (titulo, "fechaActivacion", "nombreEstado", "nombreMunicipio", "nombreParroquia", "nombreHito"),
    constraint "fkEhExperiencia" foreign key (titulo, "fechaActivacion")
        references experiencia (titulo, "fechaActivacion") on update cascade on delete cascade,
    constraint "fkEhHito" foreign key ("nombreEstado", "nombreMunicipio", "nombreParroquia", "nombreHito")
        references hito ("nombreEstado", "nombreMunicipio", "nombreParroquia", "nombreHito") on update cascade on delete restrict
);

create table "experienciaServicio" (
    titulo varchar(120) not null,
    "fechaActivacion" date not null,
    rif varchar(20) not null,
    "nombreServicio" varchar(100) not null,
    constraint "pkExperienciaServicio" primary key
        (titulo, "fechaActivacion", rif, "nombreServicio"),
    constraint "fkEsExperiencia" foreign key (titulo, "fechaActivacion")
        references experiencia (titulo, "fechaActivacion") on update cascade on delete cascade,
    constraint "fkEsServicio" foreign key (rif, "nombreServicio")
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
    "tipoDocumento" varchar(15) not null,
    "numeroDocumento" varchar(25) not null,
    "nombreEstadoHito" varchar(60),
    "nombreMunicipioHito" varchar(80),
    "nombreParroquia" varchar(80),
    "nombreHito" varchar(120),
    rif varchar(20),
    "nombreServicio" varchar(100),
    "idUsuarioValida" varchar(40),
    constraint "pkCredencial" primary key ("codigoVerificacion"),
    constraint "fkCredencialVisitante" foreign key ("tipoDocumento", "numeroDocumento")
        references visitante ("tipoDocumento", "numeroDocumento") on update cascade on delete restrict,
    constraint "fkCredencialHito" foreign key ("nombreEstadoHito", "nombreMunicipioHito", "nombreParroquia", "nombreHito")
        references hito ("nombreEstado", "nombreMunicipio", "nombreParroquia", "nombreHito") on update cascade on delete restrict,
    constraint "fkCredencialServicio" foreign key (rif, "nombreServicio")
        references servicio (rif, "nombreServicio") on update cascade on delete restrict,
    constraint "fkCredencialValidador" foreign key ("idUsuarioValida")
        references usuario ("idUsuario") on update cascade on delete restrict,
    -- RR-42
    constraint "chkCredencialFkHito" check (
        ("nombreEstadoHito" is null and "nombreMunicipioHito" is null and "nombreParroquia" is null and "nombreHito" is null)
        or
        ("nombreEstadoHito" is not null and "nombreMunicipioHito" is not null and "nombreParroquia" is not null and "nombreHito" is not null)
    ),
    constraint "chkCredencialFkServicio" check (
        (rif is null and "nombreServicio" is null)
        or
        (rif is not null and "nombreServicio" is not null)
    ),
    -- RR-43
    constraint "chkCredencialArcoExclusivo" check (
        ("nombreHito" is not null and "nombreServicio" is null)
        or
        ("nombreHito" is null and "nombreServicio" is not null)
    ),
    -- RR-45
    constraint "chkCredencialEstado" check ("estadoPase" in ('emitido', 'canjeado', 'cancelado', 'vencido')),
    -- RR-46
    constraint "chkCredencialCanjeConsistencia" check (
        ("estadoPase" = 'canjeado' and "idUsuarioValida" is not null and "fechaHoraCanje" is not null)
        or
        ("estadoPase" <> 'canjeado' and "idUsuarioValida" is null and "fechaHoraCanje" is null)
    ),
    -- RR-47
    constraint "chkCredencialCanjeHorario" check (
        "estadoPase" <> 'canjeado'
        or
        ("fechaHoraCanje"::date = "fechaProgramada"
         and "fechaHoraCanje"::time >= "horaInicio"
         and "fechaHoraCanje"::time < "horaFin")
    ),
    -- RR-48
    constraint "chkCredencialRangos" check (
        "horaInicio" < "horaFin" and "cantidadBeneficiarios" >= 1 and "montoAbonado" >= 0
    )
);
