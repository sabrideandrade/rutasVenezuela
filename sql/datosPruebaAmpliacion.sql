-- Proyecto RutasVenezuela - Bloque 1
-- Iliany Rodriguez
-- Datos de prueba adicionales (ampliacion)
-- No borra nada: si un dato ya existe se deja como esta (on conflict do nothing)
-- Se carga todo en una sola transaccion por los triggers de RR-15, RR-16, RR-19 y RR-20

begin;

-- estados
insert into estado values
    ('Carabobo'),
    ('Lara'),
    ('Anzoategui'),
    ('Bolivar'),
    ('Tachira'),
    ('Nueva Esparta'),
    ('La Guaira'),
    ('Aragua'),
    ('Trujillo'),
    ('Sucre'),
    ('Monagas')
on conflict do nothing;

-- municipios
insert into municipio values
    ('Carabobo', 'Valencia'),
    ('Lara', 'Iribarren'),
    ('Lara', 'Andres Eloy Blanco'),
    ('Anzoategui', 'Simon Bolivar'),
    ('Anzoategui', 'Sotillo'),
    ('Bolivar', 'Heres'),
    ('Bolivar', 'Gran Sabana'),
    ('Tachira', 'San Cristobal'),
    ('Nueva Esparta', 'Arismendi'),
    ('Nueva Esparta', 'Maneiro'),
    ('Nueva Esparta', 'Garcia'),
    ('La Guaira', 'Vargas'),
    ('Aragua', 'Girardot'),
    ('Trujillo', 'Trujillo'),
    ('Sucre', 'Sucre'),
    ('Monagas', 'Caripe'),
    ('Falcon', 'Silva')
on conflict do nothing;

-- parroquias
insert into parroquia values
    ('Distrito Capital', 'Libertador', 'San Pedro'),
    ('Distrito Capital', 'Libertador', 'La Pastora'),
    ('Carabobo', 'Valencia', 'Catedral'),
    ('Carabobo', 'Valencia', 'Miguel Pena'),
    ('Lara', 'Iribarren', 'Catedral'),
    ('Lara', 'Iribarren', 'Concepcion'),
    ('Lara', 'Andres Eloy Blanco', 'Sanare'),
    ('Anzoategui', 'Simon Bolivar', 'El Carmen'),
    ('Anzoategui', 'Sotillo', 'Pozuelos'),
    ('Bolivar', 'Heres', 'Catedral'),
    ('Bolivar', 'Gran Sabana', 'Canaima'),
    ('Tachira', 'San Cristobal', 'San Juan Bautista'),
    ('Nueva Esparta', 'Arismendi', 'La Asuncion'),
    ('Nueva Esparta', 'Maneiro', 'Pampatar'),
    ('Nueva Esparta', 'Garcia', 'Valle del Espiritu Santo'),
    ('La Guaira', 'Vargas', 'La Guaira'),
    ('Aragua', 'Girardot', 'Madre Maria de San Jose'),
    ('Aragua', 'Girardot', 'Choroni'),
    ('Trujillo', 'Trujillo', 'Matriz'),
    ('Trujillo', 'Trujillo', 'Cristobal Mendoza'),
    ('Sucre', 'Sucre', 'Altagracia'),
    ('Monagas', 'Caripe', 'Caripe'),
    ('Falcon', 'Silva', 'Tucacas')
on conflict do nothing;

-- categorias nuevas
insert into categoria values
    ('Fortaleza', 'Fortalezas y castillos de la epoca colonial'),
    ('Monumento', 'Monumentos y esculturas conmemorativas')
on conflict do nothing;

-- hitos
insert into hito values
    ('Distrito Capital', 'Libertador', 'San Pedro', 'Ciudad Universitaria de Caracas', 'disponible', 'bueno', true, 10.490300, -66.891400, 870, 0),
    ('Distrito Capital', 'Libertador', 'La Pastora', 'Iglesia de La Pastora', 'disponible', 'bueno', false, 10.514500, -66.920500, 920, 20),
    ('Carabobo', 'Valencia', 'Catedral', 'Plaza Bolivar de Valencia', 'disponible', 'bueno', true, 10.162700, -68.007700, 480, 0),
    ('Carabobo', 'Valencia', 'Catedral', 'Catedral de Valencia', 'disponible', 'bueno', false, 10.162900, -68.007300, 480, 28),
    ('Carabobo', 'Valencia', 'Catedral', 'Casa de la Estrella', 'disponible', 'regular', false, 10.163000, -68.006100, 480, 9),
    ('Carabobo', 'Valencia', 'Catedral', 'Teatro Municipal de Valencia', 'disponible', 'bueno', false, 10.164800, -68.005400, 480, 22),
    ('Carabobo', 'Valencia', 'Miguel Pena', 'Campo de Carabobo', 'disponible', 'bueno', true, 10.142500, -68.078600, 520, 0),
    ('Lara', 'Iribarren', 'Catedral', 'Plaza Bolivar de Barquisimeto', 'disponible', 'bueno', true, 10.067800, -69.322000, 566, 0),
    ('Lara', 'Iribarren', 'Concepcion', 'Catedral de Barquisimeto', 'disponible', 'bueno', false, 10.065000, -69.320000, 566, 35),
    ('Lara', 'Iribarren', 'Catedral', 'Museo de Barquisimeto', 'disponible', 'regular', false, 10.068500, -69.324500, 566, 10),
    ('Lara', 'Andres Eloy Blanco', 'Sanare', 'Parque Nacional Yacambu', 'disponible', 'bueno', true, 9.700000, -69.650000, 1300, 0),
    ('Anzoategui', 'Simon Bolivar', 'El Carmen', 'Casa Fuerte de Barcelona', 'disponible', 'regular', false, 10.135600, -64.687700, 10, 6),
    ('Anzoategui', 'Simon Bolivar', 'El Carmen', 'Catedral de Barcelona', 'disponible', 'bueno', false, 10.135500, -64.688500, 12, 20),
    ('Anzoategui', 'Sotillo', 'Pozuelos', 'Parque Nacional Mochima', 'disponible', 'bueno', true, 10.350000, -64.350000, 5, 0),
    ('Bolivar', 'Heres', 'Catedral', 'Casa del Congreso de Angostura', 'disponible', 'bueno', false, 8.129300, -63.541000, 50, 8),
    ('Bolivar', 'Heres', 'Catedral', 'Catedral de Ciudad Bolivar', 'disponible', 'bueno', false, 8.129000, -63.540500, 50, 25),
    ('Bolivar', 'Gran Sabana', 'Canaima', 'Parque Nacional Canaima', 'disponible', 'bueno', false, 6.235800, -62.845600, 450, 0),
    ('Bolivar', 'Gran Sabana', 'Canaima', 'Salto Angel', 'disponible', 'bueno', true, 5.967000, -62.536200, 1000, 979),
    ('Tachira', 'San Cristobal', 'San Juan Bautista', 'Plaza Bolivar de San Cristobal', 'disponible', 'bueno', true, 7.766900, -72.225000, 830, 0),
    ('Tachira', 'San Cristobal', 'San Juan Bautista', 'Catedral de San Cristobal', 'disponible', 'bueno', false, 7.766500, -72.224500, 830, 25),
    ('Nueva Esparta', 'Arismendi', 'La Asuncion', 'Castillo de Santa Rosa', 'disponible', 'regular', false, 11.034000, -63.862000, 40, 12),
    ('Nueva Esparta', 'Maneiro', 'Pampatar', 'Castillo San Carlos de Borromeo', 'disponible', 'bueno', false, 10.995800, -63.796900, 5, 10),
    ('Nueva Esparta', 'Garcia', 'Valle del Espiritu Santo', 'Santuario de la Virgen del Valle', 'disponible', 'bueno', false, 10.965000, -63.890000, 30, 25),
    ('La Guaira', 'Vargas', 'La Guaira', 'Casa Guipuzcoana', 'disponible', 'regular', false, 10.601300, -66.932200, 5, 8),
    ('Aragua', 'Girardot', 'Madre Maria de San Jose', 'Plaza Bolivar de Maracay', 'disponible', 'bueno', true, 10.246900, -67.595800, 445, 0),
    ('Aragua', 'Girardot', 'Madre Maria de San Jose', 'Catedral de Maracay', 'disponible', 'bueno', false, 10.247100, -67.595400, 445, 22),
    ('Aragua', 'Girardot', 'Choroni', 'Parque Nacional Henri Pittier', 'disponible', 'bueno', true, 10.483300, -67.600000, 50, 0),
    ('Trujillo', 'Trujillo', 'Matriz', 'Plaza Bolivar de Trujillo', 'disponible', 'bueno', true, 9.368800, -70.435000, 800, 0),
    ('Trujillo', 'Trujillo', 'Matriz', 'Catedral de Trujillo', 'disponible', 'bueno', false, 9.368900, -70.434500, 800, 20),
    ('Trujillo', 'Trujillo', 'Cristobal Mendoza', 'Monumento a la Virgen de la Paz', 'disponible', 'bueno', true, 9.390000, -70.430000, 1700, 46.7),
    ('Sucre', 'Sucre', 'Altagracia', 'Castillo de San Antonio de la Eminencia', 'disponible', 'bueno', false, 10.456100, -64.171700, 40, 8),
    ('Sucre', 'Sucre', 'Altagracia', 'Castillo de Santa Maria de la Cabeza', 'disponible', 'regular', false, 10.451000, -64.178000, 30, 6),
    ('Monagas', 'Caripe', 'Caripe', 'Cueva del Guacharo', 'disponible', 'bueno', false, 10.170000, -63.550000, 1100, 0),
    ('Falcon', 'Silva', 'Tucacas', 'Parque Nacional Morrocoy', 'disponible', 'bueno', true, 10.880000, -68.250000, 2, 0),
    ('Falcon', 'Miranda', 'Santa Ana', 'Museo de Arte de Coro', 'disponible', 'bueno', false, 11.407000, -69.675000, 20, 8),
    ('Merida', 'Libertador', 'Milla', 'Parque Los Chorros de Milla', 'disponible', 'bueno', true, 8.620000, -71.150000, 1650, 0),
    ('Merida', 'Rangel', 'Mucuchies', 'Capilla de San Rafael de Mucuchies', 'disponible', 'bueno', true, 8.770000, -70.900000, 3100, 8),
    ('Merida', 'Sucre', 'Lagunillas', 'Laguna de Urao', 'disponible', 'regular', true, 8.450000, -71.400000, 1000, 0)
on conflict do nothing;

-- categorias de cada hito (RR-19)
insert into "hitoCategoria" values
    ('Distrito Capital', 'Libertador', 'San Pedro', 'Ciudad Universitaria de Caracas', 'Patrimonio de la Humanidad'),
    ('Distrito Capital', 'Libertador', 'San Pedro', 'Ciudad Universitaria de Caracas', 'Arquitectonico'),
    ('Distrito Capital', 'Libertador', 'La Pastora', 'Iglesia de La Pastora', 'Religioso'),
    ('Carabobo', 'Valencia', 'Catedral', 'Plaza Bolivar de Valencia', 'Plaza publica'),
    ('Carabobo', 'Valencia', 'Catedral', 'Catedral de Valencia', 'Religioso'),
    ('Carabobo', 'Valencia', 'Catedral', 'Catedral de Valencia', 'Arquitectonico'),
    ('Carabobo', 'Valencia', 'Catedral', 'Casa de la Estrella', 'Historico'),
    ('Carabobo', 'Valencia', 'Catedral', 'Casa de la Estrella', 'Museo'),
    ('Carabobo', 'Valencia', 'Catedral', 'Teatro Municipal de Valencia', 'Artes escenicas'),
    ('Carabobo', 'Valencia', 'Catedral', 'Teatro Municipal de Valencia', 'Arquitectonico'),
    ('Carabobo', 'Valencia', 'Miguel Pena', 'Campo de Carabobo', 'Historico'),
    ('Carabobo', 'Valencia', 'Miguel Pena', 'Campo de Carabobo', 'Monumento'),
    ('Lara', 'Iribarren', 'Catedral', 'Plaza Bolivar de Barquisimeto', 'Plaza publica'),
    ('Lara', 'Iribarren', 'Concepcion', 'Catedral de Barquisimeto', 'Religioso'),
    ('Lara', 'Iribarren', 'Concepcion', 'Catedral de Barquisimeto', 'Arquitectonico'),
    ('Lara', 'Iribarren', 'Catedral', 'Museo de Barquisimeto', 'Museo'),
    ('Lara', 'Andres Eloy Blanco', 'Sanare', 'Parque Nacional Yacambu', 'Natural'),
    ('Anzoategui', 'Simon Bolivar', 'El Carmen', 'Casa Fuerte de Barcelona', 'Fortaleza'),
    ('Anzoategui', 'Simon Bolivar', 'El Carmen', 'Casa Fuerte de Barcelona', 'Historico'),
    ('Anzoategui', 'Simon Bolivar', 'El Carmen', 'Catedral de Barcelona', 'Religioso'),
    ('Anzoategui', 'Sotillo', 'Pozuelos', 'Parque Nacional Mochima', 'Natural'),
    ('Bolivar', 'Heres', 'Catedral', 'Casa del Congreso de Angostura', 'Historico'),
    ('Bolivar', 'Heres', 'Catedral', 'Casa del Congreso de Angostura', 'Museo'),
    ('Bolivar', 'Heres', 'Catedral', 'Catedral de Ciudad Bolivar', 'Religioso'),
    ('Bolivar', 'Gran Sabana', 'Canaima', 'Parque Nacional Canaima', 'Natural'),
    ('Bolivar', 'Gran Sabana', 'Canaima', 'Parque Nacional Canaima', 'Patrimonio de la Humanidad'),
    ('Bolivar', 'Gran Sabana', 'Canaima', 'Salto Angel', 'Natural'),
    ('Bolivar', 'Gran Sabana', 'Canaima', 'Salto Angel', 'Patrimonio de la Humanidad'),
    ('Tachira', 'San Cristobal', 'San Juan Bautista', 'Plaza Bolivar de San Cristobal', 'Plaza publica'),
    ('Tachira', 'San Cristobal', 'San Juan Bautista', 'Catedral de San Cristobal', 'Religioso'),
    ('Tachira', 'San Cristobal', 'San Juan Bautista', 'Catedral de San Cristobal', 'Arquitectonico'),
    ('Nueva Esparta', 'Arismendi', 'La Asuncion', 'Castillo de Santa Rosa', 'Fortaleza'),
    ('Nueva Esparta', 'Arismendi', 'La Asuncion', 'Castillo de Santa Rosa', 'Historico'),
    ('Nueva Esparta', 'Maneiro', 'Pampatar', 'Castillo San Carlos de Borromeo', 'Fortaleza'),
    ('Nueva Esparta', 'Maneiro', 'Pampatar', 'Castillo San Carlos de Borromeo', 'Historico'),
    ('Nueva Esparta', 'Garcia', 'Valle del Espiritu Santo', 'Santuario de la Virgen del Valle', 'Religioso'),
    ('La Guaira', 'Vargas', 'La Guaira', 'Casa Guipuzcoana', 'Historico'),
    ('La Guaira', 'Vargas', 'La Guaira', 'Casa Guipuzcoana', 'Arquitectonico'),
    ('Aragua', 'Girardot', 'Madre Maria de San Jose', 'Plaza Bolivar de Maracay', 'Plaza publica'),
    ('Aragua', 'Girardot', 'Madre Maria de San Jose', 'Catedral de Maracay', 'Religioso'),
    ('Aragua', 'Girardot', 'Choroni', 'Parque Nacional Henri Pittier', 'Natural'),
    ('Trujillo', 'Trujillo', 'Matriz', 'Plaza Bolivar de Trujillo', 'Plaza publica'),
    ('Trujillo', 'Trujillo', 'Matriz', 'Catedral de Trujillo', 'Religioso'),
    ('Trujillo', 'Trujillo', 'Cristobal Mendoza', 'Monumento a la Virgen de la Paz', 'Monumento'),
    ('Trujillo', 'Trujillo', 'Cristobal Mendoza', 'Monumento a la Virgen de la Paz', 'Religioso'),
    ('Sucre', 'Sucre', 'Altagracia', 'Castillo de San Antonio de la Eminencia', 'Fortaleza'),
    ('Sucre', 'Sucre', 'Altagracia', 'Castillo de San Antonio de la Eminencia', 'Historico'),
    ('Sucre', 'Sucre', 'Altagracia', 'Castillo de Santa Maria de la Cabeza', 'Fortaleza'),
    ('Monagas', 'Caripe', 'Caripe', 'Cueva del Guacharo', 'Natural'),
    ('Falcon', 'Silva', 'Tucacas', 'Parque Nacional Morrocoy', 'Natural'),
    ('Falcon', 'Miranda', 'Santa Ana', 'Museo de Arte de Coro', 'Museo'),
    ('Merida', 'Libertador', 'Milla', 'Parque Los Chorros de Milla', 'Natural'),
    ('Merida', 'Rangel', 'Mucuchies', 'Capilla de San Rafael de Mucuchies', 'Religioso'),
    ('Merida', 'Rangel', 'Mucuchies', 'Capilla de San Rafael de Mucuchies', 'Arquitectonico'),
    ('Merida', 'Sucre', 'Lagunillas', 'Laguna de Urao', 'Natural')
on conflict do nothing;

-- horarios de los hitos que no son de libre acceso (RR-20)
insert into "horarioHito"
select "nombreEstado", "nombreMunicipio", "nombreParroquia", "nombreHito", d.dia, time '08:00', time '17:00'
from hito, (values ('lunes'), ('martes'), ('miercoles'), ('jueves'), ('viernes'), ('sabado'), ('domingo')) as d(dia)
where "nombreHito" in ('Catedral de Valencia', 'Catedral de Barquisimeto', 'Catedral de Barcelona', 'Catedral de Ciudad Bolivar', 'Catedral de San Cristobal', 'Catedral de Maracay', 'Catedral de Trujillo', 'Santuario de la Virgen del Valle')
on conflict do nothing;

insert into "horarioHito"
select "nombreEstado", "nombreMunicipio", "nombreParroquia", "nombreHito", d.dia, time '09:00', time '16:00'
from hito, (values ('martes'), ('miercoles'), ('jueves'), ('viernes'), ('sabado'), ('domingo')) as d(dia)
where "nombreHito" in ('Casa de la Estrella', 'Museo de Barquisimeto', 'Casa Fuerte de Barcelona', 'Casa del Congreso de Angostura', 'Casa Guipuzcoana', 'Museo de Arte de Coro')
on conflict do nothing;

insert into "horarioHito"
select "nombreEstado", "nombreMunicipio", "nombreParroquia", "nombreHito", d.dia, time '09:00', time '15:00'
from hito, (values ('lunes'), ('martes'), ('miercoles'), ('jueves'), ('viernes')) as d(dia)
where "nombreHito" in ('Teatro Municipal de Valencia')
on conflict do nothing;

insert into "horarioHito"
select "nombreEstado", "nombreMunicipio", "nombreParroquia", "nombreHito", d.dia, time '08:00', time '12:00'
from hito, (values ('lunes'), ('martes'), ('miercoles'), ('jueves'), ('viernes')) as d(dia)
where "nombreHito" in ('Iglesia de La Pastora')
on conflict do nothing;

insert into "horarioHito"
select "nombreEstado", "nombreMunicipio", "nombreParroquia", "nombreHito", d.dia, time '08:00', time '16:00'
from hito, (values ('lunes'), ('martes'), ('miercoles'), ('jueves'), ('viernes'), ('sabado'), ('domingo')) as d(dia)
where "nombreHito" in ('Castillo de Santa Rosa', 'Castillo San Carlos de Borromeo', 'Castillo de San Antonio de la Eminencia', 'Castillo de Santa Maria de la Cabeza', 'Parque Nacional Canaima', 'Cueva del Guacharo')
on conflict do nothing;

-- actividades culturales
insert into "actividadCultural" values
    ('Distrito Capital', 'Libertador', 'San Pedro', 'Ciudad Universitaria de Caracas', 'Concierto en el Aula Magna', '2026-12-18', '2026-12-18', 'Concierto de fin de ano en el Aula Magna'),
    ('Carabobo', 'Valencia', 'Miguel Pena', 'Campo de Carabobo', 'Conmemoracion de la Batalla de Carabobo', '2027-06-24', '2027-06-24', 'Acto civico y militar en el campo de batalla'),
    ('Lara', 'Iribarren', 'Concepcion', 'Catedral de Barquisimeto', 'Procesion de la Divina Pastora', '2027-01-14', '2027-01-14', 'Procesion tradicional hacia la catedral'),
    ('Bolivar', 'Heres', 'Catedral', 'Casa del Congreso de Angostura', 'Aniversario del Congreso de Angostura', '2027-02-15', '2027-02-15', 'Acto conmemorativo en la casa del congreso'),
    ('Nueva Esparta', 'Arismendi', 'La Asuncion', 'Castillo de Santa Rosa', 'Visitas guiadas al castillo', '2026-12-05', '2027-01-31', 'Recorridos guiados por el castillo y sus alrededores'),
    ('Aragua', 'Girardot', 'Madre Maria de San Jose', 'Plaza Bolivar de Maracay', 'Feria de San Jose', '2027-03-14', '2027-03-19', 'Feria tradicional de la ciudad'),
    ('Trujillo', 'Trujillo', 'Cristobal Mendoza', 'Monumento a la Virgen de la Paz', 'Peregrinacion y misa campal', '2026-12-20', '2026-12-21', 'Peregrinacion hasta el monumento'),
    ('Sucre', 'Sucre', 'Altagracia', 'Castillo de San Antonio de la Eminencia', 'Recorrido historico por Cumana', '2026-12-12', '2027-02-28', 'Recorrido por los castillos y el casco historico'),
    ('Falcon', 'Silva', 'Tucacas', 'Parque Nacional Morrocoy', 'Jornada de conservacion de manglares', '2027-02-20', '2027-02-21', 'Limpieza y siembra de manglar con voluntarios'),
    ('Merida', 'Libertador', 'Milla', 'Parque Los Chorros de Milla', 'Jornada de limpieza del parque', '2027-03-06', '2027-03-06', 'Jornada comunitaria de limpieza')
on conflict do nothing;

-- puntos de anclaje
insert into "puntoAnclaje" values
    ('Distrito Capital', 'Libertador', 'San Pedro', 'Ciudad Universitaria de Caracas', 1, 10.490300, -66.891400, 870, 90, 0, 0, 'aulaMagnaUcv', 20, 1.500),
    ('Distrito Capital', 'Libertador', 'San Pedro', 'Ciudad Universitaria de Caracas', 2, 10.491000, -66.890800, 870, 180, 5, 0, 'nubesCalderUcv', 15, 2.000),
    ('Carabobo', 'Valencia', 'Miguel Pena', 'Campo de Carabobo', 1, 10.142500, -68.078600, 520, 0, 0, 0, 'arcoCarabobo', 40, 2.500),
    ('Lara', 'Iribarren', 'Catedral', 'Plaza Bolivar de Barquisimeto', 1, 10.067800, -69.322000, 566, 180, 0, 0, 'estatuaBolivarBarquisimeto', 15, 1.000),
    ('Bolivar', 'Heres', 'Catedral', 'Casa del Congreso de Angostura', 1, 8.129300, -63.541000, 50, 270, 0, 0, 'fachadaCongresoAngostura', 10, 1.000),
    ('Nueva Esparta', 'Arismendi', 'La Asuncion', 'Castillo de Santa Rosa', 1, 11.034000, -63.862000, 40, 0, 10, 0, 'murallaSantaRosa', 25, 1.500),
    ('Nueva Esparta', 'Maneiro', 'Pampatar', 'Castillo San Carlos de Borromeo', 1, 10.995800, -63.796900, 5, 45, 0, 0, 'torreSanCarlos', 25, 1.500),
    ('La Guaira', 'Vargas', 'La Guaira', 'Casa Guipuzcoana', 1, 10.601300, -66.932200, 5, 90, 0, 0, 'fachadaGuipuzcoana', 10, 1.000),
    ('Trujillo', 'Trujillo', 'Cristobal Mendoza', 'Monumento a la Virgen de la Paz', 1, 9.390000, -70.430000, 1700, 0, 15, 0, 'virgenDeLaPaz', 50, 3.000)
on conflict do nothing;

commit;
