import * as api from './apiBloque1.js';
import { crearTabla } from './tabla.js';
import { abrirFormulario } from './formulario.js';
import { el, mostrarMensaje } from './utilidades.js';

let tabla;
let categorias = [];

export async function cargarCategorias() {
  const res = await api.consultarCategorias();
  if (!res.ok) {
    mostrarMensaje(res.mensaje, 'err');
    return;
  }

  categorias = (res.datos || []).map(function (c) {
    const cantidad = c.cantidadhitos !== undefined ? c.cantidadhitos : c.cantidadHitos;
    return { nombre: c.categoria, descripcion: c.descripcion || '', hitos: Number(cantidad) };
  });
  tabla.setDatos(categorias);
}

async function despuesDeCambiar(texto) {
  mostrarMensaje(texto, 'ok');
  await cargarCategorias();
  // los formularios de hitos usan esta lista
  document.dispatchEvent(new Event('catalogos-cambiaron'));
}

function abrirNueva() {
  abrirFormulario({
    titulo: 'Nueva categoría',
    campos: [
      { id: 'nombre', etiqueta: 'Nombre', tipo: 'text', requerido: true, largo: 60 },
      { id: 'descripcion', etiqueta: 'Descripción', tipo: 'textarea', largo: 300 }
    ],
    alGuardar: async function (v) {
      const res = await api.registrarCategoria(v.nombre, v.descripcion);
      if (!res.ok) return res;
      await despuesDeCambiar('La categoría "' + v.nombre + '" fue registrada.');
      return { ok: true };
    }
  });
}

function abrirEditar(c) {
  abrirFormulario({
    titulo: 'Editar categoría',
    texto: 'El nombre no se puede cambiar porque identifica a la categoría en los hitos. Solo se modifica la descripción.',
    campos: [
      { id: 'nombre', etiqueta: 'Nombre', tipo: 'text', valor: c.nombre, deshabilitado: true },
      { id: 'descripcion', etiqueta: 'Descripción', tipo: 'textarea', valor: c.descripcion, largo: 300 }
    ],
    alGuardar: async function (v) {
      const res = await api.actualizarCategoria(c.nombre, v.descripcion);
      if (!res.ok) return res;
      await despuesDeCambiar('La categoría "' + c.nombre + '" fue actualizada.');
      return { ok: true };
    }
  });
}

async function eliminar(c) {
  if (!confirm('¿Seguro que deseas eliminar la categoría "' + c.nombre + '"?')) return;

  const res = await api.eliminarCategoria(c.nombre);
  if (res.ok) {
    await despuesDeCambiar('La categoría "' + c.nombre + '" fue eliminada.');
  } else {
    // el mensaje viene de la base de datos
    mostrarMensaje(res.mensaje, 'err');
  }
}

export function iniciarCategorias() {
  tabla = crearTabla({
    contenedor: el('tabla-categorias'),
    columnas: [
      { clave: 'nombre', titulo: 'Categoría' },
      { clave: 'descripcion', titulo: 'Descripción' },
      { clave: 'hitos', titulo: 'Hitos' }
    ],
    acciones: [
      { accion: 'editar', texto: 'Editar', clase: 'solo-total' },
      { accion: 'eliminar', texto: 'Eliminar', clase: 'solo-total btn-peligro' }
    ],
    ordenInicial: 'nombre',
    placeholder: 'Buscar categoría...',
    vacio: 'No hay categorías con ese texto.',
    alAccion: function (accion, categoria) {
      if (accion === 'editar') abrirEditar(categoria);
      if (accion === 'eliminar') eliminar(categoria);
    }
  });

  el('btn-nueva-categoria').addEventListener('click', abrirNueva);
  cargarCategorias();
}
