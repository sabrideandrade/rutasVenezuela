-- tablas de usuarios (gestion de usuario transversal HU-01 a HU-08)

drop table if exists "apellidoAdministrador", "nombreAdministrador", administrador,
    competencia, institucion, "horarioComercio", comercio,
    "idiomaGuia", "especialidadGuia", guia,
    "accesibilidadVisitante", "apellidoVisitante", "nombreVisitante", visitante,
    usuario cascade;

-- la llave de entrada de todos los actores
create table usuario (
    "idUsuario" integer generated always as identity primary key,
    contrasena varchar(200) not null
);

-- visitante
create table visitante (
    "tipoDocumento" varchar(10),
    "numeroDocumento" varchar(20),
    "paisOrigen" varchar(60) not null,
    "idiomaNativo" varchar(40) not null,
    "telefonoEmergencia" varchar(20) not null,
    "grupoSanguineo" varchar(3) not null,
    "idUsuario" integer not null unique references usuario on delete cascade,  -- RR-02
    primary key ("tipoDocumento", "numeroDocumento"),
    check ("tipoDocumento" in ('cedula', 'pasaporte'))                       -- RR-03
);

create table "nombreVisitante" (
    "tipoDocumento" varchar(10),
    "numeroDocumento" varchar(20),
    nombre varchar(40),
    primary key ("tipoDocumento", "numeroDocumento", nombre),
    foreign key ("tipoDocumento", "numeroDocumento") references visitante on delete cascade
);

create table "apellidoVisitante" (
    "tipoDocumento" varchar(10),
    "numeroDocumento" varchar(20),
    apellido varchar(40),
    primary key ("tipoDocumento", "numeroDocumento", apellido),
    foreign key ("tipoDocumento", "numeroDocumento") references visitante on delete cascade
);

create table "accesibilidadVisitante" (
    "tipoDocumento" varchar(10),
    "numeroDocumento" varchar(20),
    accesibilidad varchar(60),
    primary key ("tipoDocumento", "numeroDocumento", accesibilidad),
    foreign key ("tipoDocumento", "numeroDocumento") references visitante on delete cascade
);

-- guia
create table guia (
    rtn varchar(20),
    "codigoLicencia" varchar(20),
    "nombreCompleto" varchar(100) not null,
    "acreditacionOficial" varchar(100) not null,
    "aniosTrayectoria" integer not null,
    "tarifaHoraria" numeric(10,2) not null,
    "zonaGeografica" varchar(100) not null,
    "idUsuario" integer not null unique references usuario on delete cascade,  -- RR-05
    primary key (rtn, "codigoLicencia"),
    check ("aniosTrayectoria" >= 0 and "tarifaHoraria" >= 0)                   -- RR-06
);

create table "especialidadGuia" (
    rtn varchar(20),
    "codigoLicencia" varchar(20),
    especialidad varchar(60),
    primary key (rtn, "codigoLicencia", especialidad),
    foreign key (rtn, "codigoLicencia") references guia on delete cascade
);

create table "idiomaGuia" (
    rtn varchar(20),
    "codigoLicencia" varchar(20),
    idioma varchar(40),
    primary key (rtn, "codigoLicencia", idioma),
    foreign key (rtn, "codigoLicencia") references guia on delete cascade
);

-- comercio
create table comercio (
    rif varchar(15) primary key,
    "razonSocial" varchar(100) not null unique,                               -- RR-07
    "categoriaComercial" varchar(60) not null,
    aforo integer not null,
    "permisoSanitario" varchar(30) not null,
    "cuentaBancaria" varchar(30) not null,
    latitud numeric(9,6) not null,
    longitud numeric(9,6) not null,
    elevacion numeric(8,2) not null,
    "alturaEstructura" numeric(8,2) not null,
    "idUsuario" integer not null unique references usuario on delete cascade, -- RR-08
    check (latitud between -90 and 90 and longitud between -180 and 180
           and "alturaEstructura" >= 0 and aforo >= 1)                         -- RR-09
);

create table "horarioComercio" (
    rif varchar(15) references comercio on delete cascade,
    dia varchar(10),
    "horaApertura" time not null,
    "horaCierre" time not null,
    primary key (rif, dia),
    check (dia in ('lunes', 'martes', 'miércoles', 'jueves', 'viernes', 'sábado', 'domingo')
           and "horaApertura" < "horaCierre")                                  -- RR-10
);

-- institucion
create table institucion (
    rif varchar(15) primary key,
    "denominacionOficial" varchar(150) not null unique,                       -- RR-11
    "nivelTerritorial" varchar(30) not null,
    "funcionarioEnlace" varchar(100) not null,
    "decretoAdscripcion" varchar(100) not null,
    "idUsuario" integer not null unique references usuario on delete cascade  -- RR-12
);

-- municipios donde la institucion tiene competencia
create table competencia (
    rif varchar(15) references institucion on delete cascade,
    "nombreEstado" varchar(60),
    "nombreMunicipio" varchar(60),
    primary key (rif, "nombreEstado", "nombreMunicipio"),
    foreign key ("nombreEstado", "nombreMunicipio") references municipio
);

-- administrador
create table administrador (
    "codigoAdministrador" varchar(20) primary key,
    "idUsuario" integer not null unique references usuario on delete cascade  -- RR-13
);

create table "nombreAdministrador" (
    "codigoAdministrador" varchar(20) references administrador on delete cascade,
    nombre varchar(40),
    primary key ("codigoAdministrador", nombre)
);

create table "apellidoAdministrador" (
    "codigoAdministrador" varchar(20) references administrador on delete cascade,
    apellido varchar(40),
    primary key ("codigoAdministrador", apellido)
);
