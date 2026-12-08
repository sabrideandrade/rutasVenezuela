-- DCL: Roles, Cuentas y Privilegios por Actor
-- LIMPIEZA SEGURA DE PRIVILEGIOS, ROLES Y CUENTAS DE APLICACION
do $$
declare
    v_rol text;
    v_roles text[] := array[
        'usr_visitante_app', 'usr_guia_app', 'usr_comercio_app',
        'usr_institucion_app', 'usr_admin_app',
        'rol_visitante', 'rol_guia', 'rol_comercio',
        'rol_institucion', 'rol_administrador'
    ];
begin
    foreach v_rol in array v_roles loop
        if exists (select 1 from pg_roles where rolname = v_rol) then
            execute format('revoke all privileges on all tables in schema public from %I', v_rol);
            execute format('revoke all privileges on all sequences in schema public from %I', v_rol);
            execute format('revoke all privileges on all functions in schema public from %I', v_rol);
            execute format('revoke usage on schema public from %I', v_rol);
            begin
                execute format('grant %I to current_user', v_rol);
                execute format('drop owned by %I', v_rol);
                execute format('drop role %I', v_rol);
            exception when others then
                null;
            end;
        end if;
    end loop;
end
$$;

-- CREACION DE ROLES POR ACTOR DE NEGOCIO
do $$
declare
    v_rol text;
    v_roles_negocio text[] := array[
        'rol_visitante', 'rol_guia', 'rol_comercio',
        'rol_institucion', 'rol_administrador'
    ];
begin
    foreach v_rol in array v_roles_negocio loop
        if not exists (select 1 from pg_roles where rolname = v_rol) then
            execute format('create role %I nologin', v_rol);
        end if;
    end loop;
end
$$;

grant usage on schema public to rol_visitante, rol_guia, rol_comercio, rol_institucion, rol_administrador;
grant usage, select on all sequences in schema public to rol_visitante, rol_guia, rol_comercio, rol_institucion, rol_administrador;

--PRIVILEGIOS SOBRE OBJETOS: ROL_VISITANTE
grant select on table estado, municipio, parroquia, categoria, hito, "horarioHito", "hitoCategoria", "actividadCultural", "puntoAnclaje", via, "paradaTransporte" to rol_visitante;
grant select on table guia, "especialidadGuia", "idiomaGuia", "guiaRuta", "rutaFija", comercio, "horarioComercio", servicio, experiencia, "experienciaHito", "experienciaServicio" to rol_visitante;
grant select, insert, update on table usuario, visitante to rol_visitante;
grant select, insert, update, delete on table "nombreVisitante", "apellidoVisitante", "accesibilidadVisitante" to rol_visitante;
grant select, insert, update, delete on table ruta, "rutaDinamica", "preferenciaTransporte", "categoriaTematica", etapa to rol_visitante;
grant select, insert, update on table recorrido to rol_visitante;
grant select, insert on table "visitaHito" to rol_visitante;
grant select, insert on table evaluacion to rol_visitante;
grant select, insert on table credencial to rol_visitante;
grant update ("estadoPase") on table credencial to rol_visitante;

grant execute on function sp_crear_ruta_completa(varchar, varchar, varchar, integer, time, varchar, varchar, varchar, varchar, jsonb, text[], text[]) to rol_visitante;
grant execute on function fn_buscar_rutas(varchar, varchar, varchar, varchar, varchar, varchar, varchar, varchar, integer, integer) to rol_visitante;
grant execute on function fn_consultar_ruta_detalle(varchar, varchar, varchar) to rol_visitante;
grant execute on function fn_itinerario_ruta(varchar, varchar, varchar) to rol_visitante;
grant execute on function sp_registrar_recorrido(varchar, varchar, varchar, varchar, varchar, date, varchar) to rol_visitante;
grant execute on function sp_completar_recorrido(integer) to rol_visitante;
grant execute on function sp_registrar_visita_hito(varchar, varchar, varchar, varchar, varchar, varchar, timestamp) to rol_visitante;
grant execute on function fn_consultar_guias_ruta(varchar, varchar, varchar) to rol_visitante;
grant execute on function sp_registrar_evaluacion_ruta(varchar, varchar, varchar, varchar, varchar, integer, integer, text) to rol_visitante;
grant execute on function sp_registrar_evaluacion_hito(varchar, varchar, varchar, varchar, varchar, varchar, integer, integer, text) to rol_visitante;
grant execute on function fn_consultar_evaluaciones(varchar, varchar, varchar, varchar, varchar) to rol_visitante;
grant execute on function fn_consultar_servicios_ruta(varchar, varchar, varchar, varchar) to rol_visitante;
grant execute on function fn_consultar_experiencias_vigentes(varchar, varchar, varchar) to rol_visitante;
grant execute on function sp_adquirir_credencial(varchar, date, time, numeric, integer, time, time, varchar, varchar, varchar, varchar, varchar, varchar, varchar, varchar) to rol_visitante;
grant execute on function fn_consultar_credencial(varchar) to rol_visitante;
grant execute on function sp_cancelar_credencial(varchar) to rol_visitante;

-- PRIVILEGIOS SOBRE OBJETOS: ROL_GUIA
grant select on table estado, municipio, parroquia, categoria, hito, "horarioHito", "hitoCategoria", via, "paradaTransporte" to rol_guia;
grant select on table recorrido, evaluacion, experiencia, "experienciaHito", "experienciaServicio", credencial to rol_guia;
grant update ("estadoPase", "idUsuarioValida", "fechaHoraCanje") on table credencial to rol_guia;
grant select, insert, update on table usuario, guia to rol_guia;
grant select, insert, update, delete on table "especialidadGuia", "idiomaGuia" to rol_guia;
grant select, insert, update on table ruta to rol_guia;
grant select, insert on table "rutaFija" to rol_guia;
grant select, insert, update, delete on table "categoriaTematica", etapa to rol_guia;
grant select, insert, delete on table "guiaRuta" to rol_guia;

grant execute on function sp_crear_ruta_completa(varchar, varchar, varchar, integer, time, varchar, varchar, varchar, varchar, jsonb, text[], text[]) to rol_guia;
grant execute on function sp_actualizar_ruta(varchar, varchar, varchar, integer, time, varchar) to rol_guia;
grant execute on function sp_reemplazar_etapas_ruta(varchar, varchar, varchar, jsonb) to rol_guia;
grant execute on function sp_canjear_credencial(varchar, integer) to rol_guia;
grant execute on function fn_consultar_credencial(varchar) to rol_guia;
grant execute on function fn_buscar_rutas(varchar, varchar, varchar, varchar, varchar, varchar, varchar, varchar, integer, integer) to rol_guia;
grant execute on function fn_consultar_ruta_detalle(varchar, varchar, varchar) to rol_guia;
grant execute on function fn_itinerario_ruta(varchar, varchar, varchar) to rol_guia;
grant execute on function fn_consultar_guias_ruta(varchar, varchar, varchar) to rol_guia;
grant execute on function fn_consultar_evaluaciones(varchar, varchar, varchar, varchar, varchar) to rol_guia;
grant execute on function fn_consultar_experiencias_vigentes(varchar, varchar, varchar) to rol_guia;

-- PRIVILEGIOS SOBRE OBJETOS: ROL_COMERCIO
grant select on table estado, municipio, parroquia, categoria, hito, ruta, "rutaFija", etapa, guia, "guiaRuta", evaluacion, credencial to rol_comercio;
grant update ("estadoPase", "idUsuarioValida", "fechaHoraCanje") on table credencial to rol_comercio;
grant select, insert, update on table usuario, comercio to rol_comercio;
grant select, insert, update, delete on table "horarioComercio" to rol_comercio;
grant select, insert, update, delete on table servicio, experiencia, "experienciaHito", "experienciaServicio" to rol_comercio;

grant execute on function sp_crear_servicio(varchar, varchar, varchar, numeric) to rol_comercio;
grant execute on function sp_actualizar_servicio(varchar, varchar, varchar, numeric) to rol_comercio;
grant execute on function sp_eliminar_servicio(varchar, varchar) to rol_comercio;
grant execute on function fn_consultar_servicios_ruta(varchar, varchar, varchar, varchar) to rol_comercio;
grant execute on function sp_crear_experiencia(varchar, date, text, numeric, integer, numeric, date, varchar, varchar, varchar, varchar, varchar, varchar, varchar, jsonb, text[]) to rol_comercio;
grant execute on function sp_vincular_hito_experiencia(varchar, date, varchar, varchar, varchar, varchar) to rol_comercio;
grant execute on function sp_vincular_servicio_experiencia(varchar, date, varchar, varchar) to rol_comercio;
grant execute on function fn_consultar_experiencias_vigentes(varchar, varchar, varchar) to rol_comercio;
grant execute on function sp_actualizar_experiencia(varchar, date, text, numeric, integer, numeric, date) to rol_comercio;
grant execute on function sp_eliminar_experiencia(varchar, date) to rol_comercio;
grant execute on function sp_canjear_credencial(varchar, integer) to rol_comercio;
grant execute on function fn_consultar_credencial(varchar) to rol_comercio;
grant execute on function fn_buscar_rutas(varchar, varchar, varchar, varchar, varchar, varchar, varchar, varchar, integer, integer) to rol_comercio;
grant execute on function fn_consultar_ruta_detalle(varchar, varchar, varchar) to rol_comercio;
grant execute on function fn_itinerario_ruta(varchar, varchar, varchar) to rol_comercio;

-- PRIVILEGIOS SOBRE OBJETOS: ROL_INSTITUCION
grant select on table estado, municipio, parroquia, categoria, ruta, "rutaFija", "rutaDinamica", etapa, recorrido, evaluacion, guia to rol_institucion;
grant select, insert, update, delete on table hito, "horarioHito", "hitoCategoria" to rol_institucion;
grant select, insert, update on table via, "paradaTransporte" to rol_institucion;
grant select, insert, update on table usuario, institucion to rol_institucion;
grant select, insert, update, delete on table competencia to rol_institucion;

grant execute on function fn_buscar_rutas(varchar, varchar, varchar, varchar, varchar, varchar, varchar, varchar, integer, integer) to rol_institucion;
grant execute on function fn_consultar_ruta_detalle(varchar, varchar, varchar) to rol_institucion;
grant execute on function fn_itinerario_ruta(varchar, varchar, varchar) to rol_institucion;
grant execute on function fn_consultar_guias_ruta(varchar, varchar, varchar) to rol_institucion;
grant execute on function fn_consultar_evaluaciones(varchar, varchar, varchar, varchar, varchar) to rol_institucion;
grant execute on function fn_ranking_rutas(varchar, varchar, integer) to rol_institucion;

-- PRIVILEGIOS SOBRE OBJETOS: ROL_ADMINISTRADOR
grant select, insert, update, delete on table usuario, visitante, "nombreVisitante", "apellidoVisitante", "accesibilidadVisitante", comercio, "horarioComercio", guia, "especialidadGuia", "idiomaGuia", institucion, competencia, administrador, "nombreAdministrador", "apellidoAdministrador" to rol_administrador;
grant select, insert, update, delete on table estado, municipio, parroquia, categoria, hito, "horarioHito", "hitoCategoria", "actividadCultural", "puntoAnclaje", via, "paradaTransporte" to rol_administrador;
grant select, insert, update, delete on table ruta, "rutaFija", "categoriaTematica", "guiaRuta", etapa to rol_administrador;
grant select, update, delete on table "rutaDinamica", "preferenciaTransporte" to rol_administrador;
grant select on table recorrido, "visitaHito", servicio, experiencia, "experienciaHito", "experienciaServicio", credencial to rol_administrador;
grant select, delete on table evaluacion to rol_administrador;

grant execute on function sp_crear_ruta_completa(varchar, varchar, varchar, integer, time, varchar, varchar, varchar, varchar, jsonb, text[], text[]) to rol_administrador;
grant execute on function sp_actualizar_ruta(varchar, varchar, varchar, integer, time, varchar) to rol_administrador;
grant execute on function sp_reemplazar_etapas_ruta(varchar, varchar, varchar, jsonb) to rol_administrador;
grant execute on function sp_eliminar_ruta(varchar, varchar, varchar) to rol_administrador;
grant execute on function sp_asignar_guia_ruta(varchar, varchar, varchar, varchar, varchar) to rol_administrador;
grant execute on function fn_consultar_guias_ruta(varchar, varchar, varchar) to rol_administrador;
grant execute on function sp_actualizar_guia_ruta(varchar, varchar, varchar, varchar, varchar, varchar, varchar) to rol_administrador;
grant execute on function sp_desvincular_guia_ruta(varchar, varchar, varchar, varchar, varchar) to rol_administrador;
grant execute on function sp_eliminar_evaluacion(integer) to rol_administrador;
grant execute on function fn_consultar_evaluaciones(varchar, varchar, varchar, varchar, varchar) to rol_administrador;
grant execute on function fn_buscar_rutas(varchar, varchar, varchar, varchar, varchar, varchar, varchar, varchar, integer, integer) to rol_administrador;
grant execute on function fn_consultar_ruta_detalle(varchar, varchar, varchar) to rol_administrador;
grant execute on function fn_itinerario_ruta(varchar, varchar, varchar) to rol_administrador;
grant execute on function fn_ranking_rutas(varchar, varchar, integer) to rol_administrador;

-- CREACION O ACTUALIZACION DE CUENTAS DE CONEXION POR ROL
do $$
begin
    if not exists (select 1 from pg_roles where rolname = 'usr_visitante_app') then
        create role usr_visitante_app with login password 'RutasVis2026#';
    else
        alter role usr_visitante_app with login password 'RutasVis2026#';
    end if;

    if not exists (select 1 from pg_roles where rolname = 'usr_guia_app') then
        create role usr_guia_app with login password 'RutasGuia2026#';
    else
        alter role usr_guia_app with login password 'RutasGuia2026#';
    end if;

    if not exists (select 1 from pg_roles where rolname = 'usr_comercio_app') then
        create role usr_comercio_app with login password 'RutasCom2026#';
    else
        alter role usr_comercio_app with login password 'RutasCom2026#';
    end if;

    if not exists (select 1 from pg_roles where rolname = 'usr_institucion_app') then
        create role usr_institucion_app with login password 'RutasInst2026#';
    else
        alter role usr_institucion_app with login password 'RutasInst2026#';
    end if;

    if not exists (select 1 from pg_roles where rolname = 'usr_admin_app') then
        create role usr_admin_app with login password 'RutasAdm2026#';
    else
        alter role usr_admin_app with login password 'RutasAdm2026#';
    end if;
end
$$;

grant rol_visitante to usr_visitante_app;
grant rol_guia to usr_guia_app;
grant rol_comercio to usr_comercio_app;
grant rol_institucion to usr_institucion_app;
grant rol_administrador to usr_admin_app;

-- PERMISOS PARA LA API WEB DE SUPABASE (ANON / AUTHENTICATED)
grant usage on schema public to anon, authenticated;
grant select, insert, update, delete on all tables in schema public to anon, authenticated;
grant usage, select on all sequences in schema public to anon, authenticated;
grant execute on all functions in schema public to anon, authenticated;

-- PERMISOS SOBRE LA VISTA GERENCIAL DE RANKING DE RUTAS
grant select on vw_ranking_rutas to rol_visitante, rol_guia, rol_comercio, rol_institucion, rol_administrador, anon, authenticated;
