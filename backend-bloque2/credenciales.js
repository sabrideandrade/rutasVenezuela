import { supabase } from './supabaseClient.js';

// 1. Adquirir credencial digital para un hito pagado o un servicio (HU-49)
export async function adquirirCredencial({
  codigoVerificacion,
  fechaProgramada,
  horaProgramada,
  montoAbonado,
  cantidadBeneficiarios,
  horaInicio,
  horaFin,
  tipoDoc,
  numDoc,
  estadoHito = null,
  municipioHito = null,
  parroquia = null,
  nombreHito = null,
  rif = null,
  nombreServicio = null
}) {
  const { data, error } = await supabase.rpc('sp_adquirir_credencial', {
    p_codigo_verificacion: codigoVerificacion,
    p_fecha_programada: fechaProgramada,
    p_hora_programada: horaProgramada,
    p_monto_abonado: montoAbonado,
    p_cantidad_beneficiarios: cantidadBeneficiarios,
    p_hora_inicio: horaInicio,
    p_hora_fin: horaFin,
    p_tipo_doc: tipoDoc,
    p_num_doc: numDoc,
    p_estado_hito: estadoHito,
    p_municipio_hito: municipioHito,
    p_parroquia: parroquia,
    p_nombre_hito: nombreHito,
    p_rif: rif,
    p_nombre_servicio: nombreServicio
  });

  if (error) {
    return { ok: false, mensaje: error.message };
  }

  return { ok: true, datos: data };
}

// 2. Consultar estado y detalles de una credencial por su codigo (HU-50)
export async function consultarCredencial(codigo) {
  const { data, error } = await supabase.rpc('fn_consultar_credencial', {
    p_codigo: codigo
  });

  if (error) {
    return { ok: false, mensaje: error.message };
  }

  return { ok: true, datos: data };
}

// 3. Validar y canjear una credencial digital en horario autorizado (HU-51)
export async function canjearCredencial(codigo, idUsuarioValida) {
  const { data, error } = await supabase.rpc('sp_canjear_credencial', {
    p_codigo: codigo,
    p_id_usuario_valida: idUsuarioValida
  });

  if (error) {
    return { ok: false, mensaje: error.message };
  }

  return { ok: true, datos: data };
}

// 4. Cancelar una credencial emitida antes de su uso (HU-52)
export async function cancelarCredencial(codigo) {
  const { data, error } = await supabase.rpc('sp_cancelar_credencial', {
    p_codigo: codigo
  });

  if (error) {
    return { ok: false, mensaje: error.message };
  }

  return { ok: true, datos: data };
}