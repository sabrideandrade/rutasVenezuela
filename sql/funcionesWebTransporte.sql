-- =====================================================================
--  Transporte, Vias e Incidencias
--  Funcion de apoyo para las pantallas web del bloque 3
--  Se ejecuta despues de seguridadTransporte.sql
-- =====================================================================

-- usuarios de un tipo (visitante, guia, comercio, institucion o administrador),
-- para elegir en la web con que usuario se trabaja. Las funciones sp_ validan
-- el tipo de ese usuario antes de hacer cualquier cambio.
create or replace function fn_usuarios_por_tipo(p_tipo varchar)
returns table ("idUsuario" integer, descripcion text)
language sql stable security definer set search_path = public as $$
    select u."idUsuario", d.descripcion
      from usuario u
      join lateral (
            select coalesce((select string_agg(n.nombre, ' ' order by n.nombre) from "nombreVisitante" n
                              where n."tipoDocumento" = v."tipoDocumento" and n."numeroDocumento" = v."numeroDocumento")
                            || ' ' ||
                            (select string_agg(a.apellido, ' ' order by a.apellido) from "apellidoVisitante" a
                              where a."tipoDocumento" = v."tipoDocumento" and a."numeroDocumento" = v."numeroDocumento"),
                            v."tipoDocumento" || ' ' || v."numeroDocumento") as descripcion
              from visitante v where v."idUsuario" = u."idUsuario" and p_tipo = 'visitante'
            union all
            select g."nombreCompleto" from guia g where g."idUsuario" = u."idUsuario" and p_tipo = 'guia'
            union all
            select c."razonSocial" from comercio c where c."idUsuario" = u."idUsuario" and p_tipo = 'comercio'
            union all
            select i."denominacionOficial" from institucion i where i."idUsuario" = u."idUsuario" and p_tipo = 'institucion'
            union all
            select coalesce((select string_agg(n.nombre, ' ' order by n.nombre) from "nombreAdministrador" n
                              where n."codigoAdministrador" = ad."codigoAdministrador"), ad."codigoAdministrador")
              from administrador ad where ad."idUsuario" = u."idUsuario" and p_tipo = 'administrador'
           ) d on true
     order by d.descripcion;
$$;

revoke execute on function fn_usuarios_por_tipo(varchar) from public;

do $$
declare
    v_roles text := 'rol_visitante, rol_guia, rol_comercio, rol_institucion, rol_administrador';
begin
    if exists (select 1 from pg_roles where rolname = 'anon') then
        v_roles := v_roles || ', anon, authenticated';
    end if;
    execute format('grant execute on function fn_usuarios_por_tipo(varchar) to %s', v_roles);
end;
$$;
