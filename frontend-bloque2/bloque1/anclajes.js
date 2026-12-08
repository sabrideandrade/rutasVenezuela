import * as api from './apiBloque1.js';
import { crearTabla } from './tabla.js';
import { abrirFormulario } from './formulario.js';
import { el, esc, mostrarMensaje, claveHito, leerClaveHito, opcionesHitos } from './utilidades.js';

let tabla;

export async function cargarAnclajes() {
  const res = await api.listarAnclajes();
  if (!res.ok) {
    mostrarMensaje(res.mensaje, 'err');
    return;
  }
  tabla.setDatos(res.datos || []);
}

async function despuesDeCambiar(texto) {
  mostrarMensaje(texto, 'ok');
  await cargarAnclajes();
}

// campos que se repiten en el formulario de nuevo y en el de editar
function camposPunto(p) {
  const v = function (clave, normal) {
    return p ? p[clave] : normal;
  };
  return [
    { id: 'latitud', etiqueta: 'Latitud (-90 a 90)', tipo: 'number', requerido: true, min: -90, max: 90, valor: v('latitud', '') },
    { id: 'longitud', etiqueta: 'Longitud (-180 a 180)', tipo: 'number', requerido: true, min: -180, max: 180, valor: v('longitud', '') },
    { id: 'altitud', etiqueta: 'Altitud (m)', tipo: 'number', requerido: true, valor: v('altitud', '') },
    { id: 'azimut', etiqueta: 'Azimut', tipo: 'number', requerido: true, valor: v('azimut', 0) },
    { id: 'inclinacion', etiqueta: 'Inclinación', tipo: 'number', requerido: true, valor: v('inclinacion', 0) },
    { id: 'rotacion', etiqueta: 'Rotación', tipo: 'number', requerido: true, valor: v('rotacion', 0) },
    { id: 'recurso', etiqueta: 'Recurso 3D (identificador)', tipo: 'text', requerido: true, largo: 100, valor: v('idRecurso3D', '') },
    { id: 'radio', etiqueta: 'Radio de activación', tipo: 'number', requerido: true, positivo: true, valor: v('radioActivacion', '') },
    { id: 'escala', etiqueta: 'Escala de visualización', tipo: 'number', requerido: true, positivo: true, valor: v('escalaVisualizacion', '') }
  ];
}

async function abrirNuevo() {
  const res = await api.listarHitos();
  if (!res.ok) {
    mostrarMensaje(res.mensaje, 'err');
    return;
  }
  const hitos = res.datos;

  abrirFormulario({
    titulo: 'Nuevo punto de anclaje',
    texto: 'El número del punto lo asigna la base de datos dentro de cada hito. Al elegir el hito se llenan sus coordenadas, que puedes ajustar.',
    campos: [{ id: 'hito', etiqueta: 'Hito', tipo: 'select', ancho: true, requerido: true, opciones: opcionesHitos(hitos) }].concat(camposPunto(null)),
    alCambiar: function (id, ctl) {
      if (id !== 'hito' || !ctl.valor('hito')) return;
      const clave = ctl.valor('hito');
      const h = hitos.find(function (x) { return claveHito(x) === clave; });
      if (h) {
        ctl.poner('latitud', h.latitud);
        ctl.poner('longitud', h.longitud);
        ctl.poner('altitud', h.elevacion);
      }
    },
    alGuardar: async function (v) {
      const r = await api.registrarAnclaje(leerClaveHito(v.hito), v);
      if (!r.ok) return r;
      await despuesDeCambiar('El punto de anclaje N° ' + r.datos + ' fue registrado.');
      return { ok: true };
    }
  });
}

function abrirEditar(p) {
  abrirFormulario({
    titulo: 'Editar punto de anclaje N° ' + p.numeroPunto,
    texto: 'El hito y el número identifican al punto, por eso no se pueden cambiar.',
    campos: [{ id: 'hito', etiqueta: 'Hito', tipo: 'select', ancho: true, valor: claveHito(p), deshabilitado: true,
      opciones: [{ valor: claveHito(p), texto: p.nombreHito + ' (' + p.nombreEstado + ' › ' + p.nombreMunicipio + ')' }] }].concat(camposPunto(p)),
    alGuardar: async function (v) {
      const r = await api.actualizarAnclaje(p, v);
      if (!r.ok) return r;
      await despuesDeCambiar('El punto de anclaje N° ' + p.numeroPunto + ' fue actualizado.');
      return { ok: true };
    }
  });
}

async function eliminar(p) {
  if (!confirm('¿Seguro que deseas eliminar el punto N° ' + p.numeroPunto + ' del hito "' + p.nombreHito + '"?')) return;

  const res = await api.eliminarAnclaje(p);
  if (res.ok) {
    await despuesDeCambiar('El punto de anclaje N° ' + p.numeroPunto + ' fue eliminado.');
  } else {
    mostrarMensaje(res.mensaje, 'err');
  }
}

export function iniciarAnclajes() {
  tabla = crearTabla({
    contenedor: el('tabla-anclajes'),
    columnas: [
      { clave: 'nombreHito', titulo: 'Hito', html: function (p) {
        return '<strong>' + esc(p.nombreHito) + '</strong><br><span class="texto-suave">' + esc(p.nombreEstado + ' › ' + p.nombreMunicipio) + '</span>';
      } },
      { clave: 'numeroPunto', titulo: 'N°' },
      { clave: 'idRecurso3D', titulo: 'Recurso 3D' },
      { clave: 'latitud', titulo: 'Latitud' },
      { clave: 'longitud', titulo: 'Longitud' },
      { clave: 'radioActivacion', titulo: 'Radio' },
      { clave: 'escalaVisualizacion', titulo: 'Escala' }
    ],
    acciones: [
      { accion: 'editar', texto: 'Editar', clase: 'solo-total' },
      { accion: 'eliminar', texto: 'Eliminar', clase: 'solo-total btn-peligro' }
    ],
    ordenInicial: 'nombreHito',
    placeholder: 'Buscar hito, estado o recurso 3D...',
    vacio: 'No hay puntos de anclaje con ese texto.',
    textoBusqueda: function (p) {
      return [p.nombreHito, p.nombreEstado, p.nombreMunicipio, p.nombreParroquia, p.idRecurso3D].join(' ');
    },
    alAccion: function (accion, punto) {
      if (accion === 'editar') abrirEditar(punto);
      if (accion === 'eliminar') eliminar(punto);
    }
  });

  el('btn-nuevo-anclaje').addEventListener('click', abrirNuevo);
  cargarAnclajes();
}
