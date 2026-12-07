-- Proyecto RutasVenezuela - Bloque 1
-- Iliany Rodriguez
-- Datos de prueba iniciales del bloque 1 (5 estados y 18 hitos)
-- No borra nada: si un dato ya existe se deja como esta (on conflict do nothing)
-- Se carga todo en una sola transaccion por los triggers de RR-15, RR-16, RR-19 y RR-20

begin;


-- estados
insert into estado values
    ('Distrito Capital'),
    ('Miranda'),
    ('Merida'),
    ('Falcon'),
    ('Zulia')
on conflict do nothing;


-- municipios
insert into municipio values
    ('Distrito Capital', 'Libertador'),
    ('Miranda', 'Chacao'),
    ('Miranda', 'Sucre'),
    ('Merida', 'Libertador'),
    ('Merida', 'Rangel'),
    ('Merida', 'Sucre'),
    ('Falcon', 'Miranda'),
    ('Zulia', 'Maracaibo')
on conflict do nothing;


-- parroquias
insert into parroquia values
    ('Distrito Capital', 'Libertador', 'Catedral'),
    ('Distrito Capital', 'Libertador', 'Altagracia'),
    ('Distrito Capital', 'Libertador', '23 de Enero'),
    ('Distrito Capital', 'Libertador', 'San Juan'),
    ('Distrito Capital', 'Libertador', 'La Pastora'),
    ('Miranda', 'Chacao', 'Chacao'),
    ('Miranda', 'Sucre', 'Petare'),
    ('Miranda', 'Sucre', 'Leoncio Martinez'),
    ('Merida', 'Libertador', 'El Sagrario'),
    ('Merida', 'Libertador', 'Milla'),
    ('Merida', 'Rangel', 'Mucuchies'),
    ('Merida', 'Sucre', 'Lagunillas'),
    ('Falcon', 'Miranda', 'Santa Ana'),
    ('Falcon', 'Miranda', 'San Antonio'),
    ('Zulia', 'Maracaibo', 'Bolivar'),
    ('Zulia', 'Maracaibo', 'Chiquinquira')
on conflict do nothing;


-- categorias
insert into categoria values
    ('Historico', 'Lugares asociados a hechos o personajes de la historia de Venezuela'),
    ('Religioso', 'Iglesias, catedrales y lugares de devocion'),
    ('Natural', 'Parques, paisajes y espacios naturales'),
    ('Museo', 'Espacios con exposiciones permanentes o temporales'),
    ('Arquitectonico', 'Edificaciones de valor arquitectonico'),
    ('Plaza publica', 'Plazas y espacios abiertos de encuentro'),
    ('Patrimonio de la Humanidad', 'Lugares reconocidos por la UNESCO'),
    ('Artes escenicas', 'Teatros y espacios para espectaculos')
on conflict do nothing;


-- hitos
insert into hito values
    ('Distrito Capital', 'Libertador', 'Catedral', 'Plaza Bolivar de Caracas', 'disponible', 'bueno', true, 10.506100, -66.914600, 900, 0),
    ('Distrito Capital', 'Libertador', 'Catedral', 'Catedral de Caracas', 'disponible', 'bueno', false, 10.506200, -66.913900, 900, 30),
    ('Distrito Capital', 'Libertador', 'Catedral', 'Casa Natal del Libertador', 'disponible', 'bueno', false, 10.505300, -66.913200, 900, 8),
    ('Distrito Capital', 'Libertador', 'Catedral', 'Palacio Federal Legislativo', 'disponible', 'bueno', false, 10.505400, -66.915700, 900, 20),
    ('Distrito Capital', 'Libertador', 'Altagracia', 'Panteon Nacional', 'disponible', 'bueno', false, 10.514400, -66.911500, 930, 25),
    ('Distrito Capital', 'Libertador', '23 de Enero', 'Cuartel de la Montana', 'disponible', 'regular', false, 10.508400, -66.926200, 950, 12),
    ('Miranda', 'Chacao', 'Chacao', 'Plaza Francia de Altamira', 'disponible', 'bueno', true, 10.496100, -66.849100, 890, 30),
    ('Miranda', 'Sucre', 'Petare', 'Plaza Sucre de Petare', 'disponible', 'regular', true, 10.477000, -66.808700, 830, 0),
    ('Merida', 'Libertador', 'El Sagrario', 'Plaza Bolivar de Merida', 'disponible', 'bueno', true, 8.598100, -71.145200, 1630, 0),
    ('Merida', 'Libertador', 'El Sagrario', 'Catedral Basilica de Merida', 'disponible', 'bueno', false, 8.597600, -71.144900, 1630, 35),
    ('Merida', 'Libertador', 'Milla', 'Teleferico Mukumbari', 'disponible', 'bueno', false, 8.589900, -71.152300, 1577, 0),
    ('Merida', 'Rangel', 'Mucuchies', 'Plaza Bolivar de Mucuchies', 'disponible', 'bueno', true, 8.749000, -70.917000, 2983, 0),
    ('Falcon', 'Miranda', 'Santa Ana', 'Catedral de Coro', 'disponible', 'regular', false, 11.407800, -69.676400, 20, 15),
    ('Falcon', 'Miranda', 'Santa Ana', 'Casa de las Ventanas de Hierro', 'enRestauracion', 'regular', false, 11.408500, -69.675500, 20, 7),
    ('Falcon', 'Miranda', 'San Antonio', 'Parque Nacional Medanos de Coro', 'disponible', 'bueno', true, 11.480000, -69.650000, 10, 0),
    ('Zulia', 'Maracaibo', 'Bolivar', 'Plaza Bolivar de Maracaibo', 'disponible', 'bueno', true, 10.642700, -71.612500, 6, 0),
    ('Zulia', 'Maracaibo', 'Bolivar', 'Teatro Baralt', 'clausuradoTemporalmente', 'regular', false, 10.643000, -71.611900, 6, 18),
    ('Zulia', 'Maracaibo', 'Chiquinquira', 'Basilica de la Chiquinquira', 'disponible', 'bueno', false, 10.638900, -71.613300, 6, 40)
on conflict do nothing;


-- categorias de cada hito (RR-19)
insert into "hitoCategoria" values
    ('Distrito Capital', 'Libertador', 'Catedral', 'Plaza Bolivar de Caracas', 'Plaza publica'),
    ('Distrito Capital', 'Libertador', 'Catedral', 'Plaza Bolivar de Caracas', 'Historico'),
    ('Distrito Capital', 'Libertador', 'Catedral', 'Catedral de Caracas', 'Religioso'),
    ('Distrito Capital', 'Libertador', 'Catedral', 'Catedral de Caracas', 'Arquitectonico'),
    ('Distrito Capital', 'Libertador', 'Catedral', 'Casa Natal del Libertador', 'Historico'),
    ('Distrito Capital', 'Libertador', 'Catedral', 'Casa Natal del Libertador', 'Museo'),
    ('Distrito Capital', 'Libertador', 'Catedral', 'Palacio Federal Legislativo', 'Historico'),
    ('Distrito Capital', 'Libertador', 'Catedral', 'Palacio Federal Legislativo', 'Arquitectonico'),
    ('Distrito Capital', 'Libertador', 'Altagracia', 'Panteon Nacional', 'Historico'),
    ('Distrito Capital', 'Libertador', 'Altagracia', 'Panteon Nacional', 'Arquitectonico'),
    ('Distrito Capital', 'Libertador', '23 de Enero', 'Cuartel de la Montana', 'Historico'),
    ('Distrito Capital', 'Libertador', '23 de Enero', 'Cuartel de la Montana', 'Museo'),
    ('Miranda', 'Chacao', 'Chacao', 'Plaza Francia de Altamira', 'Plaza publica'),
    ('Miranda', 'Sucre', 'Petare', 'Plaza Sucre de Petare', 'Plaza publica'),
    ('Miranda', 'Sucre', 'Petare', 'Plaza Sucre de Petare', 'Historico'),
    ('Merida', 'Libertador', 'El Sagrario', 'Plaza Bolivar de Merida', 'Plaza publica'),
    ('Merida', 'Libertador', 'El Sagrario', 'Catedral Basilica de Merida', 'Religioso'),
    ('Merida', 'Libertador', 'El Sagrario', 'Catedral Basilica de Merida', 'Arquitectonico'),
    ('Merida', 'Libertador', 'Milla', 'Teleferico Mukumbari', 'Natural'),
    ('Merida', 'Rangel', 'Mucuchies', 'Plaza Bolivar de Mucuchies', 'Plaza publica'),
    ('Falcon', 'Miranda', 'Santa Ana', 'Catedral de Coro', 'Religioso'),
    ('Falcon', 'Miranda', 'Santa Ana', 'Catedral de Coro', 'Patrimonio de la Humanidad'),
    ('Falcon', 'Miranda', 'Santa Ana', 'Casa de las Ventanas de Hierro', 'Arquitectonico'),
    ('Falcon', 'Miranda', 'Santa Ana', 'Casa de las Ventanas de Hierro', 'Patrimonio de la Humanidad'),
    ('Falcon', 'Miranda', 'San Antonio', 'Parque Nacional Medanos de Coro', 'Natural'),
    ('Zulia', 'Maracaibo', 'Bolivar', 'Plaza Bolivar de Maracaibo', 'Plaza publica'),
    ('Zulia', 'Maracaibo', 'Bolivar', 'Teatro Baralt', 'Artes escenicas'),
    ('Zulia', 'Maracaibo', 'Bolivar', 'Teatro Baralt', 'Arquitectonico'),
    ('Zulia', 'Maracaibo', 'Chiquinquira', 'Basilica de la Chiquinquira', 'Religioso')
on conflict do nothing;


-- horarios de los hitos que no son de libre acceso (RR-20)
insert into "horarioHito"
select "nombreEstado", "nombreMunicipio", "nombreParroquia", "nombreHito", d.dia, time '08:00', time '17:00'
from hito, (values ('lunes'), ('martes'), ('miercoles'), ('jueves'), ('viernes'), ('sabado'), ('domingo')) as d(dia)
where "nombreHito" in ('Catedral de Caracas', 'Catedral Basilica de Merida', 'Catedral de Coro', 'Basilica de la Chiquinquira')
on conflict do nothing;

insert into "horarioHito"
select "nombreEstado", "nombreMunicipio", "nombreParroquia", "nombreHito", d.dia, time '09:00', time '16:00'
from hito, (values ('martes'), ('miercoles'), ('jueves'), ('viernes'), ('sabado'), ('domingo')) as d(dia)
where "nombreHito" in ('Casa Natal del Libertador', 'Panteon Nacional', 'Cuartel de la Montana', 'Casa de las Ventanas de Hierro')
on conflict do nothing;

insert into "horarioHito"
select "nombreEstado", "nombreMunicipio", "nombreParroquia", "nombreHito", d.dia, time '09:00', time '15:00'
from hito, (values ('lunes'), ('martes'), ('miercoles'), ('jueves'), ('viernes')) as d(dia)
where "nombreHito" in ('Palacio Federal Legislativo', 'Teatro Baralt')
on conflict do nothing;

insert into "horarioHito"
select "nombreEstado", "nombreMunicipio", "nombreParroquia", "nombreHito", d.dia, time '08:00', time '15:00'
from hito, (values ('miercoles'), ('jueves'), ('viernes'), ('sabado'), ('domingo')) as d(dia)
where "nombreHito" = 'Teleferico Mukumbari'
on conflict do nothing;


-- actividades culturales
insert into "actividadCultural" values
    ('Distrito Capital', 'Libertador', 'Catedral', 'Plaza Bolivar de Caracas', 'Retreta de la Banda Marcial Caracas', '2026-12-06', '2026-12-06', 'Concierto al aire libre en la plaza'),
    ('Distrito Capital', 'Libertador', 'Catedral', 'Casa Natal del Libertador', 'Exposicion de objetos del Libertador', '2026-12-01', '2027-03-31', 'Muestra de objetos personales y documentos'),
    ('Distrito Capital', 'Libertador', 'Altagracia', 'Panteon Nacional', 'Recorrido guiado nocturno', '2026-12-10', '2026-12-20', 'Recorrido por la historia de los proceres'),
    ('Merida', 'Rangel', 'Mucuchies', 'Plaza Bolivar de Mucuchies', 'Fiestas de San Benito', '2026-12-27', '2026-12-29', 'Celebracion tradicional con los chimbangueles andinos'),
    ('Merida', 'Libertador', 'El Sagrario', 'Plaza Bolivar de Merida', 'Feria del Sol', '2027-02-06', '2027-02-10', 'Feria tradicional de la ciudad de Merida'),
    ('Falcon', 'Miranda', 'Santa Ana', 'Catedral de Coro', 'Paseo por el casco colonial', '2027-01-15', '2027-01-15', 'Recorrido por la zona colonial de Coro'),
    ('Zulia', 'Maracaibo', 'Chiquinquira', 'Basilica de la Chiquinquira', 'Feria de la Chinita', '2026-11-08', '2026-11-19', 'Festividades en honor a la Virgen de Chiquinquira')
on conflict do nothing;


-- puntos de anclaje
insert into "puntoAnclaje" values
    ('Distrito Capital', 'Libertador', 'Catedral', 'Plaza Bolivar de Caracas', 1, 10.506100, -66.914600, 900, 180, 0, 0, 'estatuaBolivarCaracas', 15, 1.000),
    ('Distrito Capital', 'Libertador', 'Catedral', 'Plaza Bolivar de Caracas', 2, 10.505900, -66.914300, 900, 90, 5, 0, 'infoFundacionCaracas', 10, 0.500),
    ('Distrito Capital', 'Libertador', 'Altagracia', 'Panteon Nacional', 1, 10.514400, -66.911500, 930, 0, 10, 0, 'fachadaPanteon', 20, 1.500),
    ('Miranda', 'Chacao', 'Chacao', 'Plaza Francia de Altamira', 1, 10.496100, -66.849100, 890, 0, 15, 0, 'obeliscoAltamira', 25, 2.000),
    ('Falcon', 'Miranda', 'San Antonio', 'Parque Nacional Medanos de Coro', 1, 11.480000, -69.650000, 10, 270, 0, 0, 'dunasMedanos', 50, 3.000)
on conflict do nothing;

commit;
