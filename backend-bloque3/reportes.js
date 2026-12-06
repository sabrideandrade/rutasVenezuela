import { supabase } from './supabaseClient.js';

async function llamar(nombreFuncion, parametros = {}) {
  const { data, error } = await supabase.rpc(nombreFuncion, parametros);

  if (error) {
    return { ok: false, mensaje: error.message };
  }

  return { ok: true, datos: data };
}

// Observatorio de infraestructura: incidencias preliminares, activas,
// criticas y resueltas por via, con sus paradas asociadas
export async function reporteIncidenciasPorVia() {
  return llamar('fn_reporte_incidencias_via');
}

// Red de transporte por modalidad: paradas por estado, accesibilidad,
// tarifa y frecuencia promedio
export async function reporteParadasPorModalidad() {
  return llamar('fn_reporte_paradas_modalidad');
}

// Incidencias activas cuya fecha de resolucion ya paso (RR-68).
// Solo instituciones y administradores
export async function reporteIncidenciasVencidas(idUsuario) {
  return llamar('fn_incidencias_vencidas', { p_id_usuario: idUsuario });
}
