import { createClient } from 'https://esm.sh/@supabase/supabase-js@2';

// misma base de datos que usan el bloque 1 y el bloque 2
const urlSupabase = 'https://txigoyvewycbtghmidjj.supabase.co';
const claveSupabase = 'sb_publishable_14vFyoFN9DHmM05uzNBPrA_3cck9HtT';

export const supabase = createClient(urlSupabase, claveSupabase, {
  auth: { persistSession: false, autoRefreshToken: false, detectSessionInUrl: false }
});

// llama una funcion de postgresql y devuelve ok con los datos o el mensaje de error
export async function llamarFuncion(nombre, parametros) {
  const { data, error } = await supabase.rpc(nombre, parametros || {});
  if (error) {
    return { ok: false, mensaje: error.message };
  }
  return { ok: true, datos: data };
}

// ---------- reportes ----------

// incidencias preliminares, activas, criticas y resueltas por via, con sus paradas asociadas
export function reporteIncidenciasVia() {
  return llamarFuncion('fn_reporte_incidencias_via');
}

// paradas por modalidad: disponibilidad, accesibilidad, tarifa y frecuencia promedio
export function reporteParadasModalidad() {
  return llamarFuncion('fn_reporte_paradas_modalidad');
}

// ---------- usuarios ----------

// usuarios de un tipo, para elegir con cual se trabaja en las pantallas
export function usuariosPorTipo(tipo) {
  return llamarFuncion('fn_usuarios_por_tipo', { p_tipo: tipo });
}

// ---------- vias ----------

export function listarVias(p, estadoVia) {
  return llamarFuncion('fn_listar_vias', {
    p_busqueda: p.busqueda,
    p_estado_via: estadoVia || null,
    p_orden: p.orden,
    p_direccion: p.direccion,
    p_limite: p.limite,
    p_pagina: p.pagina
  });
}

export function consultarVia(codigo) {
  return llamarFuncion('fn_consultar_via', { p_codigo_via: codigo });
}

export function crearVia(idUsuario, d) {
  return llamarFuncion('sp_crear_via', {
    p_id_usuario: idUsuario,
    p_codigo_via: d.codigoVia,
    p_nombre_via: d.nombreVia,
    p_tipo_via: d.tipoVia,
    p_condicion_terreno: d.condicionTerreno,
    p_desnivel: d.desnivel,
    p_modos: d.modos,
    p_tramos: d.tramos
  });
}

export function actualizarVia(idUsuario, codigo, d) {
  return llamarFuncion('sp_actualizar_via', {
    p_id_usuario: idUsuario,
    p_codigo_via: codigo,
    p_nombre_via: d.nombreVia,
    p_tipo_via: d.tipoVia,
    p_condicion_terreno: d.condicionTerreno,
    p_desnivel: d.desnivel,
    p_estado_via: d.estadoVia,
    p_modos: d.modos
  });
}

export function reemplazarTramos(idUsuario, codigo, tramos) {
  return llamarFuncion('sp_reemplazar_tramos', { p_id_usuario: idUsuario, p_codigo_via: codigo, p_tramos: tramos });
}

export function eliminarVia(idUsuario, codigo) {
  return llamarFuncion('sp_eliminar_via', { p_id_usuario: idUsuario, p_codigo_via: codigo });
}

// ---------- paradas ----------

export function listarParadas(p, modalidad, disponibilidad) {
  return llamarFuncion('fn_listar_paradas', {
    p_busqueda: p.busqueda,
    p_modalidad: modalidad || null,
    p_disponibilidad: disponibilidad || null,
    p_orden: p.orden,
    p_direccion: p.direccion,
    p_limite: p.limite,
    p_pagina: p.pagina
  });
}

export function consultarParada(codigo) {
  return llamarFuncion('fn_consultar_parada', { p_codigo_oficial: codigo });
}

export function crearParada(idUsuario, d) {
  return llamarFuncion('sp_crear_parada', {
    p_id_usuario: idUsuario,
    p_codigo_oficial: d.codigoOficial,
    p_nombre_parada: d.nombreParada,
    p_modalidad: d.modalidadTrans,
    p_tarifa: d.tarifaBasica,
    p_nivel_accesibilidad: d.nivelAccesibilidad,
    p_frecuencia: d.frecuenciaPaso,
    p_capacidad: d.capacidadAforo,
    p_latitud: d.latitud,
    p_longitud: d.longitud,
    p_elevacion: d.elevacion,
    p_altura_estructura: d.alturaEstructura,
    p_vias: d.vias,
    p_horarios: d.horarios,
    p_equipamiento: d.equipamiento
  });
}

export function actualizarParada(idUsuario, codigo, d) {
  return llamarFuncion('sp_actualizar_parada', {
    p_id_usuario: idUsuario,
    p_codigo_oficial: codigo,
    p_nombre_parada: d.nombreParada,
    p_modalidad: d.modalidadTrans,
    p_tarifa: d.tarifaBasica,
    p_nivel_accesibilidad: d.nivelAccesibilidad,
    p_disponibilidad: d.disponibilidadOperativa,
    p_frecuencia: d.frecuenciaPaso,
    p_capacidad: d.capacidadAforo,
    p_latitud: d.latitud,
    p_longitud: d.longitud,
    p_elevacion: d.elevacion,
    p_altura_estructura: d.alturaEstructura,
    p_vias: d.vias,
    p_horarios: d.horarios,
    p_equipamiento: d.equipamiento
  });
}

export function eliminarParada(idUsuario, codigo) {
  return llamarFuncion('sp_eliminar_parada', { p_id_usuario: idUsuario, p_codigo_oficial: codigo });
}

// ---------- incidencias ----------

export function listarIncidencias(idUsuario, p, f) {
  return llamarFuncion('fn_listar_incidencias', {
    p_id_usuario: idUsuario,
    p_busqueda: p.busqueda,
    p_estado_confirmacion: f.confirmacion || null,
    p_estado_reporte: f.reporte || null,
    p_severidad: f.severidad || null,
    p_codigo_via: null,
    p_orden: p.orden,
    p_direccion: p.direccion,
    p_limite: p.limite,
    p_pagina: p.pagina
  });
}

export function consultarIncidencia(numero) {
  return llamarFuncion('fn_consultar_incidencia', { p_numero: numero });
}

export function reportarIncidencia(idUsuario, d) {
  return llamarFuncion('sp_reportar_incidencia', {
    p_id_usuario: idUsuario,
    p_tipo_incidencia: d.tipoIncidencia,
    p_fecha_estimada_resolucion: d.fechaEstimada,
    p_narrativa: d.narrativa,
    p_severidad: d.severidad,
    p_codigo_via: d.codigoVia || null,
    p_numero_tramo: d.numeroTramo || null,
    p_estado_hito: d.hito ? d.hito.nombreEstado : null,
    p_municipio_hito: d.hito ? d.hito.nombreMunicipio : null,
    p_parroquia: d.hito ? d.hito.nombreParroquia : null,
    p_nombre_hito: d.hito ? d.hito.nombreHito : null,
    p_fecha_deteccion: d.fechaDeteccion
  });
}

export function actualizarIncidencia(idUsuario, numero, d) {
  return llamarFuncion('sp_actualizar_incidencia', {
    p_id_usuario: idUsuario,
    p_numero: numero,
    p_tipo_incidencia: d.tipoIncidencia,
    p_narrativa: d.narrativa,
    p_severidad: d.severidad,
    p_fecha_estimada_resolucion: d.fechaEstimada
  });
}

export function eliminarIncidencia(idUsuario, numero) {
  return llamarFuncion('sp_eliminar_incidencia', { p_id_usuario: idUsuario, p_numero: numero });
}

export function confirmarIncidencia(idUsuario, numero, severidad) {
  return llamarFuncion('sp_confirmar_incidencia', { p_id_usuario: idUsuario, p_numero: numero, p_severidad: severidad || null });
}

export function prorrogarIncidencia(idUsuario, numero, nuevaFecha, justificacion) {
  return llamarFuncion('sp_prorrogar_incidencia', {
    p_id_usuario: idUsuario, p_numero: numero, p_nueva_fecha: nuevaFecha, p_justificacion: justificacion
  });
}

export function cerrarIncidencia(idUsuario, numero) {
  return llamarFuncion('sp_cerrar_incidencia', { p_id_usuario: idUsuario, p_numero: numero });
}

export function incidenciasVencidas(idUsuario) {
  return llamarFuncion('fn_incidencias_vencidas', { p_id_usuario: idUsuario });
}

// ---------- consulta 6 ----------

export function paradasPorRuta(estado, municipio, ruta) {
  return llamarFuncion('fn_paradas_por_ruta', { p_estado: estado, p_municipio: municipio, p_ruta: ruta });
}
