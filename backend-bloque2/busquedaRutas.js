import { supabase } from './supabaseClient.js';

// Conecta con fn_buscar_rutas (funcionBusquedaRutas.sql)
export async function buscarRutas({
  texto = null,
  estado = null,
  municipio = null,
  categoria = null,
  dificultad = null,
  tipoRuta = null,
  ordenarPor = 'nombreRuta',
  direccion = 'asc',
  pagina = 1,
  tamano = 10
} = {}) {
  const { data, error } = await supabase.rpc('fn_buscar_rutas', {
    p_texto: texto,
    p_estado: estado,
    p_municipio: municipio,
    p_categoria: categoria,
    p_dificultad: dificultad,
    p_tipo_ruta: tipoRuta,
    p_ordenar_por: ordenarPor,
    p_direccion: direccion,
    p_pagina: pagina,
    p_tamano: tamano
  });

  if (error) {
    return { ok: false, mensaje: error.message };
  }

  return { ok: true, datos: data };
}