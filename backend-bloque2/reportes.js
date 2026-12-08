import { supabase } from './supabaseClient.js';

// Obtener el ranking de rutas por calidad y seguridad (REP04)
export async function obtenerRankingRutas({
  estado = null,
  categoria = null,
  minEval = 0
} = {}) {
  const { data, error } = await supabase.rpc('fn_ranking_rutas', {
    p_estado: estado,
    p_categoria: categoria,
    p_min_eval: minEval
  });

  if (error) {
    return { ok: false, mensaje: error.message };
  }

  return { ok: true, datos: data };
}