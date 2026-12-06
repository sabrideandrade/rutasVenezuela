import { supabase } from './supabaseClient.js';

// Ejecuta una funcion de la base de datos y devuelve { ok, datos } o { ok, mensaje }
async function llamar(nombreFuncion, parametros) {
  const { data, error } = await supabase.rpc(nombreFuncion, parametros);

  if (error) {
    return { ok: false, mensaje: error.message };
  }

  return { ok: true, datos: data };
}

// Registrar una via con sus modos de recorrido y sus tramos
// tramos: [{ inicioLatitud, inicioLongitud, inicioElevacion, finLatitud, finLongitud, finElevacion }]
export async function crearVia({
  idUsuario,
  codigoVia,
  nombreVia,
  tipoVia,
  condicionTerreno,
  desnivel = null,
  modos = [],
  tramos = []
}) {
  return llamar('sp_crear_via', {
    p_id_usuario: idUsuario,
    p_codigo_via: codigoVia,
    p_nombre_via: nombreVia,
    p_tipo_via: tipoVia,
    p_condicion_terreno: condicionTerreno,
    p_desnivel: desnivel,
    p_modos: modos,
    p_tramos: tramos
  });
}

// Listado con buscador, filtro por estado, ordenamiento por columna y paginado
export async function listarVias({
  busqueda = null,
  estadoVia = null,
  orden = 'nombreVia',
  direccion = 'asc',
  limite = 10,
  pagina = 1
} = {}) {
  const resultado = await llamar('fn_listar_vias', {
    p_busqueda: busqueda,
    p_estado_via: estadoVia,
    p_orden: orden,
    p_direccion: direccion,
    p_limite: limite,
    p_pagina: pagina
  });

  if (!resultado.ok) return resultado;

  const total = resultado.datos.length > 0 ? resultado.datos[0].totalRegistros : 0;
  return {
    ok: true,
    datos: resultado.datos,
    paginacion: { pagina, limite, total, paginas: Math.ceil(total / limite) }
  };
}

// Ficha completa de una via: modos, tramos, paradas e incidencias activas
export async function consultarVia(codigoVia) {
  return llamar('fn_consultar_via', { p_codigo_via: codigoVia });
}

// Actualizar una via (los campos que no se envian no se modifican).
// Si estadoVia pasa a 'cierreTotal', sus paradas activas pasan a mantenimiento (RR-57)
export async function actualizarVia({
  idUsuario,
  codigoVia,
  nombreVia = null,
  tipoVia = null,
  condicionTerreno = null,
  desnivel = null,
  estadoVia = null,
  modos = null
}) {
  return llamar('sp_actualizar_via', {
    p_id_usuario: idUsuario,
    p_codigo_via: codigoVia,
    p_nombre_via: nombreVia,
    p_tipo_via: tipoVia,
    p_condicion_terreno: condicionTerreno,
    p_desnivel: desnivel,
    p_estado_via: estadoVia,
    p_modos: modos
  });
}

// Reemplazar todos los tramos de una via
export async function reemplazarTramos({ idUsuario, codigoVia, tramos }) {
  return llamar('sp_reemplazar_tramos', {
    p_id_usuario: idUsuario,
    p_codigo_via: codigoVia,
    p_tramos: tramos
  });
}

// Eliminar una via (solo administrador)
export async function eliminarVia(idUsuario, codigoVia) {
  return llamar('sp_eliminar_via', {
    p_id_usuario: idUsuario,
    p_codigo_via: codigoVia
  });
}
