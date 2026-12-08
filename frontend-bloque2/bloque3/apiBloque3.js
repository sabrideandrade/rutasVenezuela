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
