import { supabase } from './supabaseClient.js';

// Registrar un servicio comercial (HU-44)
export async function crearServicio({
  rif,
  nombreServicio,
  tipologia,
  precio
}) {
  const { data, error } = await supabase.rpc('sp_crear_servicio', {
    p_rif: rif,
    p_nombre_servicio: nombreServicio,
    p_tipologia: tipologia,
    p_precio: precio
  });

  if (error) {
    return { ok: false, mensaje: error.message };
  }

  return { ok: true, datos: data };
}

// Consultar servicios disponibles en una ruta, con filtro opcional por tipologia (HU-45, HU-68-C)
export async function consultarServiciosRuta(
  estadoRuta,
  municipioRuta,
  nombreRuta,
  tipologia = null
) {
  const { data, error } = await supabase.rpc('fn_consultar_servicios_ruta', {
    p_estado_ruta: estadoRuta,
    p_municipio_ruta: municipioRuta,
    p_nombre_ruta: nombreRuta,
    p_tipologia: tipologia
  });

  if (error) {
    return { ok: false, mensaje: error.message };
  }

  return { ok: true, datos: data };
}

// Actualizar tipologia o precio de un servicio (HU-46)
export async function actualizarServicio({
  rif,
  nombreServicio,
  tipologia,
  precio
}) {
  const { data, error } = await supabase.rpc('sp_actualizar_servicio', {
    p_rif: rif,
    p_nombre_servicio: nombreServicio,
    p_tipologia: tipologia,
    p_precio: precio
  });

  if (error) {
    return { ok: false, mensaje: error.message };
  }

  return { ok: true, datos: data };
}

// Eliminar un servicio comercial (HU-47)
export async function eliminarServicio(rif, nombreServicio) {
  const { data, error } = await supabase.rpc('sp_eliminar_servicio', {
    p_rif: rif,
    p_nombre_servicio: nombreServicio
  });

  if (error) {
    return { ok: false, mensaje: error.message };
  }

  return { ok: true, datos: data };
}