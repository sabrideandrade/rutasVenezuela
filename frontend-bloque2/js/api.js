import { createClient } from 'https://esm.sh/@supabase/supabase-js@2';

const SUPABASE_URL = 'https://txigoyvewycbtghmidjj.supabase.co';
const SUPABASE_KEY = 'sb_publishable_14vFyoFN9DHmM05uzNBPrA_3cck9HtT';

export const supabase = createClient(SUPABASE_URL, SUPABASE_KEY);

// Ayudante unico para llamar cualquier funcion (fn_) o procedimiento (sp_) de PostgreSQL
async function llamarRpc(nombreFuncion, parametros = {}) {
  const { data, error } = await supabase.rpc(nombreFuncion, parametros);
  if (error) {
    return { ok: false, mensaje: error.message };
  }
  return { ok: true, datos: data };
}

// ==========================================
// 1. BUSQUEDA DE RUTAS (busquedaRutas.js)
// ==========================================
export function buscarRutas(filtros = {}) {
  return llamarRpc('fn_buscar_rutas', {
    p_texto: filtros.texto || null,
    p_estado: filtros.estado || null,
    p_municipio: filtros.municipio || null,
    p_categoria: filtros.categoria || null,
    p_dificultad: filtros.dificultad || null,
    p_tipo_ruta: filtros.tipoRuta || null,
    p_ordenar_por: filtros.ordenarPor || 'nombreRuta',
    p_direccion: filtros.direccion || 'asc',
    p_pagina: filtros.pagina || 1,
    p_tamano: filtros.tamano || 5
  });
}

// ==========================================
// 2. RUTAS, ITINERARIOS Y RECORRIDOS (rutas.js)
// ==========================================
export function consultarRutaDetalle(estado, municipio, nombreRuta) {
  return llamarRpc('fn_consultar_ruta_detalle', {
    p_estado: estado,
    p_municipio: municipio,
    p_nombre_ruta: nombreRuta
  });
}

export function consultarItinerarioRuta(estado, municipio, nombreRuta) {
  return llamarRpc('fn_itinerario_ruta', {
    p_estado: estado,
    p_municipio: municipio,
    p_nombre_ruta: nombreRuta
  });
}

export function crearRutaCompleta(datos) {
  return llamarRpc('sp_crear_ruta_completa', {
    p_estado: datos.estado,
    p_municipio: datos.municipio,
    p_nombre_ruta: datos.nombreRuta,
    p_duracion: Number(datos.duracion),
    p_horario_inicio: datos.horarioInicio,
    p_nivel_dificultad: datos.nivelDificultad,
    p_tipo_ruta: datos.tipoRuta,
    p_tipo_doc: datos.tipoDoc || null,
    p_num_doc: datos.numDoc || null,
    p_etapas: datos.etapas || [],
    p_categorias: datos.categorias || [],
    p_preferencias: datos.preferencias || []
  });
}

export function actualizarRuta(datos) {
  return llamarRpc('sp_actualizar_ruta', {
    p_estado: datos.estado,
    p_municipio: datos.municipio,
    p_nombre_ruta: datos.nombreRuta,
    p_duracion: Number(datos.duracion),
    p_horario_inicio: datos.horarioInicio,
    p_nivel_dificultad: datos.nivelDificultad
  });
}

export function reemplazarEtapasRuta(estado, municipio, nombreRuta, etapas) {
  return llamarRpc('sp_reemplazar_etapas_ruta', {
    p_estado: estado,
    p_municipio: municipio,
    p_nombre_ruta: nombreRuta,
    p_etapas: etapas
  });
}

export function eliminarRuta(estado, municipio, nombreRuta) {
  return llamarRpc('sp_eliminar_ruta', {
    p_estado: estado,
    p_municipio: municipio,
    p_nombre_ruta: nombreRuta
  });
}

export function registrarRecorrido(datos) {
  return llamarRpc('sp_registrar_recorrido', {
    p_tipo_doc: datos.tipoDoc,
    p_num_doc: datos.numDoc,
    p_estado_ruta: datos.estadoRuta,
    p_municipio_ruta: datos.municipioRuta,
    p_nombre_ruta: datos.nombreRuta,
    p_fecha: datos.fecha || new Date().toISOString().split('T')[0],
    p_estado_recorrido: datos.estadoRecorrido || 'completado'
  });
}

// ==========================================
// 3. GUIAS TURISTICOS (guias.js)
// ==========================================
export function consultarGuiasRuta(estadoRuta, municipioRuta, nombreRuta) {
  return llamarRpc('fn_consultar_guias_ruta', {
    p_estado_ruta: estadoRuta,
    p_municipio_ruta: municipioRuta,
    p_nombre_ruta: nombreRuta
  });
}

export function asignarGuiaRuta(datos) {
  return llamarRpc('sp_asignar_guia_ruta', {
    p_rtn: datos.rtn,
    p_codigo_licencia: datos.codigoLicencia,
    p_estado_ruta: datos.estadoRuta,
    p_municipio_ruta: datos.municipioRuta,
    p_nombre_ruta: datos.nombreRuta
  });
}

export function desvincularGuiaRuta(datos) {
  return llamarRpc('sp_desvincular_guia_ruta', {
    p_rtn: datos.rtn,
    p_codigo_licencia: datos.codigoLicencia,
    p_estado_ruta: datos.estadoRuta,
    p_municipio_ruta: datos.municipioRuta,
    p_nombre_ruta: datos.nombreRuta
  });
}

// ==========================================
// 4. EVALUACIONES (evaluaciones.js)
// ==========================================
export function consultarEvaluaciones(estado, municipio, nombreRuta) {
  return llamarRpc('fn_consultar_evaluaciones', {
    p_tipo_objetivo: 'ruta',
    p_estado: estado,
    p_municipio: municipio,
    p_nombre_obj: nombreRuta,
    p_parroquia: null
  });
}

export function registrarEvaluacionRuta(datos) {
  return llamarRpc('sp_registrar_evaluacion_ruta', {
    p_tipo_doc: datos.tipoDoc,
    p_num_doc: datos.numDoc,
    p_estado_ruta: datos.estadoRuta,
    p_municipio_ruta: datos.municipioRuta,
    p_nombre_ruta: datos.nombreRuta,
    p_calificacion: Number(datos.calificacion),
    p_indice_seguridad: Number(datos.indiceSeguridad),
    p_opinion: datos.opinion
  });
}

export function eliminarEvaluacion(codigoResena) {
  return llamarRpc('sp_eliminar_evaluacion', {
    p_codigo_resena: Number(codigoResena)
  });
}

// ==========================================
// 5. SERVICIOS Y EXPERIENCIAS (servicios.js / experiencias.js)
// ==========================================
export function consultarServiciosRuta(estadoRuta, municipioRuta, nombreRuta, tipologia = null) {
  return llamarRpc('fn_consultar_servicios_ruta', {
    p_estado_ruta: estadoRuta,
    p_municipio_ruta: municipioRuta,
    p_nombre_ruta: nombreRuta,
    p_tipologia: tipologia || null
  });
}

export function crearServicio(datos) {
  return llamarRpc('sp_crear_servicio', {
    p_rif: datos.rif,
    p_nombre_servicio: datos.nombreServicio,
    p_tipologia: datos.tipologia,
    p_precio: Number(datos.precio)
  });
}

export function eliminarServicio(rif, nombreServicio) {
  return llamarRpc('sp_eliminar_servicio', {
    p_rif: rif,
    p_nombre_servicio: nombreServicio
  });
}

export function consultarExperienciasVigentes(estadoRuta = null, municipioRuta = null, nombreRuta = null) {
  return llamarRpc('fn_consultar_experiencias_vigentes', {
    p_estado_ruta: estadoRuta,
    p_municipio_ruta: municipioRuta,
    p_nombre_ruta: nombreRuta
  });
}

export function crearExperiencia(datos) {
  return llamarRpc('sp_crear_experiencia', {
    p_titulo: datos.titulo,
    p_fecha_activacion: datos.fechaActivacion,
    p_descripcion: datos.descripcion,
    p_precio_total: Number(datos.precioTotal),
    p_cupo_maximo: Number(datos.cupoMaximo),
    p_porcentaje_descuento: Number(datos.porcentajeDescuento),
    p_fecha_vencimiento: datos.fechaVencimiento,
    p_codigo_promocional: datos.codigoPromocional || null,
    p_rif: datos.rif,
    p_rtn: datos.rtn,
    p_codigo_licencia: datos.codigoLicencia,
    p_estado_ruta: datos.estadoRuta,
    p_municipio_ruta: datos.municipioRuta,
    p_nombre_ruta: datos.nombreRuta,
    p_hitos: [],
    p_servicios: []
  });
}

export function eliminarExperiencia(titulo, fechaActivacion) {
  return llamarRpc('sp_eliminar_experiencia', {
    p_titulo: titulo,
    p_fecha_activacion: fechaActivacion
  });
}

// ==========================================
// 6. CREDENCIALES DIGITALES (credenciales.js)
// ==========================================
export function adquirirCredencial(datos) {
  return llamarRpc('sp_adquirir_credencial', {
    p_codigo_verificacion: datos.codigoVerificacion,
    p_fecha_programada: datos.fechaProgramada,
    p_hora_programada: datos.horaProgramada,
    p_monto_abonado: Number(datos.montoAbonado),
    p_cantidad_beneficiarios: Number(datos.cantidadBeneficiarios),
    p_hora_inicio: datos.horaInicio,
    p_hora_fin: datos.horaFin,
    p_tipo_doc: datos.tipoDoc,
    p_num_doc: datos.numDoc,
    p_estado_hito: datos.estadoHito || null,
    p_municipio_hito: datos.municipioHito || null,
    p_parroquia: datos.parroquia || null,
    p_nombre_hito: datos.nombreHito || null,
    p_rif: datos.rif || null,
    p_nombre_servicio: datos.nombreServicio || null
  });
}

export function consultarCredencial(codigo) {
  return llamarRpc('fn_consultar_credencial', { p_codigo: codigo });
}

export function canjearCredencial(codigo, idUsuarioValida) {
  return llamarRpc('sp_canjear_credencial', {
    p_codigo: codigo,
    p_id_usuario_valida: Number(idUsuarioValida)
  });
}

export function cancelarCredencial(codigo) {
  return llamarRpc('sp_cancelar_credencial', { p_codigo: codigo });
}

// ==========================================
// 7. REPORTE REP04 (reportes.js)
// ==========================================
export function obtenerRankingRutas(filtros = {}) {
  return llamarRpc('fn_ranking_rutas', {
    p_estado: filtros.estado || null,
    p_categoria: filtros.categoria || null,
    p_min_eval: Number(filtros.minEval || 0)
  });
}

// ==========================================
// 8. CATALOGOS PARA LLENAR MENUS DESPLEGABLES
// ==========================================
export async function cargarCatalogos() {
  const [estados, municipios, categorias, hitos, guias, comercios, visitantes, vias, paradas] =
    await Promise.all([
      supabase.from('estado').select('*'),
      supabase.from('municipio').select('*'),
      supabase.from('categoria').select('*'),
      supabase.from('hito').select('*'),
      supabase.from('guia').select('*'),
      supabase.from('comercio').select('*'),
      supabase.from('visitante').select('*'),
      supabase.from('via').select('*'),
      supabase.from('paradaTransporte').select('*')
    ]);

  return {
    estados: estados.data || [],
    municipios: municipios.data || [],
    categorias: categorias.data || [],
    hitos: hitos.data || [],
    guias: guias.data || [],
    comercios: comercios.data || [],
    visitantes: visitantes.data || [],
    vias: (vias.data && vias.data.length) ? vias.data : [
      { codigoVia: 'VIA-CCS-01', nombreVia: 'Esquina La Torre a Madrices' },
      { codigoVia: 'VIA-CCS-02', nombreVia: 'Avenida Universidad' },
      { codigoVia: 'VIA-CCS-03', nombreVia: 'Bulevar Panteon' },
      { codigoVia: 'VIA-MER-01', nombreVia: 'Avenida Independencia' },
      { codigoVia: 'VIA-FAL-01', nombreVia: 'Paseo Talavera' },
      { codigoVia: 'VIA-BOL-01', nombreVia: 'Troncal 10 Gran Sabana' },
      { codigoVia: 'VIA-NUE-01', nombreVia: 'Calle San Carlos Pampatar' }
    ],
    paradas: (paradas.data && paradas.data.length) ? paradas.data : [
      { codigoOficial: 'PAR-CCS-01', nombreParada: 'Estacion Metro Capitolio' },
      { codigoOficial: 'PAR-MER-01', nombreParada: 'Terminal Trolebus Merida Centro' }
    ]
  };
}