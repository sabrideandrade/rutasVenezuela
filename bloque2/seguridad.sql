-- 1. CREACIÓN DE ROLES DEL NEGOCIO (Idempotente)

do $$
begin
    if not exists (select 1 from pg_roles where rolname = 'rol_visitante') then
        create role rol_visitante nologin;
    end if;

    if not exists (select 1 from pg_roles where rolname = 'rol_guia') then
        create role rol_guia nologin;
    end if;

    if not exists (select 1 from pg_roles where rolname = 'rol_comercio') then
        create role rol_comercio nologin;
    end if;

    if not exists (select 1 from pg_roles where rolname = 'rol_institucion') then
        create role rol_institucion nologin;
    end if;

    if not exists (select 1 from pg_roles where rolname = 'rol_administrador') then
        create role rol_administrador nologin;
    end if;
end;
$$;

-- 2. REVOCACIÓN DE PRIVILEGIOS POR DEFECTO AL ROL PUBLIC (Principio de mínimo privilegio)

revoke all on schema public from public;
grant usage on schema public to rol_visitante, rol_guia, rol_comercio, rol_institucion, rol_administrador;


-- 3. PRIVILEGIOS SOBRE OBJETOS DEL BLOQUE 2 (Rutas, Guías, Evaluaciones, Credenciales)


-- 3.1 ROL VISITANTE:
-- Consulta catálogos, crea rutas dinámicas, registra recorridos/visitas,
-- publica evaluaciones (sin UPDATE ni DELETE) y adquiere/cancela credenciales (sin DELETE).
grant select on
    ruta, "rutaFija", "rutaDinamica", "preferenciaTransporte", tematica,
    "guiaRuta", "especialidadGuia", "idiomaGuia", etapa,
    recorrido, "visitaHito", evaluacion, servicio,
    experiencia, "experienciaHito", "experienciaServicio", credencial
to rol_visitante;

grant insert, update, delete on
    ruta, "rutaDinamica", "preferenciaTransporte", tematica, etapa
to rol_visitante;

grant insert, update on recorrido to rol_visitante;
grant insert on "visitaHito" to rol_visitante;
grant insert on evaluacion to rol_visitante;          -- Inmutable: sin UPDATE ni DELETE
grant insert, update on credencial to rol_visitante;  -- Comprobante: sin DELETE

grant execute on procedure sp_crear_ruta_completa(
    varchar, varchar, varchar, numeric, time, varchar, varchar, varchar, varchar, jsonb, text[], text[]
) to rol_visitante;
grant execute on function fn_itinerario_ruta(varchar, varchar, varchar) to rol_visitante;

-- 3.2 ROL GUÍA:
-- Gestiona rutas fijas y sus etapas, actualiza su perfil de idiomas/especialidades,
-- consulta recorridos/experiencias y valida credenciales digitales.
grant select on
    ruta, "rutaFija", "rutaDinamica", "preferenciaTransporte", tematica,
    "guiaRuta", "especialidadGuia", "idiomaGuia", etapa,
    recorrido, evaluacion, servicio, experiencia,
    "experienciaHito", "experienciaServicio", credencial
to rol_guia;

grant insert, update, delete on
    ruta, "rutaFija", tematica, "guiaRuta", etapa,
    "especialidadGuia", "idiomaGuia"
to rol_guia;

grant update on credencial to rol_guia;               -- Solo cambia estado a 'canjeado'

grant execute on procedure sp_crear_ruta_completa(
    varchar, varchar, varchar, numeric, time, varchar, varchar, varchar, varchar, jsonb, text[], text[]
) to rol_guia;
grant execute on procedure sp_canjear_credencial(varchar, integer) to rol_guia;
grant execute on function fn_itinerario_ruta(varchar, varchar, varchar) to rol_guia;

-- 3.3 ROL COMERCIO:
-- Gestiona su catálogo de servicios y experiencias promocionales,
-- consulta rutas/evaluaciones y valida credenciales de sus servicios.
grant select on
    ruta, "rutaFija", tematica, "guiaRuta", etapa,
    evaluacion, servicio, experiencia,
    "experienciaHito", "experienciaServicio", credencial
to rol_comercio;

grant insert, update, delete on
    servicio, experiencia, "experienciaHito", "experienciaServicio"
to rol_comercio;

grant update on credencial to rol_comercio;           -- Solo cambia estado a 'canjeado'

grant execute on procedure sp_canjear_credencial(varchar, integer) to rol_comercio;
grant execute on function fn_itinerario_ruta(varchar, varchar, varchar) to rol_comercio;

-- 3.4 ROL INSTITUCIÓN:
-- Supervisa calidad, seguridad, rutas y ejecuta reportes estratégicos (REP04).
grant select on
    ruta, "rutaFija", "rutaDinamica", "preferenciaTransporte", tematica,
    "guiaRuta", "especialidadGuia", "idiomaGuia", etapa,
    recorrido, "visitaHito", evaluacion, servicio,
    experiencia, "experienciaHito", "experienciaServicio", credencial
to rol_institucion;

grant execute on function fn_itinerario_ruta(varchar, varchar, varchar) to rol_institucion;
grant execute on function fn_ranking_rutas(varchar, varchar, integer) to rol_institucion;

-- 3.5 ROL ADMINISTRADOR:
-- Control operativo total, depuración de reseñas fraudulentas (HU-43) y reportes.
grant select, insert, update, delete on
    ruta, "rutaFija", "rutaDinamica", "preferenciaTransporte", tematica,
    "guiaRuta", "especialidadGuia", "idiomaGuia", etapa,
    recorrido, "visitaHito", servicio,
    experiencia, "experienciaHito", "experienciaServicio"
to rol_administrador;

grant select, delete on evaluacion to rol_administrador; -- HU-43: elimina reseña fraudulenta, sin UPDATE
grant select, update on credencial to rol_administrador; -- Sin DELETE por regla financiera

grant execute on all procedures in schema public to rol_administrador;
grant execute on all functions in schema public to rol_administrador;


-- 4. PRIVILEGIOS SOBRE TABLAS DE APOYO Y BLOQUES 1 Y 3 (Condicional seguro)

do $$
declare
    v_tabla text;
    v_tablas_lectura text[] := array[
        'usuario', 'visitante', 'guia', 'comercio', 'institucion', 'administrador',
        'estado', 'municipio', 'parroquia', 'categoria', 'hito', 'horarioHito',
        'hitoCategoria', 'actividadCultural', 'puntoAnclaje',
        'via', 'tramo', 'paradaTransporte', 'incidencia'
    ];
begin
    foreach v_tabla in array v_tablas_lectura
    loop
        if exists (
            select 1 from information_schema.tables
            where table_schema = 'public' and table_name = v_tabla
        ) then
            execute format(
                'grant select on table %I to rol_visitante, rol_guia, rol_comercio, rol_institucion, rol_administrador;',
                v_tabla
            );
        end if;
    end loop;
end;
$$;


-- 5. CUENTAS DE USUARIO DE BASE DE DATOS Y ASIGNACIÓN DE ROLES (DCL)

do $$
begin
    if not exists (select 1 from pg_roles where rolname = 'usr_visitante_demo') then
        create user usr_visitante_demo with password 'Visitante_RV_2026!';
    end if;

    if not exists (select 1 from pg_roles where rolname = 'usr_guia_demo') then
        create user usr_guia_demo with password 'Guia_RV_2026!';
    end if;

    if not exists (select 1 from pg_roles where rolname = 'usr_comercio_demo') then
        create user usr_comercio_demo with password 'Comercio_RV_2026!';
    end if;

    if not exists (select 1 from pg_roles where rolname = 'usr_institucion_demo') then
        create user usr_institucion_demo with password 'Institucion_RV_2026!';
    end if;

    if not exists (select 1 from pg_roles where rolname = 'usr_admin_demo') then
        create user usr_admin_demo with password 'Admin_RV_2026!';
    end if;
end;
$$;

grant rol_visitante     to usr_visitante_demo;
grant rol_guia          to usr_guia_demo;
grant rol_comercio      to usr_comercio_demo;
grant rol_institucion   to usr_institucion_demo;
grant rol_administrador to usr_admin_demo;
