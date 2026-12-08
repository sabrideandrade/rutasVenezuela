import * as api from './apiBloque3.js';
import { crearTablaServidor } from './tablaServidor.js';
import { abrirFormulario } from '../bloque1/formulario.js';
import { el, esc, mostrarMensaje } from '../bloque1/utilidades.js';
import { usuarioActual, puede } from './sesion.js';
import {
  etiqueta, siNo, texto, leerLista, tramosATexto, leerTramos, opciones, selectFiltro, datoFicha
} from './utilidadesB3.js';

let tabla;
let filtroEstado = '';

const estadosVia = ['habilitada', 'cierreTotal', 'cerradaPermanentemente'];
const tiposVia = ['avenida', 'calle', 'carretera', 'bulevar', 'puente', 'escalinata', 'sendero', 'camineria', 'viaFerrea', 'sistemaCable'];
const condiciones = ['asfalto', 'concreto', 'adoquín', 'adoquinado peatonal', 'tierra', 'tierra y piedra', 'subterráneo', 'aéreo'];
const modos = ['peatonal', 'bicicleta', 'vehiculoParticular', 'vehiculoAdaptado', 'transportePublico', 'metro', 'cable', 'trolebus', 'autobus', 'embarcacion'];

const ayudaTramos = 'Un tramo por línea con 6 números: latitud inicio, longitud inicio, elevación inicio, latitud fin, longitud fin, elevación fin. '
  + 'Ejemplo: 10.5061, -66.9146, 900, 10.5003, -66.9078, 905';

export function cargarVias() {
  return tabla.desdeInicio();
}

async function despuesDeCambiar(textoOk) {
  mostrarMensaje(textoOk, 'ok');
  el('ficha-via').style.display = 'none';
  await tabla.recargar();
}

function abrirNueva() {
  abrirFormulario({
    titulo: 'Nueva vía',
    texto: 'Toda vía se registra con al menos un tramo (RR-51). ' + ayudaTramos,
    campos: [
      { id: 'codigoVia', etiqueta: 'Código', requerido: true, largo: 30 },
      { id: 'nombreVia', etiqueta: 'Nombre', requerido: true, largo: 120 },
      { id: 'tipoVia', etiqueta: 'Tipo de vía', tipo: 'lista', requerido: true, largo: 40, opciones: tiposVia },
      { id: 'condicionTerreno', etiqueta: 'Condición del terreno', tipo: 'lista', requerido: true, largo: 40, opciones: condiciones },
      { id: 'desnivel', etiqueta: 'Desnivel (m)', tipo: 'number' },
      { id: 'modos', etiqueta: 'Modos de recorrido (separados por coma)', ancho: true, valor: 'peatonal' },
      { id: 'tramos', etiqueta: 'Tramos', tipo: 'textarea', requerido: true }
    ],
    alGuardar: async function (v) {
      const t = leerTramos(v.tramos);
      if (t.error) return { ok: false, mensaje: t.error };
      const res = await api.crearVia(usuarioActual(), {
        codigoVia: v.codigoVia, nombreVia: v.nombreVia, tipoVia: v.tipoVia, condicionTerreno: v.condicionTerreno,
        desnivel: v.desnivel, modos: leerLista(v.modos), tramos: t.tramos
      });
      if (res.ok) await despuesDeCambiar('La vía ' + v.codigoVia + ' fue registrada con ' + t.tramos.length + ' tramo(s).');
      return res;
    }
  });
}

async function abrirEditar(fila) {
  const res = await api.consultarVia(fila.codigoVia);
  if (!res.ok) return mostrarMensaje(res.mensaje, 'err');
  const v = res.datos;
  abrirFormulario({
    titulo: 'Editar vía ' + v.codigoVia,
    texto: 'Al pasar una vía a cierre total, sus paradas pasan a mantenimiento si no tienen otra vía disponible (RR-57).',
    campos: [
      { id: 'nombreVia', etiqueta: 'Nombre', requerido: true, largo: 120, valor: v.nombreVia },
      { id: 'tipoVia', etiqueta: 'Tipo de vía', tipo: 'lista', requerido: true, largo: 40, opciones: tiposVia, valor: v.tipoVia },
      { id: 'condicionTerreno', etiqueta: 'Condición del terreno', tipo: 'lista', requerido: true, largo: 40, opciones: condiciones, valor: v.condicionTerreno },
      { id: 'desnivel', etiqueta: 'Desnivel (m)', tipo: 'number', valor: v.desnivel },
      { id: 'estadoVia', etiqueta: 'Estado', tipo: 'select', opciones: opciones(estadosVia), valor: v.estadoVia },
      { id: 'modos', etiqueta: 'Modos de recorrido (separados por coma)', ancho: true, valor: (v.modos || []).join(', ') }
    ],
    alGuardar: async function (d) {
      const r = await api.actualizarVia(usuarioActual(), v.codigoVia, {
        nombreVia: d.nombreVia, tipoVia: d.tipoVia, condicionTerreno: d.condicionTerreno,
        desnivel: d.desnivel, estadoVia: d.estadoVia, modos: leerLista(d.modos)
      });
      if (r.ok) await despuesDeCambiar('La vía ' + v.codigoVia + ' fue actualizada.');
      return r;
    }
  });
}

async function abrirTramos(fila) {
  const res = await api.consultarVia(fila.codigoVia);
  if (!res.ok) return mostrarMensaje(res.mensaje, 'err');
  const v = res.datos;
  abrirFormulario({
    titulo: 'Tramos de la vía ' + v.codigoVia,
    texto: 'Los tramos se reemplazan completos y se numeran de nuevo. No se puede si la vía tiene incidencias abiertas. ' + ayudaTramos,
    campos: [{ id: 'tramos', etiqueta: 'Tramos', tipo: 'textarea', requerido: true, valor: tramosATexto(v.tramos) }],
    alGuardar: async function (d) {
      const t = leerTramos(d.tramos);
      if (t.error) return { ok: false, mensaje: t.error };
      const r = await api.reemplazarTramos(usuarioActual(), v.codigoVia, t.tramos);
      if (r.ok) await despuesDeCambiar('Los tramos de la vía ' + v.codigoVia + ' fueron actualizados.');
      return r;
    }
  });
}

async function eliminar(fila) {
  if (!confirm('¿Seguro que deseas eliminar la vía "' + fila.nombreVia + '"? Se borran también sus tramos.')) return;
  const res = await api.eliminarVia(usuarioActual(), fila.codigoVia);
  if (res.ok) {
    await despuesDeCambiar('La vía ' + fila.codigoVia + ' fue eliminada.');
  } else {
    mostrarMensaje(res.mensaje, 'err');
  }
}

async function verFicha(fila) {
  const res = await api.consultarVia(fila.codigoVia);
  if (!res.ok) return mostrarMensaje(res.mensaje, 'err');
  const v = res.datos;
  const ficha = el('ficha-via');

  const tramos = (v.tramos || []).map(function (t) {
    return '<tr><td>' + t.numeroTramo + '</td><td>' + t.inicioLatitud + ', ' + t.inicioLongitud + ' (' + t.inicioElevacion + ' m)</td>'
      + '<td>' + t.finLatitud + ', ' + t.finLongitud + ' (' + t.finElevacion + ' m)</td></tr>';
  }).join('');
  const paradas = (v.paradas || []).map(function (p) {
    return '<li>' + esc(p.codigoOficial) + ' · ' + esc(p.nombreParada) + ' ' + etiqueta(p.disponibilidadOperativa) + '</li>';
  }).join('');
  const incidencias = (v.incidenciasActivas || []).map(function (i) {
    return '<li>N° ' + i.numeroReporte + ' · ' + esc(i.tipoIncidencia) + ' en el tramo ' + i.numeroTramo + ' ' + etiqueta(i.severidad) + '</li>';
  }).join('');

  ficha.innerHTML = '<div class="flex-entre"><h2 style="margin:0;">' + esc(v.codigoVia + ' · ' + v.nombreVia) + '</h2>'
    + '<button type="button" class="btn btn-pequeno" id="cerrar-ficha-via">Cerrar</button></div>'
    + '<div class="grid-ficha">'
    + datoFicha('Tipo', esc(texto(v.tipoVia)))
    + datoFicha('Condición del terreno', esc(v.condicionTerreno))
    + datoFicha('Desnivel', v.desnivel === null ? '—' : esc(v.desnivel + ' m'))
    + datoFicha('Estado', etiqueta(v.estadoVia))
    + datoFicha('Operativa (sin incidencias activas)', siNo(v.operativa))
    + datoFicha('Modos de recorrido', esc((v.modos || []).join(', ') || '—'))
    + '</div>'
    + '<h3>Tramos</h3><div class="tabla-wrap"><table><thead><tr><th>N°</th><th>Inicio</th><th>Fin</th></tr></thead><tbody>' + tramos + '</tbody></table></div>'
    + '<h3>Paradas en esta vía</h3>' + (paradas ? '<ul class="lista-b3">' + paradas + '</ul>' : '<p class="texto-suave">Ninguna.</p>')
    + '<h3>Incidencias activas</h3>' + (incidencias ? '<ul class="lista-b3">' + incidencias + '</ul>' : '<p class="texto-suave">Ninguna.</p>');
  ficha.style.display = 'block';
  el('cerrar-ficha-via').onclick = function () { ficha.style.display = 'none'; };
  ficha.scrollIntoView({ behavior: 'smooth', block: 'nearest' });
}

export function iniciarVias() {
  tabla = crearTablaServidor({
    contenedor: el('tabla-vias'),
    columnas: [
      { clave: 'codigoVia', titulo: 'Código' },
      { clave: 'nombreVia', titulo: 'Vía' },
      { clave: 'tipoVia', titulo: 'Tipo', valor: function (f) { return texto(f.tipoVia); } },
      { clave: 'condicionTerreno', titulo: 'Terreno' },
      { clave: 'desnivel', titulo: 'Desnivel (m)' },
      { clave: 'estadoVia', titulo: 'Estado', html: function (f) { return etiqueta(f.estadoVia); } },
      { clave: 'cantidadTramos', titulo: 'Tramos' },
      { clave: 'cantidadParadas', titulo: 'Paradas' },
      { clave: 'incidenciasActivas', titulo: 'Incid. activas' }
    ],
    acciones: [
      { accion: 'ver', texto: 'Ver' },
      { accion: 'editar', texto: 'Editar', mostrar: function () { return puede('gestionar'); } },
      { accion: 'tramos', texto: 'Tramos', mostrar: function () { return puede('gestionar'); } },
      { accion: 'eliminar', texto: 'Eliminar', clase: 'btn-peligro', mostrar: function () { return puede('eliminar'); } }
    ],
    ordenInicial: 'nombreVia',
    placeholder: 'Buscar por código, nombre o tipo...',
    vacio: 'No hay vías que coincidan.',
    cargar: function (p) { return api.listarVias(p, filtroEstado); },
    alError: function (m) { mostrarMensaje(m, 'err'); },
    alAccion: function (accion, fila) {
      if (accion === 'ver') verFicha(fila);
      if (accion === 'editar') abrirEditar(fila);
      if (accion === 'tramos') abrirTramos(fila);
      if (accion === 'eliminar') eliminar(fila);
    }
  });

  tabla.extra.appendChild(selectFiltro(estadosVia, 'Todos los estados', function (v) {
    filtroEstado = v;
    tabla.desdeInicio();
  }));

  el('btn-nueva-via').addEventListener('click', abrirNueva);
}
