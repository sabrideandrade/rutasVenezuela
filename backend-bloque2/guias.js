import { supabase } from './supabaseClient.js';

// Asignar un guia a una ruta (HU-36)
export async function asignarGuiaRuta({
  rtn,
  codigoLicencia,
  estadoRuta,
  municipioRuta,
  nombreRuta
}) {
  const { data, error } = await supabase.rpc('sp_asignar_guia_ruta', {
    p_rtn: rtn,
    p_codigo_licencia: codigoLicencia,
    p_estado_ruta: estadoRuta,
    p_municipio_ruta: municipioRuta,
    p_nombre_ruta: nombreRuta
  });

  if (error) {
    return { ok: false, mensaje: error.message };
  }

  return { ok: true, datos: data };
}

// Consultar los guias disponibles asignados a una ruta (HU-37)
export async function consultarGuiasRuta(estadoRuta, municipioRuta, nombreRuta) {
  const { data, error } = await supabase.rpc('fn_consultar_guias_ruta', {
    p_estado_ruta: estadoRuta,
    p_municipio_ruta: municipioRuta,
    p_nombre_ruta: nombreRuta
  });

  if (error) {
    return { ok: false, mensaje: error.message };
  }

  return { ok: true, datos: data };
}

// Actualizar la asignacion de un guia en una ruta (HU-38)
export async function actualizarGuiaRuta({
  rtnActual,
  licenciaActual,
  rtnNuevo,
  licenciaNueva,
  estadoRuta,
  municipioRuta,
  nombreRuta
}) {
  const { data, error } = await supabase.rpc('sp_actualizar_guia_ruta', {
    p_rtn_actual: rtnActual,
    p_licencia_actual: licenciaActual,
    p_rtn_nuevo: rtnNuevo,
    p_licencia_nueva: licenciaNueva,
    p_estado_ruta: estadoRuta,
    p_municipio_ruta: municipioRuta,
    p_nombre_ruta: nombreRuta
  });

  if (error) {
    return { ok: false, mensaje: error.message };
  }

  return { ok: true, datos: data };
}

// Desvincular un guia de una ruta (HU-39)
export async function desvincularGuiaRuta({
  rtn,
  codigoLicencia,
  estadoRuta,
  municipioRuta,
  nombreRuta
}) {
  const { data, error } = await supabase.rpc('sp_desvincular_guia_ruta', {
    p_rtn: rtn,
    p_codigo_licencia: codigoLicencia,
    p_estado_ruta: estadoRuta,
    p_municipio_ruta: municipioRuta,
    p_nombre_ruta: nombreRuta
  });

  if (error) {
    return { ok: false, mensaje: error.message };
  }

  return { ok: true, datos: data };
}