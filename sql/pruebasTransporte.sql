--  Transporte, Vias e Incidencias: pruebas de las restricciones
--  (no deja cambios en la base: todo se revierte al final)

begin;

create or replace function pg_temp.debe_fallar(p_regla text, p_sql text) returns text
language plpgsql as $$
begin
    begin
        execute p_sql;
        set constraints all immediate;   -- fuerza los triggers diferidos
    exception when others then
        return 'OK   ' || p_regla || ' -> rechazado: ' || sqlerrm;
    end;
    return 'FALLA ' || p_regla || ' -> se acepto una operacion invalida';
end;
$$;

-- incidencia preliminar cuya fecha estimada ya paso (para probar RR-68)
insert into incidencia ("tipoIncidencia","fechaHoraDeteccion","fechaEstimadaResolucion",narrativa,severidad,"idUsuarioReporta","codigoVia","numeroTramo")
values ('bache', now() - interval '10 days', now() - interval '2 days', 'Reporte vencido de prueba', 'bajo',
        (select "idUsuario" from visitante limit 1), 'V-CCS-001', 1);

select pg_temp.debe_fallar('RR-50 estado de via',
  $q$update via set "estadoVia" = 'regular' where "codigoVia" = 'V-CCS-001'$q$)
union all
select pg_temp.debe_fallar('RR-51 via sin tramos',
  $q$insert into via values ('V-TEST', 'Calle de prueba', 'calle', 'asfalto', 0, 'habilitada')$q$)
union all
select pg_temp.debe_fallar('RR-52 coordenadas de tramo',
  $q$insert into tramo values ('V-CCS-001', 9, 95, -66.9, 900, 10.5, -66.9, 900)$q$)
union all
select pg_temp.debe_fallar('RR-53 disponibilidad de parada',
  $q$update "paradaTransporte" set "disponibilidadOperativa" = 'cerrada' where "codigoOficial" = 'MET-L1-CAP'$q$)
union all
select pg_temp.debe_fallar('RR-54 tarifa negativa',
  $q$update "paradaTransporte" set "tarifaBasica" = -1 where "codigoOficial" = 'MET-L1-CAP'$q$)
union all
select pg_temp.debe_fallar('RR-56 parada sin via',
  $q$insert into "paradaTransporte" values ('P-TEST', 'Parada huerfana', 'autobus', 10, 'bajo', 'activa', 10, 20, 10.5, -66.9, 900, 0)$q$)
union all
select pg_temp.debe_fallar('RR-57 activar parada con via en cierre total',
  $q$update "paradaTransporte" set "disponibilidadOperativa" = 'activa' where "codigoOficial" = 'BUS-CCS-0103'$q$)
union all
select pg_temp.debe_fallar('RR-58 horario invertido',
  $q$insert into "horarioParada" values ('MET-L1-CAP', '22:00', '06:00')$q$)
union all
select pg_temp.debe_fallar('RR-59 equipamiento invalido',
  $q$insert into equipamiento values ('MET-L1-CAP', 'wifi')$q$)
union all
select pg_temp.debe_fallar('RR-62 incidencia sin hito ni tramo',
  $q$insert into incidencia ("tipoIncidencia","fechaEstimadaResolucion",narrativa,severidad,"idUsuarioReporta")
     values ('bache', now() + interval '5 days', 'x', 'bajo', (select "idUsuario" from visitante limit 1))$q$)
union all
select pg_temp.debe_fallar('RR-63 severidad invalida',
  $q$insert into incidencia ("tipoIncidencia","fechaEstimadaResolucion",narrativa,severidad,"idUsuarioReporta","codigoVia","numeroTramo")
     values ('bache', now() + interval '5 days', 'x', 'grave', (select "idUsuario" from visitante limit 1), 'V-CCS-001', 1)$q$)
union all
select pg_temp.debe_fallar('RR-65 deteccion posterior a resolucion',
  $q$insert into incidencia ("tipoIncidencia","fechaHoraDeteccion","fechaEstimadaResolucion",narrativa,severidad,"idUsuarioReporta","codigoVia","numeroTramo")
     values ('bache', now(), now() - interval '1 day', 'x', 'bajo', (select "idUsuario" from visitante limit 1), 'V-CCS-001', 1)$q$)
union all
select pg_temp.debe_fallar('RR-66 un comercio reporta',
  $q$insert into incidencia ("tipoIncidencia","fechaEstimadaResolucion",narrativa,severidad,"idUsuarioReporta","codigoVia","numeroTramo")
     values ('bache', now() + interval '5 days', 'x', 'bajo', (select "idUsuario" from comercio limit 1), 'V-CCS-001', 1)$q$)
union all
select pg_temp.debe_fallar('RR-67 un visitante intenta confirmar',
  $q$do $d$ declare n int; begin
       select min("numeroReporte") into n from incidencia where "estadoConfirmacion" = 'preliminar';
       perform sp_confirmar_incidencia((select "idUsuario" from visitante limit 1), n, 'bajo'); end $d$$q$)
union all
select pg_temp.debe_fallar('RR-69 marcar resuelto sin institucion que cierre',
  $q$update incidencia set "estadoReporte" = 'resuelto' where "numeroReporte" = (select min("numeroReporte") from incidencia where "estadoReporte" = 'activo')$q$)
union all
select pg_temp.debe_fallar('Cerrar una incidencia preliminar',
  $q$do $d$ declare n int; r int; begin
       select min("numeroReporte") into n from incidencia where "estadoConfirmacion" = 'preliminar';
       select min("idUsuario") into r from institucion;
       perform sp_cerrar_incidencia(r, n); end $d$$q$)
union all
select pg_temp.debe_fallar('Modificar una incidencia resuelta',
  $q$update incidencia set narrativa = 'cambio' where "numeroReporte" = (select min("numeroReporte") from incidencia where "estadoReporte" = 'resuelto')$q$)
union all
select pg_temp.debe_fallar('RR-68 confirmar una incidencia vencida',
  $q$do $d$ declare n int; r int; begin
       select "numeroReporte" into n from incidencia where narrativa = 'Reporte vencido de prueba';
       select min("idUsuario") into r from institucion;
       perform sp_confirmar_incidencia(r, n, null); end $d$$q$)
union all
select pg_temp.debe_fallar('RR-70 prorroga anterior a la fecha estimada',
  $q$do $d$ declare n int; begin
       select min("numeroReporte") into n from incidencia where "estadoReporte" = 'activo';
       perform sp_prorrogar_incidencia((select min("idUsuario") from institucion), n, now() - interval '1 day', 'prueba'); end $d$$q$);

-- ---------------------------------------------------------------------
-- casos que SI deben funcionar
-- ---------------------------------------------------------------------
-- un visitante reporta: queda preliminar
insert into incidencia ("tipoIncidencia","fechaEstimadaResolucion",narrativa,severidad,"idUsuarioReporta","codigoVia","numeroTramo")
values ('bache', now() + interval '7 days', 'Prueba de flujo completo', 'bajo',
        (select "idUsuario" from visitante limit 1), 'V-CCS-001', 1);
select "numeroReporte", "estadoConfirmacion", "estadoReporte" from incidencia
 where narrativa = 'Prueba de flujo completo';

-- una institucion la confirma y sube la severidad, luego la cierra
do $$
declare
    v_num integer;
    v_rif integer;  -- idUsuario de la institucion
begin
    select "numeroReporte" into v_num from incidencia where narrativa = 'Prueba de flujo completo';
    select min("idUsuario") into v_rif from institucion;
    perform sp_confirmar_incidencia(v_rif, v_num, 'medio');
    perform sp_cerrar_incidencia(v_rif, v_num);
end;
$$;
select "numeroReporte", severidad, "estadoConfirmacion", "estadoReporte", "rifConfirma", "rifCierra"
  from incidencia where narrativa = 'Prueba de flujo completo';

rollback;
