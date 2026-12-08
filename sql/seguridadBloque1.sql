-- Proyecto RutasVenezuela - Bloque 1
-- Iliany Rodriguez
-- Permisos de las tablas y funciones del bloque 1 para los roles del sistema
-- Se ejecuta despues de seguridad.sql, que es el que crea los roles

-- si los roles no existen se detiene
do $$
begin
    if (select count(*) from pg_roles where rolname in
        ('rol_visitante', 'rol_guia', 'rol_comercio', 'rol_institucion', 'rol_administrador')) < 5 then
        raise exception 'Faltan los roles, primero hay que ejecutar seguridad.sql';
    end if;
end
$$;


-- todos los roles pueden consultar las tablas del bloque 1
grant select on table estado, municipio, parroquia, categoria, hito, "horarioHito",
    "hitoCategoria", "actividadCultural", "puntoAnclaje"
    to rol_visitante, rol_guia, rol_comercio, rol_institucion, rol_administrador;

-- la institucion administra los hitos, sus horarios y sus categorias
grant select, insert, update, delete on table hito, "horarioHito", "hitoCategoria"
    to rol_institucion;

-- el administrador administra todo el bloque
grant select, insert, update, delete on table estado, municipio, parroquia, categoria, hito,
    "horarioHito", "hitoCategoria", "actividadCultural", "puntoAnclaje"
    to rol_administrador;


-- permisos sobre las funciones
-- consultas: todos los roles
-- funciones de hitos: institucion y administrador
-- el resto de funciones de escritura: solo el administrador
do $$
declare
    f record;
    r text;
    vConsulta text[] := array['buscarHitos', 'fichaHito', 'consultarZonas', 'consultarCategorias',
                              'consultarActividades', 'consultarAnclajes'];
    vHitos text[] := array['registrarHito', 'actualizarHito', 'eliminarHito',
                           'agregarCategoriaHito', 'quitarCategoriaHito', 'cambiarHorarioHito'];
    vAdmin text[] := array['registrarZona', 'actualizarZona', 'eliminarZona',
                           'registrarCategoria', 'actualizarCategoria', 'eliminarCategoria',
                           'registrarActividad', 'actualizarActividad', 'eliminarActividad',
                           'registrarAnclaje', 'actualizarAnclaje', 'eliminarAnclaje'];
    vRoles text[];
begin
    for f in
        select p.oid::regprocedure as firma, p.proname::text as nombre
        from pg_proc p
        join pg_namespace n on n.oid = p.pronamespace
        where n.nspname = 'public'
        and p.proname::text = any (vConsulta || vHitos || vAdmin)
    loop
        -- se quita el permiso general y se da solo a quien corresponde
        execute format('revoke execute on function %s from public', f.firma);

        -- la pagina web usa anon y authenticated, se mantienen para que siga funcionando
        execute format('grant execute on function %s to anon, authenticated', f.firma);

        if f.nombre = any (vConsulta) then
            vRoles := array['rol_visitante', 'rol_guia', 'rol_comercio', 'rol_institucion', 'rol_administrador'];
        elsif f.nombre = any (vHitos) then
            vRoles := array['rol_institucion', 'rol_administrador'];
        else
            vRoles := array['rol_administrador'];
        end if;

        foreach r in array vRoles loop
            execute format('grant execute on function %s to %I', f.firma, r);
        end loop;
    end loop;
end
$$;
