-- Proyecto RutasVenezuela - Bloque 1
-- Iliany Rodriguez
-- Datos de prueba de incidencias sobre hitos (datos inventados para el reporte de conservacion)
-- Se puede ejecutar mas de una vez: no repite las incidencias ni la institucion

begin;

-- una institucion de prueba que confirma y cierra las incidencias
do $$
declare
    vId integer;
begin
    if not exists (select 1 from institucion where rif = 'G-20000001-0') then
        insert into usuario (contrasena) values ('prueba') returning "idUsuario" into vId;
        insert into institucion (rif, "denominacionOficial", "nivelTerritorial", "funcionarioEnlace",
                                 "decretoAdscripcion", "idUsuario")
        values ('G-20000001-0', 'Direccion de Conservacion del Patrimonio', 'nacional',
                'Funcionario de prueba', 'Decreto de prueba 001', vId);
    end if;
end
$$;

-- incidencias confirmadas sobre hitos que ya existen
insert into incidencia ("tipoIncidencia", "fechaHoraDeteccion", "fechaEstimadaResolucion", narrativa, severidad,
    "estadoReporte", "estadoConfirmacion", "idUsuarioReporta", "rifConfirma", "rifCierra",
    "nombreEstadoHito", "nombreMunicipioHito", "nombreParroquia", "nombreHito")
select v.tipo, v.detecta::timestamptz, v.resuelve::timestamptz, v.narrativa, v.severidad,
       v.estado, 'confirmado', i."idUsuario", i.rif, case when v.estado = 'resuelto' then i.rif end,
       h."nombreEstado", h."nombreMunicipio", h."nombreParroquia", h."nombreHito"
from (values
    ('trabajosDeRestauracion', '2026-10-05 09:00-04', '2027-03-31 18:00-04', 'Trabajos de restauracion de la fachada, el acceso esta limitado', 'medio', 'activo', 'Casa de las Ventanas de Hierro'),
    ('fallaDeSuministro', '2026-11-18 14:30-04', '2026-12-20 18:00-04', 'Falla del suministro electrico en la sala principal', 'critico', 'activo', 'Teatro Baralt'),
    ('trabajosDeRestauracion', '2026-09-15 08:00-04', '2027-02-15 18:00-04', 'Reparacion del techo y de la tramoya del teatro', 'medio', 'activo', 'Teatro Baralt'),
    ('manifestacion', '2026-10-12 10:00-04', '2026-10-12 20:00-04', 'Manifestacion con cierre parcial de la plaza durante el dia', 'bajo', 'resuelto', 'Plaza Bolivar de Caracas'),
    ('fallaDeSuministro', '2026-11-25 07:00-04', '2026-12-15 18:00-04', 'Falla del suministro electrico en una estacion del teleferico', 'medio', 'activo', 'Teleferico Mukumbari'),
    ('derrumbe', '2026-11-02 06:30-04', '2027-01-10 18:00-04', 'Derrumbe en el sendero de acceso por las lluvias', 'critico', 'activo', 'Salto Angel'),
    ('trabajosDeRestauracion', '2026-11-20 09:00-04', '2027-01-30 18:00-04', 'Mantenimiento de la muralla norte', 'bajo', 'activo', 'Castillo de Santa Rosa'),
    ('fallaDeSuministro', '2026-08-10 09:00-04', '2026-08-25 18:00-04', 'Falla del suministro de agua en los banos del recinto', 'medio', 'resuelto', 'Panteon Nacional')
) as v(tipo, detecta, resuelve, narrativa, severidad, estado, hito)
join hito h on h."nombreHito" = v.hito
cross join institucion i
where i.rif = 'G-20000001-0'
and not exists (select 1 from incidencia x where x.narrativa = v.narrativa);

commit;
