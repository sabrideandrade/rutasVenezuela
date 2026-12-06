import { supabase } from './supabaseClient.js';

async function llamar(nombreFuncion, parametros) {
  const { data, error } = await supabase.rpc(nombreFuncion, parametros);

  if (error) {
    return { ok: false, mensaje: error.message };
  }

  return { ok: true, datos: data };
}

// Reportar una incidencia sobre un tramo de via o sobre un hito (uno de los dos).
// Si reporta un visitante o un guia queda preliminar; si reporta una
// institucion queda confirmada y activa (RR-66, RR-67)
export async function reportarIncidencia({
  idUsuario,
  tipoIncidencia,
  fechaEstimadaResolucion,
  narrativa,
  severidad,
  codigoVia = null,
  numeroTramo = null,
  estadoHito = null,
  municipioHito = null,
  parroquia = null,
  nombreHito = null
}) {
  return llamar('sp_reportar_incidencia', {
    p_id_usuario: idUsuario,
    p_tipo_incidencia: tipoIncidencia,
    p_fecha_estimada_resolucion: fechaEstimadaResolucion,
    p_narrativa: narrativa,
    p_severidad: severidad,
    p_codigo_via: codigoVia,
    p_numero_tramo: numeroTramo,
    p_estado_hito: estadoHito,
    p_municipio_hito: municipioHito,
    p_parroquia: parroquia,
    p_nombre_hito: nombreHito
  });
}

// Listado con buscador, filtros, ordenamiento por columna y paginado.
// Visitantes y guias ven las confirmadas y sus propios reportes;
// instituciones y administradores ven todas
export async function listarIncidencias({
  idUsuario = null,
  busqueda = null,
  estadoConfirmacion = null,
  estadoReporte = null,
  severidad = null,
  codigoVia = null,
  orden = 'numeroReporte',
  direccion = 'desc',
  limite = 10,
  pagina = 1
} = {}) {
  const resultado = await llamar('fn_listar_incidencias', {
    p_id_usuario: idUsuario,
    p_busqueda: busqueda,
    p_estado_confirmacion: estadoConfirmacion,
    p_estado_reporte: estadoReporte,
    p_severidad: severidad,
    p_codigo_via: codigoVia,
    p_orden: orden,
    p_direccion: direccion,
    p_limite: limite,
    p_pagina: pagina
  });

  if (!resultado.ok) return resultado;

  const total = resultado.datos.length > 0 ? resultado.datos[0].totalRegistros : 0;
  return {
    ok: true,
    datos: resultado.datos,
    paginacion: { pagina, limite, total, paginas: Math.ceil(total / limite) }
  };
}

// Ficha de una incidencia con sus prorrogas
export async function consultarIncidencia(numeroReporte) {
  return llamar('fn_consultar_incidencia', { p_numero: numeroReporte });
}

// Quien reporto puede corregir su reporte mientras siga preliminar
export async function actualizarIncidencia({
  idUsuario,
  numeroReporte,
  tipoIncidencia = null,
  narrativa = null,
  severidad = null,
  fechaEstimadaResolucion = null
}) {
  return llamar('sp_actualizar_incidencia', {
    p_id_usuario: idUsuario,
    p_numero: numeroReporte,
    p_tipo_incidencia: tipoIncidencia,
    p_narrativa: narrativa,
    p_severidad: severidad,
    p_fecha_estimada_resolucion: fechaEstimadaResolucion
  });
}

// Retirar un reporte preliminar (quien lo reporto) o cualquier reporte (administrador)
export async function eliminarIncidencia(idUsuario, numeroReporte) {
  return llamar('sp_eliminar_incidencia', {
    p_id_usuario: idUsuario,
    p_numero: numeroReporte
  });
}

// Una institucion confirma el reporte y ratifica la severidad (RR-67)
export async function confirmarIncidencia(idUsuario, numeroReporte, severidad = null) {
  return llamar('sp_confirmar_incidencia', {
    p_id_usuario: idUsuario,
    p_numero: numeroReporte,
    p_severidad: severidad
  });
}

// Una institucion prorroga la fecha de resolucion con justificacion (RR-68, RR-70)
export async function prorrogarIncidencia({ idUsuario, numeroReporte, nuevaFecha, justificacion }) {
  return llamar('sp_prorrogar_incidencia', {
    p_id_usuario: idUsuario,
    p_numero: numeroReporte,
    p_nueva_fecha: nuevaFecha,
    p_justificacion: justificacion
  });
}

// Cierre formal, exclusivo de la autoridad institucional (RR-69)
export async function cerrarIncidencia(idUsuario, numeroReporte) {
  return llamar('sp_cerrar_incidencia', {
    p_id_usuario: idUsuario,
    p_numero: numeroReporte
  });
}
