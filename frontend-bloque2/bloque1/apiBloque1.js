import { supabase, llamarFuncion } from './apiHitos.js';

// llamadas a la base de datos de zonas, categorias, actividades y puntos de anclaje
// los nombres de los parametros van en minuscula, igual que en apiHitos.js

async function leerTabla(nombre, columnas) {
  const { data, error } = await supabase.from(nombre).select(columnas || '*');
  if (error) {
    return { ok: false, mensaje: error.message };
  }
  return { ok: true, datos: data };
}

// ---------- zonas ----------

export function consultarZonas() {
  return llamarFuncion('consultarZonas', {});
}

export function registrarZona(estado, municipio, parroquia) {
  return llamarFuncion('registrarZona', {
    pestado: estado,
    pmunicipio: municipio,
    pparroquia: parroquia
  });
}

// con municipio y parroquia vacios se cambia el estado, con solo la parroquia vacia el municipio
export function actualizarZona(estado, municipio, parroquia, nuevoNombre) {
  return llamarFuncion('actualizarZona', {
    pestado: estado,
    pmunicipio: municipio || null,
    pparroquia: parroquia || null,
    pnuevonombre: nuevoNombre
  });
}

export function eliminarZona(estado, municipio, parroquia) {
  return llamarFuncion('eliminarZona', {
    pestado: estado,
    pmunicipio: municipio || null,
    pparroquia: parroquia || null
  });
}

// ---------- categorias ----------

export function consultarCategorias() {
  return llamarFuncion('consultarCategorias', {});
}

export function registrarCategoria(nombre, descripcion) {
  return llamarFuncion('registrarCategoria', {
    pnombre: nombre,
    pdescripcion: descripcion || null
  });
}

export function actualizarCategoria(nombre, descripcion) {
  return llamarFuncion('actualizarCategoria', {
    pnombre: nombre,
    pdescripcion: descripcion || null
  });
}

export function eliminarCategoria(nombre) {
  return llamarFuncion('eliminarCategoria', { pnombre: nombre });
}

// ---------- hitos (para elegir uno en los formularios) ----------

export function listarHitos() {
  return leerTabla('hito', 'nombreEstado,nombreMunicipio,nombreParroquia,nombreHito,latitud,longitud,elevacion');
}

// ---------- actividades culturales ----------

export function listarActividades() {
  return leerTabla('actividadCultural');
}

export function registrarActividad(h, a) {
  return llamarFuncion('registrarActividad', {
    pestado: h.nombreEstado,
    pmunicipio: h.nombreMunicipio,
    pparroquia: h.nombreParroquia,
    phito: h.nombreHito,
    pnombre: a.nombre,
    pfechainicio: a.fechaInicio,
    pfechafin: a.fechaFin,
    pdescripcion: a.descripcion || null
  });
}

// act es la fila actual y nuevo trae las fechas y la descripcion nuevas
export function actualizarActividad(act, nuevo) {
  return llamarFuncion('actualizarActividad', {
    pestado: act.nombreEstado,
    pmunicipio: act.nombreMunicipio,
    pparroquia: act.nombreParroquia,
    phito: act.nombreHito,
    pnombre: act.nombreActividad,
    pfechainicio: act.fechaInicio,
    pnuevafechainicio: nuevo.fechaInicio,
    pnuevafechafin: nuevo.fechaFin,
    pnuevadescripcion: nuevo.descripcion || null
  });
}

export function eliminarActividad(act) {
  return llamarFuncion('eliminarActividad', {
    pestado: act.nombreEstado,
    pmunicipio: act.nombreMunicipio,
    pparroquia: act.nombreParroquia,
    phito: act.nombreHito,
    pnombre: act.nombreActividad,
    pfechainicio: act.fechaInicio
  });
}

// ---------- puntos de anclaje ----------

export function listarAnclajes() {
  return leerTabla('puntoAnclaje');
}

// devuelve el numero que la base le asigno al punto
export function registrarAnclaje(h, d) {
  return llamarFuncion('registrarAnclaje', {
    pestado: h.nombreEstado,
    pmunicipio: h.nombreMunicipio,
    pparroquia: h.nombreParroquia,
    phito: h.nombreHito,
    platitud: d.latitud,
    plongitud: d.longitud,
    paltitud: d.altitud,
    pazimut: d.azimut,
    pinclinacion: d.inclinacion,
    protacion: d.rotacion,
    precurso3d: d.recurso,
    pradio: d.radio,
    pescala: d.escala
  });
}

export function actualizarAnclaje(p, d) {
  return llamarFuncion('actualizarAnclaje', {
    pestado: p.nombreEstado,
    pmunicipio: p.nombreMunicipio,
    pparroquia: p.nombreParroquia,
    phito: p.nombreHito,
    pnumero: p.numeroPunto,
    platitud: d.latitud,
    plongitud: d.longitud,
    paltitud: d.altitud,
    pazimut: d.azimut,
    pinclinacion: d.inclinacion,
    protacion: d.rotacion,
    precurso3d: d.recurso,
    pradio: d.radio,
    pescala: d.escala
  });
}

export function eliminarAnclaje(p) {
  return llamarFuncion('eliminarAnclaje', {
    pestado: p.nombreEstado,
    pmunicipio: p.nombreMunicipio,
    pparroquia: p.nombreParroquia,
    phito: p.nombreHito,
    pnumero: p.numeroPunto
  });
}
