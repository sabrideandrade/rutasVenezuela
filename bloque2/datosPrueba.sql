-- Carga de datos de prueba realistas con contrasenas cifradas (pgcrypto)
create extension if not exists pgcrypto;

begin;

truncate table credencial, "experienciaServicio", "experienciaHito", experiencia, servicio,
               evaluacion, "visitaHito", recorrido, etapa, "guiaRuta", "categoriaTematica",
               "preferenciaTransporte", "rutaDinamica", "rutaFija", ruta restart identity cascade;

-- DATOS DE APOYO TERRITORIAL, HITOS Y VIAS
insert into estado values
('Distrito Capital'),
('Merida'),
('Falcon'),
('Bolivar'),
('Nueva Esparta')
on conflict ("nombreEstado") do nothing;

insert into municipio values
('Distrito Capital', 'Libertador'),
('Merida', 'Libertador'),
('Falcon', 'Miranda'),
('Bolivar', 'Gran Sabana'),
('Nueva Esparta', 'Maneiro')
on conflict ("nombreEstado", "nombreMunicipio") do nothing;

insert into parroquia values
('Distrito Capital', 'Libertador', 'Catedral'),
('Distrito Capital', 'Libertador', 'Altagracia'),
('Distrito Capital', 'Libertador', '23 de Enero'),
('Merida', 'Libertador', 'El Sagrario'),
('Merida', 'Libertador', 'Milla'),
('Falcon', 'Miranda', 'Santa Ana'),
('Bolivar', 'Gran Sabana', 'Santa Elena de Uairen'),
('Nueva Esparta', 'Maneiro', 'Pampatar')
on conflict ("nombreEstado", "nombreMunicipio", "nombreParroquia") do nothing;

insert into categoria values
('Historico', 'Lugares asociados a hechos o personajes de la historia de Venezuela'),
('Religioso', 'Iglesias, catedrales y lugares de devocion'),
('Natural', 'Parques, paisajes y espacios naturales'),
('Museo', 'Espacios con exposiciones permanentes o temporales'),
('Arquitectonico', 'Edificaciones de valor arquitectonico'),
('Plaza publica', 'Plazas y espacios abiertos de encuentro'),
('Gastronomico', 'Espacios vinculados a la cultura culinaria venezolana')
on conflict ("nombreCategoria") do nothing;

insert into hito values
('Distrito Capital', 'Libertador', 'Catedral', 'Plaza Bolivar de Caracas', 'disponible', 'bueno', true, 10.506100, -66.914600, 900, 0),
('Distrito Capital', 'Libertador', 'Catedral', 'Catedral de Caracas', 'disponible', 'bueno', false, 10.506200, -66.913900, 900, 30),
('Distrito Capital', 'Libertador', 'Catedral', 'Casa Natal del Libertador', 'disponible', 'bueno', false, 10.505300, -66.913200, 900, 8),
('Distrito Capital', 'Libertador', 'Altagracia', 'Panteon Nacional', 'disponible', 'bueno', false, 10.514400, -66.911500, 930, 25),
('Distrito Capital', 'Libertador', '23 de Enero', 'Cuartel de la Montana', 'disponible', 'regular', false, 10.508400, -66.926200, 950, 12),
('Merida', 'Libertador', 'El Sagrario', 'Plaza Bolivar de Merida', 'disponible', 'bueno', true, 8.598100, -71.145200, 1630, 0),
('Merida', 'Libertador', 'El Sagrario', 'Catedral Basilica de Merida', 'disponible', 'bueno', false, 8.597600, -71.144900, 1630, 35),
('Merida', 'Libertador', 'Milla', 'Teleferico Mukumbari', 'disponible', 'bueno', false, 8.589900, -71.152300, 1577, 0),
('Falcon', 'Miranda', 'Santa Ana', 'Casco Historico de Coro', 'disponible', 'bueno', true, 11.409200, -69.677800, 20, 0),
('Falcon', 'Miranda', 'Santa Ana', 'Medanos de Coro', 'disponible', 'bueno', false, 11.425000, -69.671000, 15, 0),
('Bolivar', 'Gran Sabana', 'Santa Elena de Uairen', 'Salto Kama', 'disponible', 'bueno', false, 5.424100, -61.224800, 1020, 0),
('Bolivar', 'Gran Sabana', 'Santa Elena de Uairen', 'Quebrada de Jaspe', 'disponible', 'bueno', false, 4.918600, -61.094700, 980, 0),
('Nueva Esparta', 'Maneiro', 'Pampatar', 'Castillo San Carlos de Borromeo', 'disponible', 'bueno', false, 10.996900, -63.796300, 12, 14),
('Nueva Esparta', 'Maneiro', 'Pampatar', 'Faro de Punta Ballena', 'disponible', 'bueno', true, 10.999200, -63.778500, 35, 18)
on conflict ("nombreEstado", "nombreMunicipio", "nombreParroquia", "nombreHito") do nothing;

do $$
begin
    if to_regclass('public."hitoCategoria"') is not null then
        insert into "hitoCategoria" ("nombreEstado", "nombreMunicipio", "nombreParroquia", "nombreHito", "nombreCategoria")
        select "nombreEstado", "nombreMunicipio", "nombreParroquia", "nombreHito", 'Historico'
        from hito
        on conflict do nothing;
    end if;
    if to_regclass('public."horarioHito"') is not null then
        insert into "horarioHito" ("nombreEstado", "nombreMunicipio", "nombreParroquia", "nombreHito", dia, "horaApertura", "horaCierre")
        select "nombreEstado", "nombreMunicipio", "nombreParroquia", "nombreHito", 'lunes', time '08:00', time '17:00'
        from hito
        on conflict do nothing;
    end if;
end $$;

insert into via values
('VIA-CCS-01', 'Esquina La Torre a Madrices', 'boulevard', 'adoquinado', 0, 'habilitada'),
('VIA-CCS-02', 'Avenida Universidad', 'avenida', 'asfaltado', 5, 'habilitada'),
('VIA-CCS-03', 'Bulevar Panteon', 'boulevard', 'adoquinado', 15, 'habilitada'),
('VIA-MER-01', 'Avenida Independencia', 'avenida', 'asfaltado', 10, 'habilitada'),
('VIA-FAL-01', 'Paseo Talavera', 'boulevard', 'adoquinado', 2, 'habilitada'),
('VIA-BOL-01', 'Troncal 10 Gran Sabana', 'carretera', 'asfaltado', 45, 'habilitada'),
('VIA-NUE-01', 'Calle San Carlos Pampatar', 'calle', 'adoquinado', 4, 'habilitada')
on conflict ("codigoVia") do nothing;

insert into "paradaTransporte" values
('PAR-CCS-01', 'Estacion Metro Capitolio', 'metro', 10.00, 'rampaAcceso', 'activa', 5, 300, 10.504900, -66.915200, 900, 0),
('PAR-MER-01', 'Terminal Trolebus Merida Centro', 'trolebus', 15.00, 'rampaAcceso', 'activa', 8, 120, 8.596500, -71.146000, 1625, 0)
on conflict ("codigoOficial") do nothing;

do $$
begin
    if to_regclass('public.tramo') is not null then
        insert into tramo ("codigoVia", "numeroTramo", "inicioLatitud", "inicioLongitud", "inicioElevacion", "finLatitud", "finLongitud", "finElevacion") values
        ('VIA-CCS-01', 1, 10.506100, -66.914600, 900, 10.506200, -66.913900, 900),
        ('VIA-CCS-02', 1, 10.506200, -66.913900, 900, 10.505300, -66.913200, 900),
        ('VIA-CCS-03', 1, 10.505300, -66.913200, 900, 10.514400, -66.911500, 930),
        ('VIA-MER-01', 1, 8.598100, -71.145200, 1630, 8.589900, -71.152300, 1577),
        ('VIA-FAL-01', 1, 11.409200, -69.677800, 20, 11.425000, -69.671000, 15),
        ('VIA-BOL-01', 1, 5.424100, -61.224800, 1020, 4.918600, -61.094700, 980),
        ('VIA-NUE-01', 1, 10.996900, -63.796300, 12, 10.999200, -63.778500, 35)
        on conflict ("codigoVia", "numeroTramo") do nothing;
    end if;

    if to_regclass('public."paradaVia"') is not null then
        insert into "paradaVia" ("codigoOficial", "codigoVia") values
        ('PAR-CCS-01', 'VIA-CCS-02'),
        ('PAR-MER-01', 'VIA-MER-01')
        on conflict ("codigoOficial", "codigoVia") do nothing;
    end if;
end $$;

-- VISITANTES, GUIAS Y COMERCIOS
do $$
declare
    v_uid integer;
begin
    if not exists (select 1 from visitante where "tipoDocumento" = 'cedula' and "numeroDocumento" = 'V-12.345.678') then
        insert into usuario (contrasena) values (crypt('Clave123*', gen_salt('bf'))) returning "idUsuario" into v_uid;
        insert into visitante values ('cedula', 'V-12.345.678', 'Venezuela', 'Espanol', '+58 414 5551234', 'O+', v_uid);
        insert into "nombreVisitante" values ('cedula', 'V-12.345.678', 'Maria'), ('cedula', 'V-12.345.678', 'Alejandra');
        insert into "apellidoVisitante" values ('cedula', 'V-12.345.678', 'Perez'), ('cedula', 'V-12.345.678', 'Gonzalez');
    end if;

    if not exists (select 1 from visitante where "tipoDocumento" = 'pasaporte' and "numeroDocumento" = 'P-98765432') then
        insert into usuario (contrasena) values (crypt('Clave123*', gen_salt('bf'))) returning "idUsuario" into v_uid;
        insert into visitante values ('pasaporte', 'P-98765432', 'Colombia', 'Espanol', '+57 300 1112233', 'A+', v_uid);
        insert into "nombreVisitante" values ('pasaporte', 'P-98765432', 'Carlos');
        insert into "apellidoVisitante" values ('pasaporte', 'P-98765432', 'Restrepo');
    end if;

    if not exists (select 1 from visitante where "tipoDocumento" = 'cedula' and "numeroDocumento" = 'V-24.889.110') then
        insert into usuario (contrasena) values (crypt('Clave123*', gen_salt('bf'))) returning "idUsuario" into v_uid;
        insert into visitante values ('cedula', 'V-24.889.110', 'Venezuela', 'Espanol', '+58 412 9988776', 'B+', v_uid);
        insert into "nombreVisitante" values ('cedula', 'V-24.889.110', 'Valeria');
        insert into "apellidoVisitante" values ('cedula', 'V-24.889.110', 'Mendoza');
    end if;

    if not exists (select 1 from visitante where "tipoDocumento" = 'pasaporte' and "numeroDocumento" = 'US-44556677') then
        insert into usuario (contrasena) values (crypt('Clave123*', gen_salt('bf'))) returning "idUsuario" into v_uid;
        insert into visitante values ('pasaporte', 'US-44556677', 'Estados Unidos', 'Ingles', '+1 305 4449900', 'O-', v_uid);
        insert into "nombreVisitante" values ('pasaporte', 'US-44556677', 'David');
        insert into "apellidoVisitante" values ('pasaporte', 'US-44556677', 'Miller');
    end if;

    if not exists (select 1 from guia where rtn = 'RTN-1001' and "codigoLicencia" = 'LIC-CCS-01') then
        insert into usuario (contrasena) values (crypt('Clave123*', gen_salt('bf'))) returning "idUsuario" into v_uid;
        insert into guia values ('RTN-1001', 'LIC-CCS-01', 'Luis Marcano', 'MINTUR-2020-884', 8, 25.00, 'Distrito Capital y Miranda', v_uid);
        insert into "especialidadGuia" values ('RTN-1001', 'LIC-CCS-01', 'Historia Colonial'), ('RTN-1001', 'LIC-CCS-01', 'Arquitectura');
        insert into "idiomaGuia" values ('RTN-1001', 'LIC-CCS-01', 'Espanol'), ('RTN-1001', 'LIC-CCS-01', 'Ingles');
    end if;

    if not exists (select 1 from guia where rtn = 'RTN-2002' and "codigoLicencia" = 'LIC-MER-02') then
        insert into usuario (contrasena) values (crypt('Clave123*', gen_salt('bf'))) returning "idUsuario" into v_uid;
        insert into guia values ('RTN-2002', 'LIC-MER-02', 'Ana Rivas', 'MINTUR-2022-412', 5, 30.00, 'Merida y Andes', v_uid);
        insert into "especialidadGuia" values ('RTN-2002', 'LIC-MER-02', 'Ecoturismo y Montana');
        insert into "idiomaGuia" values ('RTN-2002', 'LIC-MER-02', 'Espanol'), ('RTN-2002', 'LIC-MER-02', 'Italiano');
    end if;

    if not exists (select 1 from guia where rtn = 'RTN-3003' and "codigoLicencia" = 'LIC-FAL-03') then
        insert into usuario (contrasena) values (crypt('Clave123*', gen_salt('bf'))) returning "idUsuario" into v_uid;
        insert into guia values ('RTN-3003', 'LIC-FAL-03', 'Roberto Chirinos', 'MINTUR-2019-301', 10, 28.00, 'Falcon y Occidente', v_uid);
        insert into "especialidadGuia" values ('RTN-3003', 'LIC-FAL-03', 'Patrimonio UNESCO');
        insert into "idiomaGuia" values ('RTN-3003', 'LIC-FAL-03', 'Espanol'), ('RTN-3003', 'LIC-FAL-03', 'Portugues');
    end if;

    if not exists (select 1 from guia where rtn = 'RTN-4004' and "codigoLicencia" = 'LIC-BOL-04') then
        insert into usuario (contrasena) values (crypt('Clave123*', gen_salt('bf'))) returning "idUsuario" into v_uid;
        insert into guia values ('RTN-4004', 'LIC-BOL-04', 'Elena Paredes', 'MINTUR-2021-775', 6, 35.00, 'Bolivar y Guayana', v_uid);
        insert into "especialidadGuia" values ('RTN-4004', 'LIC-BOL-04', 'Turismo de Aventura');
        insert into "idiomaGuia" values ('RTN-4004', 'LIC-BOL-04', 'Espanol'), ('RTN-4004', 'LIC-BOL-04', 'Ingles');
    end if;

    if not exists (select 1 from comercio where rif = 'J-30123456-1') then
        insert into usuario (contrasena) values (crypt('Clave123*', gen_salt('bf'))) returning "idUsuario" into v_uid;
        insert into comercio values ('J-30123456-1', 'Cafe del Casco Historico C.A.', 'Restaurante', 60, 'MS-2026-001', '0102-0001-00-0000123456',
                                     10.505800, -66.913500, 900, 0, v_uid);
    end if;

    if not exists (select 1 from comercio where rif = 'J-40987654-2') then
        insert into usuario (contrasena) values (crypt('Clave123*', gen_salt('bf'))) returning "idUsuario" into v_uid;
        insert into comercio values ('J-40987654-2', 'Posada Los Medanos C.A.', 'Posada', 40, 'MS-2026-089', '0134-0002-00-0000654321',
                                     11.408000, -69.676000, 20, 0, v_uid);
    end if;

    if not exists (select 1 from comercio where rif = 'J-50112233-3') then
        insert into usuario (contrasena) values (crypt('Clave123*', gen_salt('bf'))) returning "idUsuario" into v_uid;
        insert into comercio values ('J-50112233-3', 'Heladeria La Sierra Merida C.A.', 'Cafeteria', 45, 'MS-2026-144', '0108-0003-00-0000998877',
                                     8.597900, -71.145000, 1630, 0, v_uid);
    end if;
end $$;

-- RUTAS (FIJAS Y DINAMICAS) Y ETAPAS
select sp_crear_ruta_completa(
    'Distrito Capital', 'Libertador', 'Caracas Colonial',
    180, time '08:30', 'baja', 'fija', null, null,
    '[
        {"numeroSecuencia": 1, "nombreEstadoHito": "Distrito Capital", "nombreMunicipioHito": "Libertador", "nombreParroquia": "Catedral", "nombreHito": "Plaza Bolivar de Caracas"},
        {"numeroSecuencia": 2, "modoTransporte": "a pie", "tiempoDesdeAnterior": 5, "nombreEstadoHito": "Distrito Capital", "nombreMunicipioHito": "Libertador", "nombreParroquia": "Catedral", "nombreHito": "Catedral de Caracas", "codigoVia": "VIA-CCS-01"},
        {"numeroSecuencia": 3, "modoTransporte": "a pie", "tiempoDesdeAnterior": 8, "nombreEstadoHito": "Distrito Capital", "nombreMunicipioHito": "Libertador", "nombreParroquia": "Catedral", "nombreHito": "Casa Natal del Libertador", "codigoVia": "VIA-CCS-02"},
        {"numeroSecuencia": 4, "modoTransporte": "a pie", "tiempoDesdeAnterior": 6, "codigoOficial": "PAR-CCS-01", "codigoVia": "VIA-CCS-02"},
        {"numeroSecuencia": 5, "modoTransporte": "transporte publico", "tiempoDesdeAnterior": 15, "nombreEstadoHito": "Distrito Capital", "nombreMunicipioHito": "Libertador", "nombreParroquia": "Altagracia", "nombreHito": "Panteon Nacional", "codigoVia": "VIA-CCS-03"}
    ]'::jsonb,
    array['Historico', 'Arquitectonico']
);

select sp_crear_ruta_completa(
    'Merida', 'Libertador', 'Cumbre y Catedral de Merida',
    240, time '08:00', 'media', 'fija', null, null,
    '[
        {"numeroSecuencia": 1, "nombreEstadoHito": "Merida", "nombreMunicipioHito": "Libertador", "nombreParroquia": "El Sagrario", "nombreHito": "Plaza Bolivar de Merida"},
        {"numeroSecuencia": 2, "modoTransporte": "a pie", "tiempoDesdeAnterior": 4, "nombreEstadoHito": "Merida", "nombreMunicipioHito": "Libertador", "nombreParroquia": "El Sagrario", "nombreHito": "Catedral Basilica de Merida", "codigoVia": "VIA-MER-01"},
        {"numeroSecuencia": 3, "modoTransporte": "a pie", "tiempoDesdeAnterior": 6, "codigoOficial": "PAR-MER-01", "codigoVia": "VIA-MER-01"},
        {"numeroSecuencia": 4, "modoTransporte": "transporte publico", "tiempoDesdeAnterior": 20, "nombreEstadoHito": "Merida", "nombreMunicipioHito": "Libertador", "nombreParroquia": "Milla", "nombreHito": "Teleferico Mukumbari", "codigoVia": "VIA-MER-01"}
    ]'::jsonb,
    array['Natural', 'Religioso']
);

select sp_crear_ruta_completa(
    'Falcon', 'Miranda', 'Coro Patrimonial y Medanos',
    210, time '07:30', 'media', 'fija', null, null,
    '[
        {"numeroSecuencia": 1, "nombreEstadoHito": "Falcon", "nombreMunicipioHito": "Miranda", "nombreParroquia": "Santa Ana", "nombreHito": "Casco Historico de Coro"},
        {"numeroSecuencia": 2, "modoTransporte": "transporte publico", "tiempoDesdeAnterior": 18, "nombreEstadoHito": "Falcon", "nombreMunicipioHito": "Miranda", "nombreParroquia": "Santa Ana", "nombreHito": "Medanos de Coro", "codigoVia": "VIA-FAL-01"}
    ]'::jsonb,
    array['Historico', 'Natural']
);

select sp_crear_ruta_completa(
    'Bolivar', 'Gran Sabana', 'Aventura en la Gran Sabana',
    300, time '07:00', 'alta', 'fija', null, null,
    '[
        {"numeroSecuencia": 1, "nombreEstadoHito": "Bolivar", "nombreMunicipioHito": "Gran Sabana", "nombreParroquia": "Santa Elena de Uairen", "nombreHito": "Salto Kama"},
        {"numeroSecuencia": 2, "modoTransporte": "vehiculo particular", "tiempoDesdeAnterior": 35, "nombreEstadoHito": "Bolivar", "nombreMunicipioHito": "Gran Sabana", "nombreParroquia": "Santa Elena de Uairen", "nombreHito": "Quebrada de Jaspe", "codigoVia": "VIA-BOL-01"}
    ]'::jsonb,
    array['Natural']
);

select sp_crear_ruta_completa(
    'Nueva Esparta', 'Maneiro', 'Fortaleza de Pampatar',
    150, time '09:00', 'baja', 'fija', null, null,
    '[
        {"numeroSecuencia": 1, "nombreEstadoHito": "Nueva Esparta", "nombreMunicipioHito": "Maneiro", "nombreParroquia": "Pampatar", "nombreHito": "Castillo San Carlos de Borromeo"},
        {"numeroSecuencia": 2, "modoTransporte": "a pie", "tiempoDesdeAnterior": 15, "nombreEstadoHito": "Nueva Esparta", "nombreMunicipioHito": "Maneiro", "nombreParroquia": "Pampatar", "nombreHito": "Faro de Punta Ballena", "codigoVia": "VIA-NUE-01"}
    ]'::jsonb,
    array['Historico', 'Arquitectonico']
);

select sp_crear_ruta_completa(
    'Distrito Capital', 'Libertador', 'Ruta Personalizada de Maria',
    120, time '09:30', 'baja', 'dinamica', 'cedula', 'V-12.345.678',
    '[
        {"numeroSecuencia": 1, "nombreEstadoHito": "Distrito Capital", "nombreMunicipioHito": "Libertador", "nombreParroquia": "Catedral", "nombreHito": "Casa Natal del Libertador"},
        {"numeroSecuencia": 2, "modoTransporte": "a pie", "tiempoDesdeAnterior": 25, "nombreEstadoHito": "Distrito Capital", "nombreMunicipioHito": "Libertador", "nombreParroquia": "23 de Enero", "nombreHito": "Cuartel de la Montana", "codigoVia": "VIA-CCS-02"}
    ]'::jsonb,
    array['Museo', 'Historico'],
    array['a pie', 'transporte publico']
);

select sp_crear_ruta_completa(
    'Distrito Capital', 'Libertador', 'Circuito Plaza y Panteon',
    95, time '10:00', 'baja', 'dinamica', 'pasaporte', 'P-98765432',
    '[
        {"numeroSecuencia": 1, "nombreEstadoHito": "Distrito Capital", "nombreMunicipioHito": "Libertador", "nombreParroquia": "Catedral", "nombreHito": "Plaza Bolivar de Caracas"},
        {"numeroSecuencia": 2, "modoTransporte": "a pie", "tiempoDesdeAnterior": 18, "nombreEstadoHito": "Distrito Capital", "nombreMunicipioHito": "Libertador", "nombreParroquia": "Altagracia", "nombreHito": "Panteon Nacional", "codigoVia": "VIA-CCS-03"}
    ]'::jsonb,
    array['Plaza publica', 'Historico'],
    array['a pie']
);

insert into "guiaRuta" values
('RTN-1001', 'LIC-CCS-01', 'Distrito Capital', 'Libertador', 'Caracas Colonial'),
('RTN-2002', 'LIC-MER-02', 'Merida', 'Libertador', 'Cumbre y Catedral de Merida'),
('RTN-3003', 'LIC-FAL-03', 'Falcon', 'Miranda', 'Coro Patrimonial y Medanos'),
('RTN-4004', 'LIC-BOL-04', 'Bolivar', 'Gran Sabana', 'Aventura en la Gran Sabana');

-- RECORRIDOS, VISITAS A HITOS Y EVALUACIONES VERIFICADAS
insert into recorrido ("fechaRealizacion", "estadoRecorrido", "tipoDocumento", "numeroDocumento",
                       "nombreEstadoRuta", "nombreMunicipioRuta", "nombreRuta") values
('2026-11-10', 'completado', 'cedula', 'V-12.345.678', 'Distrito Capital', 'Libertador', 'Caracas Colonial'),
('2026-11-12', 'completado', 'pasaporte', 'P-98765432', 'Distrito Capital', 'Libertador', 'Caracas Colonial'),
('2026-11-15', 'completado', 'cedula', 'V-24.889.110', 'Distrito Capital', 'Libertador', 'Caracas Colonial'),
('2026-11-18', 'completado', 'pasaporte', 'P-98765432', 'Merida', 'Libertador', 'Cumbre y Catedral de Merida'),
('2026-11-20', 'completado', 'pasaporte', 'US-44556677', 'Merida', 'Libertador', 'Cumbre y Catedral de Merida'),
('2026-11-22', 'completado', 'cedula', 'V-24.889.110', 'Falcon', 'Miranda', 'Coro Patrimonial y Medanos'),
('2026-11-28', 'enCurso', 'cedula', 'V-12.345.678', 'Distrito Capital', 'Libertador', 'Ruta Personalizada de Maria');

insert into "visitaHito" values
('cedula', 'V-12.345.678', '2026-11-10 10:15:00', 'Distrito Capital', 'Libertador', 'Catedral', 'Casa Natal del Libertador'),
('pasaporte', 'P-98765432', '2026-11-18 11:00:00', 'Merida', 'Libertador', 'Milla', 'Teleferico Mukumbari'),
('cedula', 'V-24.889.110', '2026-11-22 09:45:00', 'Falcon', 'Miranda', 'Santa Ana', 'Medanos de Coro'),
('pasaporte', 'US-44556677', '2026-11-25 14:20:00', 'Nueva Esparta', 'Maneiro', 'Pampatar', 'Castillo San Carlos de Borromeo');

insert into evaluacion (calificacion, "indiceSeguridad", "fechaEmision", opinion, "verificacionRecorrido",
                        "tipoDocumento", "numeroDocumento",
                        "nombreEstadoHito", "nombreMunicipioHito", "nombreParroquia", "nombreHito",
                        "nombreEstadoRuta", "nombreMunicipioRuta", "nombreRuta") values
(5, 5, '2026-11-11', 'Excelente recorrido historico por el centro de Caracas y guia muy preparado.', true,
 'cedula', 'V-12.345.678', null, null, null, null,
 'Distrito Capital', 'Libertador', 'Caracas Colonial'),
(5, 4, '2026-11-13', 'Muy buena organizacion de tiempos entre la Plaza Bolivar y el Panteon.', true,
 'pasaporte', 'P-98765432', null, null, null, null,
 'Distrito Capital', 'Libertador', 'Caracas Colonial'),
(4, 5, '2026-11-16', 'Recorrido fluido y seguro, ideal para conocer el casco central.', true,
 'cedula', 'V-24.889.110', null, null, null, null,
 'Distrito Capital', 'Libertador', 'Caracas Colonial'),
(5, 5, '2026-11-19', 'Espectacular experiencia en Merida, puntualidad impecable.', true,
 'pasaporte', 'P-98765432', null, null, null, null,
 'Merida', 'Libertador', 'Cumbre y Catedral de Merida'),
(4, 5, '2026-11-21', 'Amazing views and very safe logistics throughout the whole tour.', true,
 'pasaporte', 'US-44556677', null, null, null, null,
 'Merida', 'Libertador', 'Cumbre y Catedral de Merida'),
(4, 4, '2026-11-23', 'Excelente contraste entre la arquitectura colonial de Coro y los medanos.', true,
 'cedula', 'V-24.889.110', null, null, null, null,
 'Falcon', 'Miranda', 'Coro Patrimonial y Medanos'),
(5, 5, '2026-11-10', 'La Casa Natal esta impecablemente conservada y los guias explican cada sala.', true,
 'cedula', 'V-12.345.678', 'Distrito Capital', 'Libertador', 'Catedral', 'Casa Natal del Libertador',
 null, null, null),
(5, 5, '2026-11-18', 'Subir hasta Pico Espejo en el teleferico es una experiencia inolvidable.', true,
 'pasaporte', 'P-98765432', 'Merida', 'Libertador', 'Milla', 'Teleferico Mukumbari',
 null, null, null),
(4, 5, '2026-11-25', 'Muy bien cuidado el castillo y excelente vista de la bahia de Pampatar.', true,
 'pasaporte', 'US-44556677', 'Nueva Esparta', 'Maneiro', 'Pampatar', 'Castillo San Carlos de Borromeo',
 null, null, null);

-- SERVICIOS, EXPERIENCIAS PROMOCIONALES VIGENTES Y CREDENCIALES DIGITALES
insert into servicio values
('J-30123456-1', 'Almuerzo Mantuanos', 'Gastronomico', 18.00),
('J-30123456-1', 'Degustacion de Cafe Venezolano', 'Gastronomico', 8.50),
('J-40987654-2', 'Noche Colonial en Coro', 'Alojamiento', 55.00),
('J-40987654-2', 'Traslado 4x4 a los Medanos', 'Transporte', 22.00),
('J-50112233-3', 'Copa de Helado Artesanal Andino', 'Gastronomico', 6.50),
('J-50112233-3', 'Desayuno Criollo Merideno', 'Gastronomico', 12.00);

insert into experiencia values
('Caracas Historica y Gastronomica', '2026-11-20',
 'Recorrido guiado por el casco historico con almuerzo tradicional incluido.',
 40.00, 15, 20.00, '2027-02-28', 'CCS20',
 'J-30123456-1', 'RTN-1001', 'LIC-CCS-01',
 'Distrito Capital', 'Libertador', 'Caracas Colonial'),
('Escapada Patrimonial en Coro', '2026-11-22',
 'Visita guiada al casco historico, paseo en 4x4 por los medanos y alojamiento.',
 85.00, 12, 15.00, '2027-02-28', 'CORO15',
 'J-40987654-2', 'RTN-3003', 'LIC-FAL-03',
 'Falcon', 'Miranda', 'Coro Patrimonial y Medanos'),
('Ruta Dulce de los Andes', '2026-11-25',
 'Caminata cultural por el centro de Merida con degustacion de helados artesanales.',
 32.00, 20, 10.00, '2027-02-28', 'MERIDA10',
 'J-50112233-3', 'RTN-2002', 'LIC-MER-02',
 'Merida', 'Libertador', 'Cumbre y Catedral de Merida');

insert into "experienciaHito" values
('Caracas Historica y Gastronomica', '2026-11-20', 'Distrito Capital', 'Libertador', 'Catedral', 'Casa Natal del Libertador'),
('Caracas Historica y Gastronomica', '2026-11-20', 'Distrito Capital', 'Libertador', 'Altagracia', 'Panteon Nacional'),
('Escapada Patrimonial en Coro', '2026-11-22', 'Falcon', 'Miranda', 'Santa Ana', 'Medanos de Coro'),
('Ruta Dulce de los Andes', '2026-11-25', 'Merida', 'Libertador', 'Milla', 'Teleferico Mukumbari');

insert into "experienciaServicio" values
('Caracas Historica y Gastronomica', '2026-11-20', 'J-30123456-1', 'Almuerzo Mantuanos'),
('Caracas Historica y Gastronomica', '2026-11-20', 'J-30123456-1', 'Degustacion de Cafe Venezolano'),
('Escapada Patrimonial en Coro', '2026-11-22', 'J-40987654-2', 'Traslado 4x4 a los Medanos'),
('Ruta Dulce de los Andes', '2026-11-25', 'J-50112233-3', 'Copa de Helado Artesanal Andino');

insert into credencial values
-- Credencial emitida para HOY con horario amplio para probar canje en vivo
('RV-HOY1-9A2B', (current_timestamp at time zone 'America/Caracas')::date, time '10:00', 18.00, 2, 'emitido', time '00:00', time '23:59', null,
 'cedula', 'V-12.345.678',
 null, null, null, null,
 'J-30123456-1', 'Almuerzo Mantuanos', null),
-- Credenciales emitidas programadas
('RV-8F3K-2Q9X', '2026-12-15', time '10:00', 10.00, 2, 'emitido', time '09:00', time '16:00', null,
 'cedula', 'V-12.345.678',
 'Distrito Capital', 'Libertador', 'Catedral', 'Casa Natal del Libertador',
 null, null, null),
('RV-9T2L-5H8M', '2026-12-16', time '13:00', 17.00, 2, 'emitido', time '12:00', time '17:00', null,
 'pasaporte', 'P-98765432',
 null, null, null, null,
 'J-30123456-1', 'Degustacion de Cafe Venezolano', null),
-- Credenciales ya canjeadas, cancelada y vencida
('RV-4M9P-7W1Z', '2026-11-15', time '12:30', 36.00, 2, 'canjeado', time '11:00', time '15:00', '2026-11-15 12:35:00',
 'cedula', 'V-12.345.678',
 null, null, null, null,
 'J-30123456-1', 'Almuerzo Mantuanos',
 (select "idUsuario" from comercio where rif = 'J-30123456-1')),
('RV-7C4B-1N6V', '2026-11-18', time '10:30', 25.00, 1, 'canjeado', time '09:00', time '14:00', '2026-11-18 10:42:00',
 'pasaporte', 'P-98765432',
 'Merida', 'Libertador', 'Milla', 'Teleferico Mukumbari',
 null, null,
 (select "idUsuario" from guia where rtn = 'RTN-2002' and "codigoLicencia" = 'LIC-MER-02')),
('RV-2D5R-8J3K', '2026-11-24', time '11:00', 22.00, 1, 'cancelado', time '09:00', time '13:00', null,
 'cedula', 'V-24.889.110',
 null, null, null, null,
 'J-40987654-2', 'Traslado 4x4 a los Medanos', null),
('RV-6P1X-4Z9Q', '2026-11-01', time '15:00', 13.00, 2, 'vencido', time '14:00', time '18:00', null,
 'pasaporte', 'US-44556677',
 null, null, null, null,
 'J-50112233-3', 'Copa de Helado Artesanal Andino', null);

commit;
