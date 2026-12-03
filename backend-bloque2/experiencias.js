import { supabase } from './supabaseClient.js';

// 1. Crear experiencia promocional con hitos y servicios incluidos (HU-44, HU-45)
export async function crearExperiencia({
  titulo,
  fechaActivacion,
  descripcion,
  precioTotal,
  cupoMaximo,
  porcentajeDescuento,
  fechaVencimiento,
  codigoPromocional,
  rif,
  rtn,
  codigoLicencia,
  estadoRuta,
  municipioRuta,
  nombreRuta,
  hitos = [],
  servicios = []
}) {
  const { data, error } = await supabase.rpc('sp_crear_experiencia', {
    p_titulo: titulo,
    p_fecha_activacion: fechaActivacion,
    p_descripcion: descripcion,
    p_precio_total: precioTotal,
    p_cupo_maximo: cupoMaximo,
    p_porcentaje_descuento: porcentajeDescuento,
    p_fecha_vencimiento: fechaVencimiento,
    p_codigo_promocional: codigoPromocional,
    p_rif: rif,
    p_rtn: rtn,
    p_codigo_licencia: codigoLicencia,
    p_estado_ruta: estadoRuta,
    p_municipio_ruta: municipioRuta,
    p_nombre_ruta: nombreRuta,
    p_hitos: hitos,
    p_servicios: servicios
  });

  if (error) {
    return { ok: false, mensaje: error.message };
  }

  return { ok: true, datos: data };
}

// 2. Vincular un hito adicional a una experiencia existente (HU-45)
export async function vincularHitoExperiencia({
  titulo,
  fechaActivacion,
  estadoHito,
  municipioHito,
  parroquia,
  nombreHito
}) {
  const { data, error } = await supabase.rpc('sp_vincular_hito_experiencia', {
    p_titulo: titulo,
    p_fecha_activacion: fechaActivacion,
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

// 3. Vincular un servicio adicional a una experiencia existente (HU-45)
export async function vincularServicioExperiencia({
  titulo,
  fechaActivacion,
  rif,
  nombreServicio
}) {
  const { data, error } = await supabase.rpc('sp_vincular_servicio_experiencia', {
    p_titulo: titulo,
    p_fecha_activacion: fechaActivacion,
    p_rif: rif,
    p_nombre_servicio: nombreServicio
  });

  if (error) {
    return { ok: false, mensaje: error.message };
  }

  return { ok: true, datos: data };
}

// 4. Consultar experiencias promocionales vigentes por ruta o estado (HU-46)
export async function consultarExperienciasVigentes({
  estadoRuta = null,
  municipioRuta = null,
  nombreRuta = null
} = {}) {
  const { data, error } = await supabase.rpc('fn_consultar_experiencias_vigentes', {
    p_estado_ruta: estadoRuta,
    p_municipio_ruta: municipioRuta,
    p_nombre_ruta: nombreRuta
  });

  if (error) {
    return { ok: false, mensaje: error.message };
  }

  return { ok: true, datos: data };
}

// 5. Actualizar precio, cupo, descuento o vencimiento de una experiencia (HU-47)
export async function actualizarExperiencia({
  titulo,
  fechaActivacion,
  descripcion,
  precioTotal,
  cupoMaximo,
  porcentajeDescuento,
  fechaVencimiento
}) {
  const { data, error } = await supabase.rpc('sp_actualizar_experiencia', {
    p_titulo: titulo,
    p_fecha_activacion: fechaActivacion,
    p_descripcion: descripcion,
    p_precio_total: precioTotal,
    p_cupo_maximo: cupoMaximo,
    p_porcentaje_descuento: porcentajeDescuento,
    p_fecha_vencimiento: fechaVencimiento
  });

  if (error) {
    return { ok: false, mensaje: error.message };
  }

  return { ok: true, datos: data };
}

// 6. Eliminar una experiencia promocional (HU-48)
export async function eliminarExperiencia(titulo, fechaActivacion) {
  const { data, error } = await supabase.rpc('sp_eliminar_experiencia', {
    p_titulo: titulo,
    p_fecha_activacion: fechaActivacion
  });

  if (error) {
    return { ok: false, mensaje: error.message };
  }

  return { ok: true, datos: data };
}