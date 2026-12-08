import { supabase } from './supabaseClient.js';

// Crear ruta fija o dinamica completa con etapas y categorias (HU-29, HU-30)
export async function crearRutaCompleta({
  estado,
  municipio,
  nombreRuta,
  duracion,
  horarioInicio,
  nivelDificultad,
  tipoRuta,
  tipoDoc = null,
  numDoc = null,
  etapas = [],
  categorias = [],
  preferencias = []
}) {
  const { data, error } = await supabase.rpc('sp_crear_ruta_completa', {
    p_estado: estado,
    p_municipio: municipio,
    p_nombre_ruta: nombreRuta,
    p_duracion: duracion,
    p_horario_inicio: horarioInicio,
    p_nivel_dificultad: nivelDificultad,
    p_tipo_ruta: tipoRuta,
    p_tipo_doc: tipoDoc,
    p_num_doc: numDoc,
    p_etapas: etapas,
    p_categorias: categorias,
    p_preferencias: preferencias
  });

  if (error) {
    return { ok: false, mensaje: error.message };
  }

  return { ok: true, datos: data };
}

// Consultar ficha detallada de una ruta (HU-32)
export async function consultarRutaDetalle(estado, municipio, nombreRuta) {
  const { data, error } = await supabase.rpc('fn_consultar_ruta_detalle', {
    p_estado: estado,
    p_municipio: municipio,
    p_nombre_ruta: nombreRuta
  });

  if (error) {
    return { ok: false, mensaje: error.message };
  }

  return { ok: true, datos: data };
}

// Consultar itinerario paso a paso con tiempos acumulados (HU-32)
export async function consultarItinerarioRuta(estado, municipio, nombreRuta) {
  const { data, error } = await supabase.rpc('fn_itinerario_ruta', {
    p_estado: estado,
    p_municipio: municipio,
    p_nombre_ruta: nombreRuta
  });

  if (error) {
    return { ok: false, mensaje: error.message };
  }

  return { ok: true, datos: data };
}

// Actualizar duracion, horario o dificultad de una ruta (HU-33)
export async function actualizarRuta({
  estado,
  municipio,
  nombreRuta,
  duracion,
  horarioInicio,
  nivelDificultad
}) {
  const { data, error } = await supabase.rpc('sp_actualizar_ruta', {
    p_estado: estado,
    p_municipio: municipio,
    p_nombre_ruta: nombreRuta,
    p_duracion: duracion,
    p_horario_inicio: horarioInicio,
    p_nivel_dificultad: nivelDificultad
  });

  if (error) {
    return { ok: false, mensaje: error.message };
  }

  return { ok: true, datos: data };
}

//  Reemplazar el orden de etapas de una ruta (HU-31)
export async function reemplazarEtapasRuta(estado, municipio, nombreRuta, etapas) {
  const { data, error } = await supabase.rpc('sp_reemplazar_etapas_ruta', {
    p_estado: estado,
    p_municipio: municipio,
    p_nombre_ruta: nombreRuta,
    p_etapas: etapas
  });

  if (error) {
    return { ok: false, mensaje: error.message };
  }

  return { ok: true, datos: data };
}

// Eliminar ruta obsoleta (HU-34)
export async function eliminarRuta(estado, municipio, nombreRuta) {
  const { data, error } = await supabase.rpc('sp_eliminar_ruta', {
    p_estado: estado,
    p_municipio: municipio,
    p_nombre_ruta: nombreRuta
  });

  if (error) {
    return { ok: false, mensaje: error.message };
  }

  return { ok: true, datos: data };
}

// Registrar recorrido de un visitante en una ruta (HU-35)
export async function registrarRecorrido({
  tipoDoc,
  numDoc,
  estadoRuta,
  municipioRuta,
  nombreRuta,
  fecha = new Date().toISOString().split('T')[0],
  estadoRecorrido = 'completado'
}) {
  const { data, error } = await supabase.rpc('sp_registrar_recorrido', {
    p_tipo_doc: tipoDoc,
    p_num_doc: numDoc,
    p_estado_ruta: estadoRuta,
    p_municipio_ruta: municipioRuta,
    p_nombre_ruta: nombreRuta,
    p_fecha: fecha,
    p_estado_recorrido: estadoRecorrido
  });

  if (error) {
    return { ok: false, mensaje: error.message };
  }

  return { ok: true, datos: data };
}

// Marcar un recorrido en curso como completado (HU-35)
export async function completarRecorrido(codigoRecorrido) {
  const { data, error } = await supabase.rpc('sp_completar_recorrido', {
    p_codigo_recorrido: codigoRecorrido
  });

  if (error) {
    return { ok: false, mensaje: error.message };
  }

  return { ok: true, datos: data };
}

// Registrar visita de un visitante a un hito (HU-35)
export async function registrarVisitaHito({
  tipoDoc,
  numDoc,
  estadoHito,
  municipioHito,
  parroquia,
  nombreHito
}) {
  const { data, error } = await supabase.rpc('sp_registrar_visita_hito', {
    p_tipo_doc: tipoDoc,
    p_num_doc: numDoc,
    p_estado_hito: estadoHito,
    p_municipio_hito: municipioHito,
    p_parroquia: parroquia,
    p_nombre_hito: nombreHito
  });

  if (error) {
    return { ok: false, mensaje: error.message };
  }

  return { ok: true, datos: data };
}