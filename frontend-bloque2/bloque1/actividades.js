import * as api from './apiBloque1.js';
import { crearTabla } from './tabla.js';
import { abrirFormulario } from './formulario.js';
import { el, esc, hoy, mostrarMensaje, claveHito, leerClaveHito, opcionesHitos } from './utilidades.js';

let tabla;
let selectVigencia;

// una actividad puede estar en curso, ser proxima o haber terminado
function vigencia(a) {
  const dia = hoy();
  if (a.fechaFin < dia) return { texto: 'Finalizada', clase: '', orden: 3 };
  if (a.fechaInicio > dia) return { texto: 'Próxima', clase: 'badge-ambar', orden: 2 };
  return { texto: 'En curso', clase: 'badge-verde', orden: 1 };
}

export async function cargarActividades() {
  const res = await api.listarActividades();
  if (!res.ok) {
    mostrarMensaje(res.mensaje, 'err');
    return;
  }
  tabla.setDatos(res.datos || []);
}

async function despuesDeCambiar(texto) {
  mostrarMensaje(texto, 'ok');
  await cargarActividades();
}

// la lista de hitos se pide cada vez que se abre el formulario, asi siempre esta al dia
async function abrirNueva() {
  const res = await api.listarHitos();
  if (!res.ok) {
    mostrarMensaje(res.mensaje, 'err');
    return;
  }

  abrirFormulario({
    titulo: 'Nueva actividad cultural',
    campos: [
      { id: 'hito', etiqueta: 'Hito', tipo: 'select', ancho: true, requerido: true, opciones: opcionesHitos(res.datos) },
      { id: 'nombre', etiqueta: 'Nombre de la actividad', tipo: 'text', requerido: true, largo: 120 },
      { id: 'fechaInicio', etiqueta: 'Fecha de inicio', tipo: 'date', requerido: true },
      { id: 'fechaFin', etiqueta: 'Fecha de fin', tipo: 'date', requerido: true },
      { id: 'descripcion', etiqueta: 'Descripción', tipo: 'textarea', largo: 500 }
    ],
    alGuardar: async function (v) {
      if (v.fechaInicio > v.fechaFin) {
        return { ok: false, mensaje: 'La fecha de inicio no puede ser después de la fecha de fin (RR-22).' };
      }
      const r = await api.registrarActividad(leerClaveHito(v.hito), v);
      if (!r.ok) return r;
      await despuesDeCambiar('La actividad "' + v.nombre + '" fue registrada.');
      return { ok: true };
    }
  });
}

function abrirEditar(a) {
  abrirFormulario({
    titulo: 'Editar actividad cultural',
    texto: 'El hito y el nombre identifican a la actividad, por eso no se pueden cambiar. Se pueden modificar las fechas y la descripción.',
    campos: [
      { id: 'hito', etiqueta: 'Hito', tipo: 'select', ancho: true, valor: claveHito(a), deshabilitado: true,
        opciones: [{ valor: claveHito(a), texto: a.nombreHito + ' (' + a.nombreEstado + ' › ' + a.nombreMunicipio + ')' }] },
      { id: 'nombre', etiqueta: 'Nombre de la actividad', tipo: 'text', valor: a.nombreActividad, deshabilitado: true },
      { id: 'fechaInicio', etiqueta: 'Fecha de inicio', tipo: 'date', valor: a.fechaInicio, requerido: true },
      { id: 'fechaFin', etiqueta: 'Fecha de fin', tipo: 'date', valor: a.fechaFin, requerido: true },
      { id: 'descripcion', etiqueta: 'Descripción', tipo: 'textarea', valor: a.descripcion || '', largo: 500 }
    ],
    alGuardar: async function (v) {
      if (v.fechaInicio > v.fechaFin) {
        return { ok: false, mensaje: 'La fecha de inicio no puede ser después de la fecha de fin (RR-22).' };
      }
      const r = await api.actualizarActividad(a, v);
      if (!r.ok) return r;
      await despuesDeCambiar('La actividad "' + a.nombreActividad + '" fue actualizada.');
      return { ok: true };
    }
  });
}

async function eliminar(a) {
  if (!confirm('¿Seguro que deseas eliminar la actividad "' + a.nombreActividad + '"?')) return;

  const res = await api.eliminarActividad(a);
  if (res.ok) {
    await despuesDeCambiar('La actividad "' + a.nombreActividad + '" fue eliminada.');
  } else {
    mostrarMensaje(res.mensaje, 'err');
  }
}

export function iniciarActividades() {
  tabla = crearTabla({
    contenedor: el('tabla-actividades'),
    columnas: [
      { clave: 'nombreActividad', titulo: 'Actividad', html: function (a) { return '<strong>' + esc(a.nombreActividad) + '</strong>'; } },
      { clave: 'nombreHito', titulo: 'Hito', html: function (a) {
        return esc(a.nombreHito) + '<br><span class="texto-suave">' + esc(a.nombreEstado + ' › ' + a.nombreMunicipio) + '</span>';
      } },
      { clave: 'fechaInicio', titulo: 'Inicio' },
      { clave: 'fechaFin', titulo: 'Fin' },
      { clave: 'vigencia', titulo: 'Estado', ordenar: function (a) { return vigencia(a).orden; }, html: function (a) {
        const v = vigencia(a);
        return '<span class="badge ' + v.clase + '">' + v.texto + '</span>';
      } },
      { clave: 'descripcion', titulo: 'Descripción' }
    ],
    acciones: [
      { accion: 'editar', texto: 'Editar', clase: 'solo-total' },
      { accion: 'eliminar', texto: 'Eliminar', clase: 'solo-total btn-peligro' }
    ],
    ordenInicial: 'fechaInicio',
    placeholder: 'Buscar actividad, hito o estado...',
    vacio: 'No hay actividades con esos filtros.',
    textoBusqueda: function (a) {
      return [a.nombreActividad, a.nombreHito, a.nombreEstado, a.nombreMunicipio, a.nombreParroquia, a.descripcion].join(' ');
    },
    alAccion: function (accion, actividad) {
      if (accion === 'editar') abrirEditar(actividad);
      if (accion === 'eliminar') eliminar(actividad);
    }
  });

  selectVigencia = document.createElement('select');
  selectVigencia.setAttribute('aria-label', 'Filtrar por vigencia');
  selectVigencia.innerHTML = '<option value="todas">Todas las actividades</option>'
    + '<option value="vigentes">Vigentes y próximas</option>'
    + '<option value="finalizadas">Finalizadas</option>';
  tabla.extra.appendChild(selectVigencia);
  tabla.setFiltro(function (a) {
    const v = vigencia(a).orden;
    if (selectVigencia.value === 'vigentes') return v !== 3;
    if (selectVigencia.value === 'finalizadas') return v === 3;
    return true;
  });
  selectVigencia.addEventListener('change', function () { tabla.refrescar(); });

  el('btn-nueva-actividad').addEventListener('click', abrirNueva);
  cargarActividades();
}
