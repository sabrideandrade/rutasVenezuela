--  Transporte, Vias e Incidencias: datos de prueba

begin;  -- RR-51 y RR-56 son diferidos: via+tramos y parada+vias van en la misma transaccion

-- ---------------------------------------------------------------------
-- vias
-- ---------------------------------------------------------------------
insert into via ("codigoVia", "nombreVia", "tipoVia", "condicionTerreno", desnivel, "estadoVia") values
-- Caracas
('V-CCS-001', 'Avenida Urdaneta', 'avenida', 'asfalto', 15, 'habilitada'),
('V-CCS-002', 'Avenida Bolívar', 'avenida', 'asfalto', 8, 'habilitada'),
('V-CCS-003', 'Bulevar de Sabana Grande', 'bulevar', 'adoquinado peatonal', 5, 'habilitada'),
('V-CCS-004', 'Avenida Francisco de Miranda', 'avenida', 'asfalto', 20, 'habilitada'),
('V-CCS-005', 'Avenida Universidad', 'avenida', 'asfalto', 6, 'habilitada'),
('V-CCS-006', 'Paseo Los Próceres', 'bulevar', 'concreto', 10, 'habilitada'),
('V-CCS-007', 'Camino de los Españoles (Waraira Repano)', 'sendero', 'tierra y piedra', 600, 'habilitada'),
('V-CCS-008', 'Línea Teleférico Warairarepano', 'sistemaCable', 'aéreo', 1120, 'habilitada'),
('V-CCS-009', 'Metrocable San Agustín', 'sistemaCable', 'aéreo', 110, 'habilitada'),
('V-CCS-010', 'Línea 1 Metro de Caracas', 'viaFerrea', 'subterráneo', 40, 'habilitada'),
('V-CCS-011', 'Escalinata de El Calvario', 'escalinata', 'concreto', 35, 'habilitada'),
-- Mérida
('V-MER-001', 'Avenida Las Américas', 'avenida', 'asfalto', 60, 'habilitada'),
('V-MER-002', 'Avenida 3 Independencia', 'calle', 'asfalto', 15, 'habilitada'),
('V-MER-003', 'Línea Teleférico Mukumbarí', 'sistemaCable', 'aéreo', 3190, 'habilitada'),
('V-MER-004', 'Sendero Loma Redonda - Los Nevados', 'sendero', 'tierra', 900, 'habilitada'),
-- Zulia
('V-MCB-001', 'Vereda del Lago', 'camineria', 'concreto', 2, 'habilitada'),
('V-MCB-002', 'Avenida El Milagro', 'avenida', 'asfalto', 3, 'habilitada'),
('V-MCB-003', 'Puente General Rafael Urdaneta', 'puente', 'concreto', 45, 'habilitada'),
('V-MCB-004', 'Calle Carabobo (El Saladillo)', 'calle', 'adoquín', 2, 'habilitada'),
-- Falcón
('V-COR-001', 'Calle Zamora (Casco Colonial de Coro)', 'calle', 'adoquín', 1, 'habilitada'),
('V-COR-002', 'Avenida Los Médanos', 'avenida', 'asfalto', 3, 'habilitada'),
-- Carabobo, Lara y Nueva Esparta
('V-VAL-001', 'Avenida Bolívar Norte (Valencia)', 'avenida', 'asfalto', 10, 'habilitada'),
('V-BQT-001', 'Carrera 19 (Barquisimeto)', 'calle', 'asfalto', 2, 'habilitada'),
('V-MAR-001', 'Avenida 4 de Mayo (Porlamar)', 'avenida', 'asfalto', 4, 'habilitada'),
('V-MAR-002', 'Carretera Punta de Piedras - Porlamar', 'carretera', 'asfalto', 30, 'habilitada');

insert into "modoVia" ("codigoVia", "modosRecorrido") values
('V-CCS-001','peatonal'),('V-CCS-001','bicicleta'),('V-CCS-001','transportePublico'),('V-CCS-001','vehiculoParticular'),
('V-CCS-002','peatonal'),('V-CCS-002','transportePublico'),('V-CCS-002','vehiculoParticular'),('V-CCS-002','vehiculoAdaptado'),
('V-CCS-003','peatonal'),('V-CCS-003','bicicleta'),
('V-CCS-004','peatonal'),('V-CCS-004','transportePublico'),('V-CCS-004','vehiculoParticular'),('V-CCS-004','vehiculoAdaptado'),
('V-CCS-005','peatonal'),('V-CCS-005','transportePublico'),('V-CCS-005','vehiculoParticular'),
('V-CCS-006','peatonal'),('V-CCS-006','bicicleta'),
('V-CCS-007','peatonal'),
('V-CCS-008','transportePublico'),
('V-CCS-009','transportePublico'),
('V-CCS-010','transportePublico'),
('V-CCS-011','peatonal'),
('V-MER-001','peatonal'),('V-MER-001','transportePublico'),('V-MER-001','vehiculoParticular'),
('V-MER-002','peatonal'),('V-MER-002','bicicleta'),('V-MER-002','transportePublico'),
('V-MER-003','transportePublico'),
('V-MER-004','peatonal'),
('V-MCB-001','peatonal'),('V-MCB-001','bicicleta'),
('V-MCB-002','transportePublico'),('V-MCB-002','vehiculoParticular'),('V-MCB-002','vehiculoAdaptado'),
('V-MCB-003','transportePublico'),('V-MCB-003','vehiculoParticular'),
('V-MCB-004','peatonal'),
('V-COR-001','peatonal'),('V-COR-001','bicicleta'),
('V-COR-002','transportePublico'),('V-COR-002','vehiculoParticular'),
('V-VAL-001','transportePublico'),('V-VAL-001','vehiculoParticular'),('V-VAL-001','peatonal'),
('V-BQT-001','transportePublico'),('V-BQT-001','peatonal'),
('V-MAR-001','peatonal'),('V-MAR-001','transportePublico'),('V-MAR-001','vehiculoParticular'),
('V-MAR-002','transportePublico'),('V-MAR-002','vehiculoParticular');

insert into tramo ("codigoVia", "numeroTramo", "inicioLatitud", "inicioLongitud", "inicioElevacion",
                   "finLatitud", "finLongitud", "finElevacion") values
('V-CCS-001', 1, 10.507200, -66.915000, 905, 10.506800, -66.905000, 910),
('V-CCS-001', 2, 10.506800, -66.905000, 910, 10.506000, -66.896000, 915),
('V-CCS-002', 1, 10.501000, -66.913000, 895, 10.500000, -66.902000, 900),
('V-CCS-002', 2, 10.500000, -66.902000, 900, 10.498500, -66.893000, 905),
('V-CCS-003', 1, 10.496200, -66.882000, 910, 10.495000, -66.874000, 912),
('V-CCS-003', 2, 10.495000, -66.874000, 912, 10.493000, -66.869000, 915),
('V-CCS-004', 1, 10.492000, -66.868000, 915, 10.496000, -66.855000, 920),
('V-CCS-004', 2, 10.496000, -66.855000, 920, 10.498500, -66.842000, 925),
('V-CCS-005', 1, 10.504500, -66.916000, 900, 10.504000, -66.908000, 902),
('V-CCS-005', 2, 10.504000, -66.908000, 902, 10.503200, -66.900000, 904),
('V-CCS-006', 1, 10.471000, -66.892000, 930, 10.466000, -66.888000, 935),
('V-CCS-007', 1, 10.530000, -66.930000, 1100, 10.538000, -66.928000, 1300),
('V-CCS-007', 2, 10.538000, -66.928000, 1300, 10.545000, -66.925000, 1500),
('V-CCS-008', 1, 10.512100, -66.877800, 980, 10.528000, -66.877900, 1600),
('V-CCS-008', 2, 10.528000, -66.877900, 1600, 10.542000, -66.878000, 2100),
('V-CCS-009', 1, 10.495500, -66.902000, 900, 10.492000, -66.908000, 1010),
('V-CCS-010', 1, 10.505000, -66.914600, 880, 10.500000, -66.902000, 882),
('V-CCS-010', 2, 10.500000, -66.902000, 882, 10.496600, -66.883300, 885),
('V-CCS-010', 3, 10.496600, -66.883300, 885, 10.491700, -66.868600, 890),
('V-CCS-010', 4, 10.491700, -66.868600, 890, 10.497000, -66.850000, 892),
('V-CCS-011', 1, 10.504500, -66.920000, 905, 10.503000, -66.921500, 940),
('V-MER-001', 1, 8.580000, -71.165000, 1550, 8.588000, -71.158000, 1575),
('V-MER-001', 2, 8.588000, -71.158000, 1575, 8.595000, -71.152000, 1600),
('V-MER-002', 1, 8.596000, -71.145000, 1600, 8.599000, -71.142000, 1610),
('V-MER-003', 1, 8.589000, -71.147000, 1577, 8.565000, -71.100000, 4045),
('V-MER-003', 2, 8.565000, -71.100000, 4045, 8.544000, -71.056000, 4765),
('V-MER-004', 1, 8.565000, -71.100000, 4045, 8.560000, -71.080000, 3600),
('V-MER-004', 2, 8.560000, -71.080000, 3600, 8.555000, -71.060000, 2700),
('V-MCB-001', 1, 10.673000, -71.606000, 4, 10.669000, -71.603000, 4),
('V-MCB-001', 2, 10.669000, -71.603000, 4, 10.665000, -71.600000, 4),
('V-MCB-002', 1, 10.660000, -71.599000, 5, 10.670000, -71.602000, 5),
('V-MCB-002', 2, 10.670000, -71.602000, 5, 10.680000, -71.605000, 6),
('V-MCB-003', 1, 10.633000, -71.600000, 5, 10.615000, -71.560000, 50),
('V-MCB-003', 2, 10.615000, -71.560000, 50, 10.598000, -71.528000, 6),
('V-MCB-004', 1, 10.647000, -71.611000, 6, 10.646000, -71.608000, 6),
('V-COR-001', 1, 11.410000, -69.678000, 20, 11.409500, -69.673000, 21),
('V-COR-002', 1, 11.430000, -69.660000, 15, 11.445000, -69.655000, 13),
('V-COR-002', 2, 11.445000, -69.655000, 13, 11.460000, -69.650000, 12),
('V-VAL-001', 1, 10.180000, -68.000000, 480, 10.192000, -68.002000, 485),
('V-VAL-001', 2, 10.192000, -68.002000, 485, 10.205000, -68.005000, 490),
('V-BQT-001', 1, 10.068000, -69.320000, 565, 10.060000, -69.322000, 566),
('V-MAR-001', 1, 10.960000, -63.850000, 10, 10.965000, -63.840000, 12),
('V-MAR-002', 1, 10.903000, -64.100000, 3, 10.930000, -64.000000, 25),
('V-MAR-002', 2, 10.930000, -64.000000, 25, 10.950000, -63.950000, 20),
('V-MAR-002', 3, 10.950000, -63.950000, 20, 10.960000, -63.850000, 10);

-- ---------------------------------------------------------------------
-- paradas de transporte (tarifas en bolivares)
-- ---------------------------------------------------------------------
insert into "paradaTransporte" ("codigoOficial", "nombreParada", "modalidadTrans", "tarifaBasica",
    "nivelAccesibilidad", "disponibilidadOperativa", "frecuenciaPaso", "capacidadAforo",
    latitud, longitud, elevacion, "alturaEstructura") values
-- Metro de Caracas, Linea 1
('MET-L1-CAP', 'Estación Capitolio', 'metro', 5.00, 'alto', 'activa', 4, 600, 10.505000, -66.914600, 880, 0),
('MET-L1-LHO', 'Estación La Hoyada', 'metro', 5.00, 'medio', 'activa', 4, 500, 10.502500, -66.910000, 881, 0),
('MET-L1-PCB', 'Estación Parque Carabobo', 'metro', 5.00, 'medio', 'activa', 4, 450, 10.504000, -66.904000, 882, 0),
('MET-L1-BAR', 'Estación Bellas Artes', 'metro', 5.00, 'alto', 'activa', 4, 550, 10.500000, -66.902000, 882, 0),
('MET-L1-COL', 'Estación Colegio de Ingenieros', 'metro', 5.00, 'medio', 'activa', 4, 400, 10.499000, -66.894000, 884, 0),
('MET-L1-PZV', 'Estación Plaza Venezuela', 'metro', 5.00, 'alto', 'activa', 3, 800, 10.496600, -66.883300, 885, 0),
('MET-L1-SAB', 'Estación Sabana Grande', 'metro', 5.00, 'medio', 'activa', 3, 600, 10.495100, -66.876600, 887, 0),
('MET-L1-CHC', 'Estación Chacaíto', 'metro', 5.00, 'alto', 'activa', 3, 700, 10.491700, -66.868600, 890, 0),
('MET-L1-ALT', 'Estación Altamira', 'metro', 5.00, 'alto', 'activa', 3, 650, 10.497000, -66.850000, 892, 0),
-- Metrocable y teleferico (Caracas)
('MCB-SAG-PC', 'Metrocable Estación Parque Central', 'cable', 5.00, 'alto', 'activa', 2, 150, 10.495500, -66.902000, 900, 6),
('MCB-SAG-MAN', 'Metrocable Estación El Manguito', 'cable', 5.00, 'bajo', 'activa', 2, 80, 10.492000, -66.908000, 1010, 4),
('TEL-WAR-MAR', 'Teleférico Warairarepano - Estación Maripérez', 'cable', 150.00, 'medio', 'activa', 10, 200, 10.512100, -66.877800, 980, 8),
('TEL-WAR-CUM', 'Teleférico Warairarepano - Estación Waraira Repano', 'cable', 150.00, 'medio', 'activa', 10, 250, 10.542000, -66.878000, 2100, 5),
-- Autobuses urbanos (Caracas)
('BUS-CCS-0101', 'Parada Av. Urdaneta - Esquina Pelota', 'autobus', 30.00, 'medio', 'activa', 12, 40, 10.507000, -66.912000, 906, 0),
('BUS-CCS-0102', 'Parada Av. Bolívar - Teresa Carreño', 'autobus', 30.00, 'alto', 'activa', 10, 60, 10.499500, -66.899000, 901, 0),
('BUS-CCS-0103', 'Parada El Calvario', 'autobus', 30.00, 'bajo', 'activa', 20, 25, 10.504000, -66.920500, 906, 0),
('BUS-CCS-0104', 'Parada Paseo Los Próceres', 'autobus', 30.00, 'alto', 'activa', 15, 35, 10.470000, -66.891500, 931, 0),
-- Merida
('TEL-MUK-BAR', 'Mukumbarí - Estación Barinitas', 'cable', 600.00, 'alto', 'activa', 15, 300, 8.589000, -71.147000, 1577, 6),
('TEL-MUK-LOM', 'Mukumbarí - Estación Loma Redonda', 'cable', 600.00, 'medio', 'activa', 15, 180, 8.565000, -71.100000, 4045, 4),
('TEL-MUK-ESP', 'Mukumbarí - Estación Pico Espejo', 'cable', 600.00, 'bajo', 'activa', 15, 120, 8.544000, -71.056000, 4765, 3),
('TRO-MER-GLO', 'Trolmérida - Estación Glorias Patrias', 'trolebus', 20.00, 'alto', 'activa', 8, 120, 8.593000, -71.150000, 1590, 0),
('BUS-MER-0202', 'Parada Plaza Bolívar de Mérida', 'autobus', 25.00, 'medio', 'activa', 15, 30, 8.597500, -71.144000, 1600, 0),
-- Maracaibo
('EMB-MCB-01', 'Embarcadero Vereda del Lago', 'embarcacion', 80.00, 'medio', 'activa', 45, 70, 10.672500, -71.607000, 3, 0),
('BUS-MCB-0301', 'Parada Av. El Milagro - Vereda del Lago', 'autobus', 30.00, 'alto', 'activa', 10, 45, 10.670000, -71.603000, 5, 0),
('BUS-MCB-0302', 'Parada Basílica de la Chiquinquirá', 'autobus', 30.00, 'medio', 'activa', 12, 40, 10.646500, -71.610000, 6, 0),
('BUS-MCB-0303', 'Parada Puente Rafael Urdaneta (lado Maracaibo)', 'autobus', 35.00, 'bajo', 'activa', 20, 30, 10.632000, -71.601000, 5, 0),
-- Coro
('BUS-COR-0401', 'Parada Calle Zamora', 'autobus', 25.00, 'medio', 'activa', 15, 25, 11.409800, -69.676000, 20, 0),
('BUS-COR-0402', 'Parada Parque Nacional Médanos de Coro', 'autobus', 25.00, 'bajo', 'activa', 25, 30, 11.445000, -69.655000, 13, 0),
-- Valencia, Barquisimeto y Margarita
('MET-VAL-CED', 'Metro de Valencia - Estación Cedeño', 'metro', 5.00, 'alto', 'activa', 6, 400, 10.180000, -68.001000, 478, 0),
('BUS-BQT-0601', 'Transbarca - Parada Carrera 19', 'autobus', 25.00, 'alto', 'activa', 8, 50, 10.065000, -69.321000, 565, 0),
('EMB-MAR-01', 'Terminal de Ferris Punta de Piedras', 'embarcacion', 900.00, 'alto', 'activa', 180, 500, 10.903000, -64.101000, 3, 0),
('BUS-MAR-0701', 'Parada Av. 4 de Mayo', 'autobus', 30.00, 'medio', 'activa', 15, 35, 10.962000, -63.846000, 11, 0);

insert into "paradaVia" ("codigoOficial", "codigoVia") values
('MET-L1-CAP','V-CCS-010'),('MET-L1-CAP','V-CCS-005'),
('MET-L1-LHO','V-CCS-010'),('MET-L1-LHO','V-CCS-005'),
('MET-L1-PCB','V-CCS-010'),('MET-L1-PCB','V-CCS-001'),
('MET-L1-BAR','V-CCS-010'),('MET-L1-BAR','V-CCS-002'),
('MET-L1-COL','V-CCS-010'),('MET-L1-COL','V-CCS-002'),
('MET-L1-PZV','V-CCS-010'),('MET-L1-PZV','V-CCS-003'),
('MET-L1-SAB','V-CCS-010'),('MET-L1-SAB','V-CCS-003'),
('MET-L1-CHC','V-CCS-010'),('MET-L1-CHC','V-CCS-003'),('MET-L1-CHC','V-CCS-004'),
('MET-L1-ALT','V-CCS-010'),('MET-L1-ALT','V-CCS-004'),
('MCB-SAG-PC','V-CCS-009'),('MCB-SAG-PC','V-CCS-002'),
('MCB-SAG-MAN','V-CCS-009'),
('TEL-WAR-MAR','V-CCS-008'),
('TEL-WAR-CUM','V-CCS-008'),('TEL-WAR-CUM','V-CCS-007'),
('BUS-CCS-0101','V-CCS-001'),
('BUS-CCS-0102','V-CCS-002'),
('BUS-CCS-0103','V-CCS-011'),('BUS-CCS-0103','V-CCS-005'),
('BUS-CCS-0104','V-CCS-006'),
('TEL-MUK-BAR','V-MER-003'),('TEL-MUK-BAR','V-MER-002'),
('TEL-MUK-LOM','V-MER-003'),('TEL-MUK-LOM','V-MER-004'),
('TEL-MUK-ESP','V-MER-003'),
('TRO-MER-GLO','V-MER-001'),
('BUS-MER-0202','V-MER-002'),
('EMB-MCB-01','V-MCB-001'),
('BUS-MCB-0301','V-MCB-002'),('BUS-MCB-0301','V-MCB-001'),
('BUS-MCB-0302','V-MCB-004'),
('BUS-MCB-0303','V-MCB-003'),
('BUS-COR-0401','V-COR-001'),
('BUS-COR-0402','V-COR-002'),
('MET-VAL-CED','V-VAL-001'),
('BUS-BQT-0601','V-BQT-001'),
('EMB-MAR-01','V-MAR-002'),
('BUS-MAR-0701','V-MAR-001'),('BUS-MAR-0701','V-MAR-002');

insert into "horarioParada" ("codigoOficial", "horaApertura", "horaCierre") values
('MET-L1-CAP','05:30','23:00'),('MET-L1-LHO','05:30','23:00'),('MET-L1-PCB','05:30','23:00'),
('MET-L1-BAR','05:30','23:00'),('MET-L1-COL','05:30','23:00'),('MET-L1-PZV','05:30','23:00'),
('MET-L1-SAB','05:30','23:00'),('MET-L1-CHC','05:30','23:00'),('MET-L1-ALT','05:30','23:00'),
('MCB-SAG-PC','07:00','19:00'),('MCB-SAG-MAN','07:00','19:00'),
('TEL-WAR-MAR','08:00','16:00'),('TEL-WAR-CUM','08:30','17:00'),
('BUS-CCS-0101','05:00','21:00'),('BUS-CCS-0102','05:00','21:00'),('BUS-CCS-0103','05:30','19:00'),
('BUS-CCS-0104','06:00','20:00'),
('TEL-MUK-BAR','07:30','15:00'),('TEL-MUK-LOM','07:45','15:30'),('TEL-MUK-ESP','08:00','16:00'),
('TRO-MER-GLO','05:30','21:30'),('BUS-MER-0202','06:00','20:00'),
-- el embarcadero trabaja en dos turnos
('EMB-MCB-01','06:00','12:00'),('EMB-MCB-01','13:00','18:00'),
('BUS-MCB-0301','05:00','21:00'),('BUS-MCB-0302','05:30','20:30'),('BUS-MCB-0303','05:00','20:00'),
('BUS-COR-0401','06:00','19:00'),('BUS-COR-0402','06:30','18:30'),
('MET-VAL-CED','06:00','21:00'),('BUS-BQT-0601','05:30','21:00'),
('EMB-MAR-01','04:00','11:00'),('EMB-MAR-01','13:00','20:00'),
('BUS-MAR-0701','06:00','21:00');

insert into equipamiento ("codigoOficial", "tipoEquipamiento") values
('MET-L1-CAP','taquilla'),('MET-L1-CAP','vigilancia'),('MET-L1-CAP','iluminacionNocturna'),('MET-L1-CAP','techo'),
('MET-L1-LHO','taquilla'),('MET-L1-LHO','vigilancia'),('MET-L1-LHO','techo'),
('MET-L1-PCB','taquilla'),('MET-L1-PCB','techo'),
('MET-L1-BAR','taquilla'),('MET-L1-BAR','vigilancia'),('MET-L1-BAR','techo'),('MET-L1-BAR','moduloBicicletas'),
('MET-L1-COL','taquilla'),('MET-L1-COL','techo'),
('MET-L1-PZV','taquilla'),('MET-L1-PZV','vigilancia'),('MET-L1-PZV','techo'),('MET-L1-PZV','iluminacionNocturna'),('MET-L1-PZV','puntoVenta'),
('MET-L1-SAB','taquilla'),('MET-L1-SAB','vigilancia'),('MET-L1-SAB','techo'),
('MET-L1-CHC','taquilla'),('MET-L1-CHC','vigilancia'),('MET-L1-CHC','techo'),('MET-L1-CHC','puntoVenta'),
('MET-L1-ALT','taquilla'),('MET-L1-ALT','vigilancia'),('MET-L1-ALT','techo'),('MET-L1-ALT','moduloBicicletas'),
('MCB-SAG-PC','taquilla'),('MCB-SAG-PC','techo'),('MCB-SAG-PC','vigilancia'),
('MCB-SAG-MAN','techo'),('MCB-SAG-MAN','iluminacionNocturna'),
('TEL-WAR-MAR','taquilla'),('TEL-WAR-MAR','estacionamiento'),('TEL-WAR-MAR','vigilancia'),('TEL-WAR-MAR','techo'),
('TEL-WAR-CUM','techo'),('TEL-WAR-CUM','vigilancia'),('TEL-WAR-CUM','puntoVenta'),
('BUS-CCS-0101','marquesina'),('BUS-CCS-0101','iluminacionNocturna'),
('BUS-CCS-0102','marquesina'),('BUS-CCS-0102','iluminacionNocturna'),('BUS-CCS-0102','vigilancia'),
('BUS-CCS-0103','marquesina'),
('BUS-CCS-0104','marquesina'),('BUS-CCS-0104','moduloBicicletas'),('BUS-CCS-0104','estacionamiento'),
('TEL-MUK-BAR','taquilla'),('TEL-MUK-BAR','estacionamiento'),('TEL-MUK-BAR','vigilancia'),('TEL-MUK-BAR','techo'),('TEL-MUK-BAR','puntoVenta'),
('TEL-MUK-LOM','techo'),('TEL-MUK-LOM','vigilancia'),
('TEL-MUK-ESP','techo'),
('TRO-MER-GLO','taquilla'),('TRO-MER-GLO','techo'),('TRO-MER-GLO','iluminacionNocturna'),
('BUS-MER-0202','marquesina'),
('EMB-MCB-01','taquilla'),('EMB-MCB-01','techo'),('EMB-MCB-01','vigilancia'),
('BUS-MCB-0301','marquesina'),('BUS-MCB-0301','iluminacionNocturna'),
('BUS-MCB-0302','marquesina'),
('BUS-MCB-0303','marquesina'),
('BUS-COR-0401','marquesina'),('BUS-COR-0401','iluminacionNocturna'),
('BUS-COR-0402','marquesina'),('BUS-COR-0402','estacionamiento'),
('MET-VAL-CED','taquilla'),('MET-VAL-CED','vigilancia'),('MET-VAL-CED','techo'),
('BUS-BQT-0601','marquesina'),('BUS-BQT-0601','puntoVenta'),('BUS-BQT-0601','iluminacionNocturna'),
('EMB-MAR-01','taquilla'),('EMB-MAR-01','estacionamiento'),('EMB-MAR-01','vigilancia'),('EMB-MAR-01','techo'),('EMB-MAR-01','puntoVenta'),
('BUS-MAR-0701','marquesina');

commit;

-- ---------------------------------------------------------------------
-- RR-57 en accion: cierres totales que dejan paradas en mantenimiento
-- ---------------------------------------------------------------------
update via set "estadoVia" = 'cierreTotal' where "codigoVia" = 'V-CCS-011';  -- BUS-CCS-0103 -> enMantenimiento
update via set "estadoVia" = 'cierreTotal' where "codigoVia" = 'V-CCS-007';  -- TEL-WAR-CUM -> enMantenimiento
update via set "estadoVia" = 'cerradaPermanentemente' where "codigoVia" = 'V-MER-004'; -- Loma Redonda conserva V-MER-003
update "paradaTransporte" set "disponibilidadOperativa" = 'fueraDeServicio' where "codigoOficial" = 'MCB-SAG-MAN';

-- ---------------------------------------------------------------------
-- cercania parada-hito (calculada con Haversine sobre los hitos cargados)
-- ---------------------------------------------------------------------
select sp_recalcular_cercania(800) as "paresParadaHito";

-- =====================================================================
-- incidencias
-- Los usuarios e instituciones vienen de los datos de prueba de usuarios:
-- se toman en orden con funciones auxiliares temporales.
-- =====================================================================
create or replace function pg_temp.usuario_de(p_tipo text, p_n integer) returns integer
language plpgsql as $$
declare
    v_total integer;
    v_id integer;
begin
    execute format('select count(*) from %I', p_tipo) into v_total;
    if v_total = 0 then
        raise exception 'No hay registros en % para asignar como reportante', p_tipo;
    end if;
    execute format('select "idUsuario" from %I order by "idUsuario" offset $1 limit 1', p_tipo)
       into v_id using p_n % v_total;
    return v_id;
end;
$$;

-- idUsuario de la n-esima institucion (quien confirma, prorroga o cierra)
create or replace function pg_temp.institucion_n(p_n integer) returns integer
language sql as $$
    select pg_temp.usuario_de('institucion', p_n);
$$;

-- tabla temporal de carga: cada fila describe una incidencia y que le pasa
create temp table carga_incidencia (
    n integer,
    reporta text,          -- visitante | guia | institucion
    tipo varchar(40),
    dias_deteccion integer,   -- hace cuantos dias se detecto
    dias_resolucion integer,  -- dias desde hoy hasta la fecha estimada (negativo = pasada)
    narrativa text,
    severidad varchar(10),
    via varchar(20),
    tramo integer,
    hito_n integer,           -- n-esimo hito cargado (si no es sobre un tramo)
    accion text,              -- preliminar | confirmar | historico_resuelto | historico_vencido | prorrogar | cerrar
    severidad_final varchar(10)
);

insert into carga_incidencia values
-- preliminares (esperan verificacion de una institucion)
( 1,'visitante','bache',2,10,'Bache profundo en el canal lento frente a la esquina Pelota.','medio','V-CCS-001',1,null,'preliminar',null),
( 2,'visitante','iluminacion',1,7,'Tres postes sin luz en el bulevar; poca visibilidad después de las 7 pm.','bajo','V-CCS-003',2,null,'preliminar',null),
( 3,'guia','obstaculo',0,5,'Árbol caído bloquea parcialmente la caminería del Paseo Los Próceres.','medio','V-CCS-006',1,null,'preliminar',null),
( 4,'visitante','manifestacion',0,1,'Concentración de personas en la avenida; desvío del transporte público.','medio','V-CCS-004',1,null,'preliminar',null),
( 5,'guia','senalizacion',3,20,'Señalización turística vandalizada en el casco colonial.','bajo','V-COR-001',1,null,'preliminar',null),
( 6,'visitante','fallaSuministro',1,3,'Corte eléctrico en el sector; el hito tiene la iluminación apagada.','bajo',null,null,0,'preliminar',null),
( 7,'visitante','limpieza',2,6,'Acumulación de basura en la entrada del hito.','bajo',null,null,1,'preliminar',null),
( 8,'guia','obstaculo',1,4,'Vendedores ambulantes ocupan la vereda e impiden el paso de sillas de ruedas.','medio','V-MCB-001',2,null,'preliminar',null),
( 9,'visitante','bache',4,15,'Huecos en la calzada cerca de la parada de Transbarca.','bajo','V-BQT-001',1,null,'preliminar',null),
(10,'visitante','inundacion',0,2,'Calle anegada tras lluvia fuerte.','medio','V-MAR-001',1,null,'preliminar',null),
-- confirmadas y activas (verificadas por una institucion)
(11,'visitante','derrumbe',5,30,'Derrumbe en el camino de los Españoles; paso peatonal cerrado.','critico','V-CCS-007',2,null,'confirmar','critico'),
(12,'guia','restauracion',10,45,'Trabajos de restauración de la escalinata; acceso cerrado.','medio','V-CCS-011',1,null,'confirmar','medio'),
(13,'visitante','bache',6,20,'Hundimiento de la calzada en el carril izquierdo.','medio','V-CCS-002',2,null,'confirmar','critico'),
(14,'guia','fallaSuministro',3,10,'Falla eléctrica deja sin servicio las escaleras mecánicas.','medio','V-CCS-010',2,null,'confirmar','medio'),
(15,'visitante','obstaculo',2,12,'Andamios de una obra privada reducen la acera a 50 cm.','bajo','V-CCS-005',1,null,'confirmar','bajo'),
(16,'guia','derrumbe',8,25,'Caída de rocas en el tramo alto del sendero.','critico','V-MER-004',1,null,'confirmar','critico'),
(17,'visitante','restauracion',15,60,'El hito está en restauración; acceso limitado a la plaza exterior.','medio',null,null,2,'confirmar','medio'),
(18,'guia','fallaSuministro',4,9,'Sin agua en los baños públicos del hito.','bajo',null,null,3,'confirmar','bajo'),
(19,'visitante','bache',7,14,'Juntas de dilatación dañadas en el puente; tránsito lento.','medio','V-MCB-003',1,null,'confirmar','critico'),
(20,'guia','senalizacion',5,30,'Falta señalización de salida de emergencia en la estación.','bajo','V-VAL-001',1,null,'confirmar','bajo'),
-- reportadas directamente por una institucion (entran confirmadas y activas)
(21,'institucion','mantenimiento',1,20,'Mantenimiento preventivo de cabinas en el tramo inferior.','medio','V-CCS-008',1,null,'confirmar',null),
(22,'institucion','restauracion',20,90,'Restauración de fachada y techumbre del hito.','medio',null,null,4,'confirmar',null),
(23,'institucion','mantenimiento',2,15,'Reasfaltado de la avenida por etapas, un canal cerrado.','bajo','V-MER-001',2,null,'confirmar',null),
(24,'institucion','mantenimiento',3,40,'Reparación del muelle flotante del embarcadero.','medio','V-MCB-001',1,null,'confirmar',null),
(25,'institucion','manifestacion',0,1,'Cierre preventivo por evento público en la zona.','medio','V-COR-002',1,null,'confirmar',null),
-- con prorroga (siguen activas)
(26,'visitante','restauracion',30,5,'Repavimentación de la vía; el contratista pidió más tiempo.','medio','V-MAR-002',2,null,'prorrogar','medio'),
(27,'guia','derrumbe',25,3,'Deslizamiento de tierra en el hombrillo; un canal habilitado.','critico','V-MAR-002',1,null,'prorrogar','critico'),
-- historicas ya resueltas
(28,'visitante','bache',60,-45,'Bache reparado en la avenida.','bajo','V-CCS-001',2,null,'historico_resuelto','bajo'),
(29,'guia','iluminacion',50,-40,'Se repuso el alumbrado del bulevar.','bajo','V-CCS-003',1,null,'historico_resuelto','bajo'),
(30,'visitante','derrumbe',90,-60,'Derrumbe en la vía al teleférico, despejado.','critico','V-MER-003',1,null,'historico_resuelto','critico'),
(31,'guia','manifestacion',40,-39,'Manifestación pacífica, sin daños.','medio','V-CCS-004',2,null,'historico_resuelto','medio'),
(32,'visitante','fallaSuministro',35,-30,'Corte de agua en el hito, restablecido.','bajo',null,null,5,'historico_resuelto','bajo'),
(33,'visitante','inundacion',70,-65,'Inundación en la vereda tras la crecida del lago.','medio','V-MCB-001',1,null,'historico_resuelto','medio'),
(34,'guia','obstaculo',20,-15,'Puesto de comida bloqueaba la escalera de acceso.','bajo','V-COR-001',1,null,'historico_resuelto','bajo'),
-- historicas vencidas sin cerrar (aparecen en incidencias_vencidas())
(35,'visitante','bache',40,-10,'Bache sin reparar pese a la fecha comprometida.','medio','V-CCS-002',1,null,'historico_vencido','medio'),
(36,'guia','senalizacion',30,-5,'Señal de desvío caída; la institución no ha respondido.','bajo','V-MCB-002',1,null,'historico_vencido','bajo');

create temp table numeros_generados (n integer primary key, "numeroReporte" integer);

-- paso 1: registrar todas las incidencias (los triggers fijan su estado inicial)
do $$
declare
    -- cursor explicito sobre la tabla de carga
    c_carga cursor for select * from carga_incidencia order by n;
    v record;
    v_hito hito%rowtype;
    v_num integer;
begin
    for v in c_carga loop
        if v.hito_n is not null then
            select * into v_hito from hito
             order by "nombreEstado", "nombreMunicipio", "nombreParroquia", "nombreHito"
             offset v.hito_n % greatest((select count(*) from hito), 1) limit 1;
        end if;

        insert into incidencia ("tipoIncidencia", "fechaHoraDeteccion", "fechaEstimadaResolucion",
                                narrativa, severidad, "idUsuarioReporta",
                                "nombreEstadoHito", "nombreMunicipioHito", "nombreParroquia", "nombreHito",
                                "codigoVia", "numeroTramo")
        values (v.tipo,
                date_trunc('hour', now()) - make_interval(days => v.dias_deteccion, hours => 3),
                date_trunc('day', now()) + make_interval(days => v.dias_resolucion, hours => 18),
                v.narrativa, v.severidad, pg_temp.usuario_de(v.reporta, v.n),
                case when v.hito_n is not null then v_hito."nombreEstado" end,
                case when v.hito_n is not null then v_hito."nombreMunicipio" end,
                case when v.hito_n is not null then v_hito."nombreParroquia" end,
                case when v.hito_n is not null then v_hito."nombreHito" end,
                v.via, v.tramo)
        returning "numeroReporte" into v_num;

        insert into numeros_generados values (v.n, v_num);
    end loop;
end;
$$;

-- paso 2: carga historica. Son hechos pasados cuya fecha estimada ya vencio,
-- por eso se desactiva solo durante esta carga la validacion RR-68 al confirmar.
alter table incidencia disable trigger trg_incidencia_actualizacion;

do $$
declare
    v record;
begin
    for v in select c.*, g."numeroReporte"
               from carga_incidencia c join numeros_generados g using (n)
              where c.accion in ('historico_resuelto', 'historico_vencido')
              order by c.n loop
        perform sp_confirmar_incidencia(pg_temp.institucion_n(v.n), v."numeroReporte", v.severidad_final);
    end loop;
end;
$$;

alter table incidencia enable trigger trg_incidencia_actualizacion;

-- paso 3: confirmaciones, prorrogas y cierres con los procedimientos normales
do $$
declare
    v record;
begin
    for v in select c.*, g."numeroReporte", i."estadoConfirmacion"
               from carga_incidencia c
               join numeros_generados g using (n)
               join incidencia i on i."numeroReporte" = g."numeroReporte"
              order by c.n loop

        -- confirmar lo que reporto un visitante o un guia
        if v.accion in ('confirmar', 'prorrogar') and v."estadoConfirmacion" = 'preliminar' then
            perform sp_confirmar_incidencia(pg_temp.institucion_n(v.n), v."numeroReporte", v.severidad_final);
        end if;

        if v.accion = 'prorrogar' then
            perform sp_prorrogar_incidencia(pg_temp.institucion_n(v.n), v."numeroReporte", now() + interval '20 days',
                 'El ente responsable solicitó más tiempo por falta de materiales.');
            perform sp_prorrogar_incidencia(pg_temp.institucion_n(v.n), v."numeroReporte", now() + interval '35 days',
                 'Segunda prórroga: lluvias retrasaron los trabajos.');
        end if;

        if v.accion = 'historico_resuelto' then
            perform sp_cerrar_incidencia(pg_temp.institucion_n(v.n + 1), v."numeroReporte");
        end if;
    end loop;
end;
$$;

-- resumen de la carga
select "estadoConfirmacion", coalesce("estadoReporte", '-') as "estadoReporte", count(*)
  from incidencia group by 1, 2 order by 1, 2;
