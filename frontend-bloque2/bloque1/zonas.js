import * as api from './apiBloque1.js';
import { crearTabla } from './tabla.js';
import { abrirFormulario } from './formulario.js';
import { el, esc, mostrarMensaje, unicos } from './utilidades.js';

let tabla;
let zonas = [];
let selectEstado;

// los formularios de hitos usan estas listas, por eso se avisa cuando cambian
function avisarCambio() {
  document.dispatchEvent(new Event('catalogos-cambiaron'));
}

export async function cargarZonas() {
  const res = await api.consultarZonas();
  if (!res.ok) {
    mostrarMensaje(res.mensaje, 'err');
    return;
  }

  zonas = (res.datos || []).map(function (z) {
    const cantidad = z.cantidadhitos !== undefined ? z.cantidadhitos : z.cantidadHitos;
    return { estado: z.estado, municipio: z.municipio, parroquia: z.parroquia, hitos: Number(cantidad) };
  });
  tabla.setDatos(zonas);

  const actual = selectEstado.value;
  selectEstado.innerHTML = '<option value="">Todos los estados</option>'
    + unicos(zonas.map(function (z) { return z.estado; })).map(function (e) {
      return '<option value="' + esc(e) + '">' + esc(e) + '</option>';
    }).join('');
  selectEstado.value = actual;
  tabla.refrescar();
}

async function despuesDeCambiar(texto) {
  mostrarMensaje(texto, 'ok');
  await cargarZonas();
  avisarCambio();
}

function abrirNueva() {
  abrirFormulario({
    titulo: 'Nueva zona',
    texto: 'Escribe la parroquia con su municipio y su estado. Lo que todavía no exista se crea. '
      + 'Todo estado debe tener al menos un municipio y todo municipio al menos una parroquia.',
    campos: [
      { id: 'estado', etiqueta: 'Estado', tipo: 'lista', requerido: true, largo: 60,
        opciones: unicos(zonas.map(function (z) { return z.estado; })) },
      { id: 'municipio', etiqueta: 'Municipio', tipo: 'lista', requerido: true, largo: 80, opciones: [] },
      { id: 'parroquia', etiqueta: 'Parroquia', tipo: 'text', requerido: true, largo: 80 }
    ],
    // el municipio sugiere los que ya existen en el estado escrito
    alCambiar: function (id, ctl) {
      if (id === null || id === 'estado') {
        const estado = ctl.valor('estado');
        ctl.setOpciones('municipio', unicos(zonas.filter(function (z) { return z.estado === estado; })
          .map(function (z) { return z.municipio; })));
      }
    },
    alGuardar: async function (v) {
      const existe = zonas.some(function (z) {
        return z.estado === v.estado && z.municipio === v.municipio && z.parroquia === v.parroquia;
      });
      if (existe) return { ok: false, mensaje: 'Esa zona ya está registrada.' };

      const res = await api.registrarZona(v.estado, v.municipio, v.parroquia);
      if (!res.ok) return res;
      await despuesDeCambiar('La zona ' + v.estado + ' › ' + v.municipio + ' › ' + v.parroquia + ' fue registrada.');
      return { ok: true };
    }
  });
}

function nombreDelNivel(z, nivel) {
  if (nivel === 'estado') return z.estado;
  if (nivel === 'municipio') return z.municipio;
  return z.parroquia;
}

function abrirEditar(z) {
  abrirFormulario({
    titulo: 'Editar zona',
    texto: 'Zona: ' + z.estado + ' › ' + z.municipio + ' › ' + z.parroquia
      + '. El cambio de nombre se refleja en los hitos que pertenecen a esa zona.',
    campos: [
      { id: 'nivel', etiqueta: 'Qué deseas cambiar', tipo: 'select', valor: 'parroquia', opciones: [
        { valor: 'parroquia', texto: 'Nombre de la parroquia' },
        { valor: 'municipio', texto: 'Nombre del municipio' },
        { valor: 'estado', texto: 'Nombre del estado' }
      ] },
      { id: 'nombre', etiqueta: 'Nuevo nombre', tipo: 'text', requerido: true, largo: 80 }
    ],
    // al elegir el nivel se escribe el nombre actual para modificarlo
    alCambiar: function (id, ctl) {
      if (id === null || id === 'nivel') ctl.poner('nombre', nombreDelNivel(z, ctl.valor('nivel')));
    },
    alGuardar: async function (v) {
      if (v.nombre === nombreDelNivel(z, v.nivel)) {
        return { ok: false, mensaje: 'El nombre es el mismo que ya tiene.' };
      }
      let res;
      if (v.nivel === 'parroquia') {
        res = await api.actualizarZona(z.estado, z.municipio, z.parroquia, v.nombre);
      } else if (v.nivel === 'municipio') {
        res = await api.actualizarZona(z.estado, z.municipio, null, v.nombre);
      } else {
        res = await api.actualizarZona(z.estado, null, null, v.nombre);
      }
      if (!res.ok) return res;
      await despuesDeCambiar('El nombre fue actualizado.');
      return { ok: true };
    }
  });
}

function abrirEliminar(z) {
  abrirFormulario({
    titulo: 'Eliminar zona',
    texto: 'Zona: ' + z.estado + ' › ' + z.municipio + ' › ' + z.parroquia
      + '. No se puede eliminar una zona que tenga hitos registrados ni una que esté usada en rutas.',
    textoGuardar: 'Eliminar',
    peligro: true,
    campos: [
      { id: 'nivel', etiqueta: 'Qué deseas eliminar', tipo: 'select', valor: 'parroquia', opciones: [
        { valor: 'parroquia', texto: 'Solo la parroquia ' + z.parroquia },
        { valor: 'municipio', texto: 'El municipio ' + z.municipio + ' completo, con todas sus parroquias' },
        { valor: 'estado', texto: 'El estado ' + z.estado + ' completo, con todos sus municipios y parroquias' }
      ] }
    ],
    alGuardar: async function (v) {
      const municipio = v.nivel === 'estado' ? null : z.municipio;
      const parroquia = v.nivel === 'parroquia' ? z.parroquia : null;
      const res = await api.eliminarZona(z.estado, municipio, parroquia);
      if (!res.ok) return res;
      await despuesDeCambiar('La zona fue eliminada.');
      return { ok: true };
    }
  });
}

export function iniciarZonas() {
  tabla = crearTabla({
    contenedor: el('tabla-zonas'),
    columnas: [
      { clave: 'estado', titulo: 'Estado' },
      { clave: 'municipio', titulo: 'Municipio' },
      { clave: 'parroquia', titulo: 'Parroquia' },
      { clave: 'hitos', titulo: 'Hitos' }
    ],
    acciones: [
      { accion: 'editar', texto: 'Editar', clase: 'solo-total' },
      { accion: 'eliminar', texto: 'Eliminar', clase: 'solo-total btn-peligro' }
    ],
    ordenInicial: 'estado',
    placeholder: 'Buscar estado, municipio o parroquia...',
    vacio: 'No hay zonas con esos filtros.',
    alAccion: function (accion, zona) {
      if (accion === 'editar') abrirEditar(zona);
      if (accion === 'eliminar') abrirEliminar(zona);
    }
  });

  selectEstado = document.createElement('select');
  selectEstado.setAttribute('aria-label', 'Filtrar por estado');
  tabla.extra.appendChild(selectEstado);
  tabla.setFiltro(function (z) {
    return !selectEstado.value || z.estado === selectEstado.value;
  });
  selectEstado.addEventListener('change', function () { tabla.refrescar(); });

  el('btn-nueva-zona').addEventListener('click', abrirNueva);
  cargarZonas();
}
