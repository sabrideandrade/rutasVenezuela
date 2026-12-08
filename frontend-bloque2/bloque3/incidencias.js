import * as api from './apiBloque3.js';
import { listarHitos } from '../bloque1/apiBloque1.js';
import { crearTablaServidor } from './tablaServidor.js';
import { abrirFormulario } from '../bloque1/formulario.js';
import { el, esc, mostrarMensaje, opcionesHitos, leerClaveHito } from '../bloque1/utilidades.js';
import { usuarioActual, puede, rolActual } from './sesion.js';
import { etiqueta, texto, fecha, fechaParaInput, fechaDeInput, opciones, selectFiltro, datoFicha } from './utilidadesB3.js';

let tabla;
const filtros = { confirmacion: '', reporte: '', severidad: '' };

const severidades = ['bajo', 'medio', 'critico'];
const tiposIncidencia = ['bache', 'derrumbe', 'inundacion', 'obstaculo', 'manifestacion', 'iluminacion', 'senalizacion',
  'limpieza', 'mantenimiento', 'restauracion', 'fallaSuministro'];

export function cargarIncidencias() {
  return tabla.desdeInicio();
}

async function despuesDeCambiar(textoOk) {
  mostrarMensaje(textoOk, 'ok');
  el('ficha-incidencia').style.display = 'none';
  await tabla.recargar();
}

function sinUsuario() {
  if (usuarioActual() === null) {
    mostrarMensaje('No hay un usuario seleccionado para el rol ' + rolActual() + '.', 'err');
    return true;
  }
  return false;
}

async function abrirReportar() {
  if (sinUsuario()) return;
  const [vias, hitos] = await Promise.all([
    api.listarVias({ busqueda: null, orden: 'codigoVia', direccion: 'asc', limite: 100, pagina: 1 }),
    listarHitos()
  ]);
  if (!vias.ok) return mostrarMensaje(vias.mensaje, 'err');
  if (!hitos.ok) return mostrarMensaje(hitos.mensaje, 'err');

  const opcionesVias = [{ valor: '', texto: 'Ninguna (la incidencia es en un hito)' }].concat((vias.datos || []).map(function (v) {
    return { valor: v.codigoVia, texto: v.codigoVia + ' · ' + v.nombreVia + ' (' + v.cantidadTramos + ' tramos)' };
  }));
  const listaHitos = opcionesHitos(hitos.datos || []);
  listaHitos[0].texto = 'Ninguno (la incidencia es en un tramo de vía)';

  abrirFormulario({
    titulo: 'Reportar incidencia',
    texto: 'La incidencia afecta a un tramo de una vía o a un hito, no a los dos (RR-62). '
      + (rolActual() === 'institucion'
        ? 'Como institución, queda confirmada y activa de una vez.'
        : 'Queda preliminar hasta que una institución la confirme.'),
    campos: [
      { id: 'tipoIncidencia', etiqueta: 'Tipo de incidencia', tipo: 'lista', requerido: true, largo: 40, opciones: tiposIncidencia },
      { id: 'severidad', etiqueta: 'Severidad', tipo: 'select', opciones: opciones(severidades), valor: 'medio' },
      { id: 'fechaDeteccion', etiqueta: 'Fecha y hora de detección', tipo: 'datetime-local', requerido: true, valor: fechaParaInput() },
      { id: 'fechaEstimada', etiqueta: 'Fecha estimada de resolución', tipo: 'datetime-local', requerido: true },
      { id: 'codigoVia', etiqueta: 'Vía', tipo: 'select', opciones: opcionesVias },
      { id: 'numeroTramo', etiqueta: 'Número de tramo', tipo: 'number' },
      { id: 'hito', etiqueta: 'Hito', tipo: 'select', opciones: listaHitos, ancho: true },
      { id: 'narrativa', etiqueta: 'Narrativa', tipo: 'textarea', requerido: true }
    ],
    alGuardar: async function (v) {
      const enVia = Boolean(v.codigoVia);
      const enHito = Boolean(v.hito);
      if (enVia === enHito) return { ok: false, mensaje: 'Elige una vía con su tramo o un hito, pero no los dos (RR-62).' };
      if (enVia && !v.numeroTramo) return { ok: false, mensaje: 'Indica el número de tramo de la vía.' };
      const res = await api.reportarIncidencia(usuarioActual(), {
        tipoIncidencia: v.tipoIncidencia, severidad: v.severidad, narrativa: v.narrativa,
        fechaDeteccion: fechaDeInput(v.fechaDeteccion), fechaEstimada: fechaDeInput(v.fechaEstimada),
        codigoVia: enVia ? v.codigoVia : null, numeroTramo: enVia ? v.numeroTramo : null,
        hito: enHito ? leerClaveHito(v.hito) : null
      });
      if (res.ok) await despuesDeCambiar('La incidencia N° ' + res.datos.numeroReporte + ' fue reportada ('
        + texto(res.datos.estadoConfirmacion).toLowerCase() + ').');
      return res;
    }
  });
}

async function abrirEditar(fila) {
  const res = await api.consultarIncidencia(fila.numeroReporte);
  if (!res.ok) return mostrarMensaje(res.mensaje, 'err');
  const i = res.datos;
  abrirFormulario({
    titulo: 'Editar incidencia N° ' + i.numeroReporte,
    texto: 'Solo quien la reportó puede editarla, y solo mientras esté preliminar.',
    campos: [
      { id: 'tipoIncidencia', etiqueta: 'Tipo de incidencia', tipo: 'lista', requerido: true, largo: 40, opciones: tiposIncidencia, valor: i.tipoIncidencia },
      { id: 'severidad', etiqueta: 'Severidad', tipo: 'select', opciones: opciones(severidades), valor: i.severidad },
      { id: 'fechaEstimada', etiqueta: 'Fecha estimada de resolución', tipo: 'datetime-local', requerido: true, valor: fechaParaInput(i.fechaEstimadaResolucion) },
      { id: 'narrativa', etiqueta: 'Narrativa', tipo: 'textarea', requerido: true, valor: i.narrativa }
    ],
    alGuardar: async function (v) {
      const r = await api.actualizarIncidencia(usuarioActual(), i.numeroReporte, {
        tipoIncidencia: v.tipoIncidencia, severidad: v.severidad, narrativa: v.narrativa, fechaEstimada: fechaDeInput(v.fechaEstimada)
      });
      if (r.ok) await despuesDeCambiar('La incidencia N° ' + i.numeroReporte + ' fue actualizada.');
      return r;
    }
  });
}

async function eliminar(fila) {
  if (!confirm('¿Seguro que deseas retirar la incidencia N° ' + fila.numeroReporte + '?')) return;
  const res = await api.eliminarIncidencia(usuarioActual(), fila.numeroReporte);
  if (res.ok) {
    await despuesDeCambiar('La incidencia N° ' + fila.numeroReporte + ' fue retirada.');
  } else {
    mostrarMensaje(res.mensaje, 'err');
  }
}

function abrirConfirmar(fila) {
  abrirFormulario({
    titulo: 'Confirmar incidencia N° ' + fila.numeroReporte,
    texto: 'La institución valida el hecho y ratifica la severidad. La incidencia pasa a activa (RR-67).',
    textoGuardar: 'Confirmar',
    campos: [{ id: 'severidad', etiqueta: 'Severidad', tipo: 'select', opciones: opciones(severidades), valor: fila.severidad }],
    alGuardar: async function (v) {
      const r = await api.confirmarIncidencia(usuarioActual(), fila.numeroReporte, v.severidad);
      if (r.ok) await despuesDeCambiar('La incidencia N° ' + fila.numeroReporte + ' fue confirmada y está activa.');
      return r;
    }
  });
}

function abrirProrrogar(fila) {
  abrirFormulario({
    titulo: 'Prorrogar incidencia N° ' + fila.numeroReporte,
    texto: 'Fecha vigente: ' + fecha(fila.fechaVigente) + '. La nueva fecha debe ser posterior y llevar justificación (RR-70).',
    textoGuardar: 'Prorrogar',
    campos: [
      { id: 'nuevaFecha', etiqueta: 'Nueva fecha de resolución', tipo: 'datetime-local', requerido: true },
      { id: 'justificacion', etiqueta: 'Justificación', tipo: 'textarea', requerido: true }
    ],
    alGuardar: async function (v) {
      const r = await api.prorrogarIncidencia(usuarioActual(), fila.numeroReporte, fechaDeInput(v.nuevaFecha), v.justificacion);
      if (r.ok) await despuesDeCambiar('La incidencia N° ' + fila.numeroReporte + ' fue prorrogada.');
      return r;
    }
  });
}

async function cerrar(fila) {
  if (!confirm('¿Cerrar la incidencia N° ' + fila.numeroReporte + ' como resuelta? (RR-69)')) return;
  const res = await api.cerrarIncidencia(usuarioActual(), fila.numeroReporte);
  if (res.ok) {
    await despuesDeCambiar('La incidencia N° ' + fila.numeroReporte + ' fue cerrada como resuelta.');
  } else {
    mostrarMensaje(res.mensaje, 'err');
  }
}

async function verFicha(fila) {
  const res = await api.consultarIncidencia(fila.numeroReporte);
  if (!res.ok) return mostrarMensaje(res.mensaje, 'err');
  const i = res.datos;
  const ficha = el('ficha-incidencia');
  const afecta = i.nombreHito
    ? 'Hito: ' + i.nombreHito + ' (' + i.nombreMunicipioHito + ', ' + i.nombreEstadoHito + ')'
    : 'Vía ' + i.codigoVia + ' · ' + (i.nombreVia || '') + ', tramo ' + i.numeroTramo;
  const prorrogas = (i.prorrogas || []).map(function (p) {
    return '<li>' + esc(fecha(p.nuevaFecha)) + ' · ' + esc(p.justificacion) + '</li>';
  }).join('');

  ficha.innerHTML = '<div class="flex-entre"><h2 style="margin:0;">Incidencia N° ' + i.numeroReporte + ' · ' + esc(texto(i.tipoIncidencia)) + '</h2>'
    + '<button type="button" class="btn btn-pequeno" id="cerrar-ficha-incidencia">Cerrar</button></div>'
    + '<div class="grid-ficha">'
    + datoFicha('Afecta a', esc(afecta))
    + datoFicha('Severidad', etiqueta(i.severidad))
    + datoFicha('Confirmación', etiqueta(i.estadoConfirmacion))
    + datoFicha('Estado del reporte', etiqueta(i.estadoReporte))
    + datoFicha('Detectada', esc(fecha(i.fechaHoraDeteccion)))
    + datoFicha('Resolución vigente', esc(fecha(i.fechaVigente)) + (i.vencida ? ' <span class="etiqueta-estado critico">Vencida</span>' : ''))
    + datoFicha('Reportada por', esc(texto(i.tipoReportante)))
    + datoFicha('Confirmada por', esc(i.institucionConfirma || '—'))
    + datoFicha('Cerrada por', esc(i.institucionCierra || '—'))
    + '</div>'
    + '<h3>Narrativa</h3><p>' + esc(i.narrativa) + '</p>'
    + (prorrogas ? '<h3>Prórrogas</h3><ul class="lista-b3">' + prorrogas + '</ul>' : '');
  ficha.style.display = 'block';
  el('cerrar-ficha-incidencia').onclick = function () { ficha.style.display = 'none'; };
  ficha.scrollIntoView({ behavior: 'smooth', block: 'nearest' });
}

// RR-68: incidencias activas cuya fecha de resolucion ya paso
async function verVencidas() {
  const res = await api.incidenciasVencidas(usuarioActual());
  if (!res.ok) return mostrarMensaje(res.mensaje, 'err');
  const ficha = el('ficha-incidencia');
  const filas = (res.datos || []).map(function (v) {
    return '<tr><td>' + v.numeroReporte + '</td><td>' + esc(texto(v.tipoIncidencia)) + '</td><td>' + etiqueta(v.severidad) + '</td>'
      + '<td>' + esc(v.afecta) + '</td><td>' + esc(fecha(v.fechaVigente)) + '</td><td>' + v.diasVencida + '</td></tr>';
  }).join('');
  ficha.innerHTML = '<div class="flex-entre"><h2 style="margin:0;">Incidencias vencidas (RR-68)</h2>'
    + '<button type="button" class="btn btn-pequeno" id="cerrar-ficha-incidencia">Cerrar</button></div>'
    + '<p class="texto-suave">Incidencias activas cuya fecha de resolución ya pasó. La institución debe prorrogarlas o cerrarlas.</p>'
    + (filas
      ? '<div class="tabla-wrap"><table><thead><tr><th>N°</th><th>Tipo</th><th>Severidad</th><th>Afecta a</th><th>Debía resolverse</th><th>Días vencida</th></tr></thead><tbody>'
        + filas + '</tbody></table></div>'
      : '<p class="texto-suave">No hay incidencias vencidas.</p>');
  ficha.style.display = 'block';
  el('cerrar-ficha-incidencia').onclick = function () { ficha.style.display = 'none'; };
  ficha.scrollIntoView({ behavior: 'smooth', block: 'nearest' });
}

export function iniciarIncidencias() {
  tabla = crearTablaServidor({
    contenedor: el('tabla-incidencias'),
    columnas: [
      { clave: 'numeroReporte', titulo: 'N°' },
      { clave: 'tipoIncidencia', titulo: 'Tipo', valor: function (f) { return texto(f.tipoIncidencia); } },
      { clave: 'severidad', titulo: 'Severidad', html: function (f) { return etiqueta(f.severidad); } },
      { clave: 'estadoConfirmacion', titulo: 'Confirmación', html: function (f) { return etiqueta(f.estadoConfirmacion); } },
      { clave: 'estadoReporte', titulo: 'Estado', html: function (f) { return etiqueta(f.estadoReporte); } },
      { clave: 'afecta', titulo: 'Afecta a' },
      { clave: 'fechaHoraDeteccion', titulo: 'Detectada', valor: function (f) { return fecha(f.fechaHoraDeteccion); } },
      { clave: 'fechaVigente', titulo: 'Resolver antes de', valor: function (f) { return fecha(f.fechaVigente); } }
    ],
    acciones: [
      { accion: 'ver', texto: 'Ver' },
      { accion: 'editar', texto: 'Editar', mostrar: function (f) { return puede('reportar') && f.estadoConfirmacion === 'preliminar'; } },
      { accion: 'eliminar', texto: 'Retirar', clase: 'btn-peligro',
        mostrar: function (f) { return puede('eliminar') || (puede('reportar') && f.estadoConfirmacion === 'preliminar'); } },
      { accion: 'confirmar', texto: 'Confirmar', mostrar: function (f) { return puede('institucion') && f.estadoConfirmacion === 'preliminar'; } },
      { accion: 'prorrogar', texto: 'Prorrogar', mostrar: function (f) { return puede('institucion') && f.estadoReporte === 'activo'; } },
      { accion: 'cerrar', texto: 'Cerrar', mostrar: function (f) { return puede('institucion') && f.estadoReporte === 'activo'; } }
    ],
    ordenInicial: 'numeroReporte',
    direccionInicial: 'desc',
    placeholder: 'Buscar por tipo, narrativa, vía o hito...',
    vacio: 'No hay incidencias que coincidan.',
    cargar: function (p) { return api.listarIncidencias(usuarioActual(), p, filtros); },
    alError: function (m) { mostrarMensaje(m, 'err'); },
    alAccion: function (accion, fila) {
      if (accion === 'ver') verFicha(fila);
      if (accion === 'editar') abrirEditar(fila);
      if (accion === 'eliminar') eliminar(fila);
      if (accion === 'confirmar') abrirConfirmar(fila);
      if (accion === 'prorrogar') abrirProrrogar(fila);
      if (accion === 'cerrar') cerrar(fila);
    }
  });

  tabla.extra.appendChild(selectFiltro(['preliminar', 'confirmado'], 'Toda confirmación', function (v) {
    filtros.confirmacion = v;
    tabla.desdeInicio();
  }));
  tabla.extra.appendChild(selectFiltro(['activo', 'resuelto'], 'Todo estado', function (v) {
    filtros.reporte = v;
    tabla.desdeInicio();
  }));
  tabla.extra.appendChild(selectFiltro(severidades, 'Toda severidad', function (v) {
    filtros.severidad = v;
    tabla.desdeInicio();
  }));

  el('btn-reportar-incidencia').addEventListener('click', abrirReportar);
  el('btn-vencidas').addEventListener('click', verVencidas);
}
