import { createClient } from 'https://esm.sh/@supabase/supabase-js@2';

// misma base de datos que usa el bloque 2 (api.js)
const urlSupabase = 'https://txigoyvewycbtghmidjj.supabase.co';
const claveSupabase = 'sb_publishable_14vFyoFN9DHmM05uzNBPrA_3cck9HtT';

export const supabase = createClient(urlSupabase, claveSupabase, {
  auth: { persistSession: false, autoRefreshToken: false, detectSessionInUrl: false }
});

// llama una funcion de postgresql y devuelve ok con los datos o el mensaje de error
export async function llamarFuncion(nombre, parametros) {
  const { data, error } = await supabase.rpc(nombre, parametros);
  if (error) {
    return { ok: false, mensaje: error.message };
  }
  return { ok: true, datos: data };
}

// los parametros van en minuscula porque postgresql guarda asi los nombres sin comillas
export function buscarHitos(f) {
  return llamarFuncion('buscarHitos', {
    ptexto: f.texto || null,
    pestado: f.estado || null,
    pmunicipio: f.municipio || null,
    pparroquia: f.parroquia || null,
    pcategoria: f.categoria || null,
    pestadooperativo: f.operativo || null,
    pordenarpor: f.ordenarPor,
    pdireccion: f.direccion,
    ppagina: f.pagina,
    ptamano: f.tamano
  });
}

export function consultarFicha(h) {
  return llamarFuncion('fichaHito', {
    pestado: h.nombreEstado,
    pmunicipio: h.nombreMunicipio,
    pparroquia: h.nombreParroquia,
    phito: h.nombreHito
  });
}

export function eliminarHito(h) {
  return llamarFuncion('eliminarHito', {
    pestado: h.nombreEstado,
    pmunicipio: h.nombreMunicipio,
    pparroquia: h.nombreParroquia,
    pnombre: h.nombreHito
  });
}

// listas para los filtros
export async function cargarCatalogos() {
  const [estados, municipios, parroquias, categorias] = await Promise.all([
    supabase.from('estado').select('*'),
    supabase.from('municipio').select('*'),
    supabase.from('parroquia').select('*'),
    supabase.from('categoria').select('*')
  ]);

  const fallo = estados.error || municipios.error || parroquias.error || categorias.error;
  if (fallo) {
    return { ok: false, mensaje: fallo.message };
  }

  return {
    ok: true,
    datos: {
      estados: estados.data,
      municipios: municipios.data,
      parroquias: parroquias.data,
      categorias: categorias.data
    }
  };
}

// ---------- registrar y modificar ----------

export function registrarHito(d) {
  return llamarFuncion('registrarHito', {
    pestado: d.nombreEstado,
    pmunicipio: d.nombreMunicipio,
    pparroquia: d.nombreParroquia,
    pnombre: d.nombreHito,
    plibreacceso: d.libreAcceso,
    platitud: d.latitud,
    plongitud: d.longitud,
    pelevacion: d.elevacion,
    pcategorias: d.categorias,
    palturaestructura: d.altura,
    pestadoconservacion: d.conservacion || null,
    pdias: d.libreAcceso ? null : d.dias,
    phoraapertura: d.libreAcceso ? null : d.apertura,
    phoracierre: d.libreAcceso ? null : d.cierre
  });
}

export function actualizarHito(h, d) {
  return llamarFuncion('actualizarHito', {
    pestado: h.nombreEstado,
    pmunicipio: h.nombreMunicipio,
    pparroquia: h.nombreParroquia,
    pnombre: h.nombreHito,
    pestadooperativo: d.operativo,
    pestadoconservacion: d.conservacion || null,
    plibreacceso: d.libreAcceso,
    platitud: d.latitud,
    plongitud: d.longitud,
    pelevacion: d.elevacion,
    palturaestructura: d.altura
  });
}

export function agregarCategoria(h, categoria) {
  return llamarFuncion('agregarCategoriaHito', {
    pestado: h.nombreEstado,
    pmunicipio: h.nombreMunicipio,
    pparroquia: h.nombreParroquia,
    phito: h.nombreHito,
    pcategoria: categoria
  });
}

export function quitarCategoria(h, categoria) {
  return llamarFuncion('quitarCategoriaHito', {
    pestado: h.nombreEstado,
    pmunicipio: h.nombreMunicipio,
    pparroquia: h.nombreParroquia,
    phito: h.nombreHito,
    pcategoria: categoria
  });
}

// con dias vacio se borra el horario (solo se permite si el hito es de libre acceso)
export function cambiarHorario(h, dias, apertura, cierre) {
  return llamarFuncion('cambiarHorarioHito', {
    pestado: h.nombreEstado,
    pmunicipio: h.nombreMunicipio,
    pparroquia: h.nombreParroquia,
    phito: h.nombreHito,
    pdias: dias,
    phoraapertura: apertura || null,
    phoracierre: cierre || null
  });
}
