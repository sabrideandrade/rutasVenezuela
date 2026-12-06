import { supabase } from './supabaseClient.js';

async function llamar(nombreFuncion, parametros) {
  const { data, error } = await supabase.rpc(nombreFuncion, parametros);

  if (error) {
    return { ok: false, mensaje: error.message };
  }

  return { ok: true, datos: data };
}

// Registrar una parada con sus vias, horarios y equipamiento
// horarios: [{ horaApertura: '05:30', horaCierre: '23:00' }]
// equipamiento: ['techo', 'marquesina', 'iluminacionNocturna', 'puntoVenta',
//                'taquilla', 'vigilancia', 'estacionamiento', 'moduloBicicletas']
export async function crearParada({
  idUsuario,
  codigoOficial,
  nombreParada,
  modalidad,
  tarifa,
  nivelAccesibilidad,
  frecuencia,
  capacidad,
  latitud,
  longitud,
  elevacion,
  alturaEstructura = 0,
  vias = [],
  horarios = [],
  equipamiento = []
}) {
  return llamar('sp_crear_parada', {
    p_id_usuario: idUsuario,
    p_codigo_oficial: codigoOficial,
    p_nombre_parada: nombreParada,
    p_modalidad: modalidad,
    p_tarifa: tarifa,
    p_nivel_accesibilidad: nivelAccesibilidad,
    p_frecuencia: frecuencia,
    p_capacidad: capacidad,
    p_latitud: latitud,
    p_longitud: longitud,
    p_elevacion: elevacion,
    p_altura_estructura: alturaEstructura,
    p_vias: vias,
    p_horarios: horarios,
    p_equipamiento: equipamiento
  });
}

// Listado con buscador, filtros, ordenamiento por columna y paginado
export async function listarParadas({
  busqueda = null,
  modalidad = null,
  disponibilidad = null,
  orden = 'nombreParada',
  direccion = 'asc',
  limite = 10,
  pagina = 1
} = {}) {
  const resultado = await llamar('fn_listar_paradas', {
    p_busqueda: busqueda,
    p_modalidad: modalidad,
    p_disponibilidad: disponibilidad,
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

// Ficha completa: vias, horarios, equipamiento e hitos cercanos
export async function consultarParada(codigoOficial) {
  return llamar('fn_consultar_parada', { p_codigo_oficial: codigoOficial });
}

// Actualizar una parada (los campos que no se envian no se modifican;
// vias, horarios y equipamiento, si se envian, reemplazan los actuales)
export async function actualizarParada({
  idUsuario,
  codigoOficial,
  nombreParada = null,
  modalidad = null,
  tarifa = null,
  nivelAccesibilidad = null,
  disponibilidad = null,
  frecuencia = null,
  capacidad = null,
  latitud = null,
  longitud = null,
  elevacion = null,
  alturaEstructura = null,
  vias = null,
  horarios = null,
  equipamiento = null
}) {
  return llamar('sp_actualizar_parada', {
    p_id_usuario: idUsuario,
    p_codigo_oficial: codigoOficial,
    p_nombre_parada: nombreParada,
    p_modalidad: modalidad,
    p_tarifa: tarifa,
    p_nivel_accesibilidad: nivelAccesibilidad,
    p_disponibilidad: disponibilidad,
    p_frecuencia: frecuencia,
    p_capacidad: capacidad,
    p_latitud: latitud,
    p_longitud: longitud,
    p_elevacion: elevacion,
    p_altura_estructura: alturaEstructura,
    p_vias: vias,
    p_horarios: horarios,
    p_equipamiento: equipamiento
  });
}

// Eliminar una parada (solo administrador; no debe estar en ninguna ruta)
export async function eliminarParada(idUsuario, codigoOficial) {
  return llamar('sp_eliminar_parada', {
    p_id_usuario: idUsuario,
    p_codigo_oficial: codigoOficial
  });
}

// Consulta 6: paradas a lo largo de una ruta y si sus vias estan operativas
export async function paradasPorRuta(estado, municipio, nombreRuta) {
  return llamar('fn_paradas_por_ruta', {
    p_estado: estado,
    p_municipio: municipio,
    p_ruta: nombreRuta
  });
}

// Paradas cercanas a la posicion actual, con minutos a pie
export async function paradasCercanas({ latitud, longitud, elevacion = 0, radio = 1000 }) {
  return llamar('fn_paradas_cercanas', {
    p_lat: latitud,
    p_lon: longitud,
    p_elev: elevacion,
    p_radio: radio
  });
}
