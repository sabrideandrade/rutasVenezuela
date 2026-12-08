import { supabase } from './supabaseClient.js';

// Registrar evaluacion de una ruta recorrida (HU-40)
export async function registrarEvaluacionRuta({
  tipoDoc,
  numDoc,
  estadoRuta,
  municipioRuta,
  nombreRuta,
  calificacion,
  indiceSeguridad,
  opinion
}) {
  const { data, error } = await supabase.rpc('sp_registrar_evaluacion_ruta', {
    p_tipo_doc: tipoDoc,
    p_num_doc: numDoc,
    p_estado_ruta: estadoRuta,
    p_municipio_ruta: municipioRuta,
    p_nombre_ruta: nombreRuta,
    p_calificacion: calificacion,
    p_indice_seguridad: indiceSeguridad,
    p_opinion: opinion
  });

  if (error) {
    return { ok: false, mensaje: error.message };
  }

  return { ok: true, datos: data };
}

// Registrar evaluacion de un hito visitado (HU-41)
export async function registrarEvaluacionHito({
  tipoDoc,
  numDoc,
  estadoHito,
  municipioHito,
  parroquia,
  nombreHito,
  calificacion,
  indiceSeguridad,
  opinion
}) {
  const { data, error } = await supabase.rpc('sp_registrar_evaluacion_hito', {
    p_tipo_doc: tipoDoc,
    p_num_doc: numDoc,
    p_estado_hito: estadoHito,
    p_municipio_hito: municipioHito,
    p_parroquia: parroquia,
    p_nombre_hito: nombreHito,
    p_calificacion: calificacion,
    p_indice_seguridad: indiceSeguridad,
    p_opinion: opinion
  });

  if (error) {
    return { ok: false, mensaje: error.message };
  }

  return { ok: true, datos: data };
}

// Consultar opiniones y promedios de una ruta o hito (HU-42)
export async function consultarEvaluaciones({
  tipoObjetivo,
  estado,
  municipio,
  nombreObjetivo,
  parroquia = null
}) {
  const { data, error } = await supabase.rpc('fn_consultar_evaluaciones', {
    p_tipo_objetivo: tipoObjetivo,
    p_estado: estado,
    p_municipio: municipio,
    p_nombre_obj: nombreObjetivo,
    p_parroquia: parroquia
  });

  if (error) {
    return { ok: false, mensaje: error.message };
  }

  return { ok: true, datos: data };
}

// Eliminar una resena por moderacion administrativa (HU-43)
export async function eliminarEvaluacion(codigoResena) {
  const { data, error } = await supabase.rpc('sp_eliminar_evaluacion', {
    p_codigo_resena: codigoResena
  });

  if (error) {
    return { ok: false, mensaje: error.message };
  }

  return { ok: true, datos: data };
}