import * as api from './apiBloque3.js';
import { crearTabla } from '../bloque1/tabla.js';
import { esc, mostrarMensaje } from '../bloque1/utilidades.js';

// reportes del bloque 3, hechos de forma nativa en la aplicacion web:
// cada reporte trae un resumen, un grafico de barras, una tabla con buscador,
// orden y paginado, y un boton para descargarlo en pdf

let tablaIncidencias;
let tablaParadas;

const nombresModalidad = {
  metro: 'Metro', autobus: 'Autobús', cable: 'Teleférico / cable', trolebus: 'Trolebús',
  embarcacion: 'Embarcación', tren: 'Tren', ferry: 'Ferry'
};

const nombresEstadoVia = {
  habilitada: 'Habilitada', restringida: 'Restringida', cierreParcial: 'Cierre parcial',
  cierreTotal: 'Cierre total', cerradaPermanentemente: 'Cerrada permanentemente'
};

function n(valor) {
  return Number(valor) || 0;
}

function sumar(lista, campo) {
  return lista.reduce(function (total, fila) { return total + n(fila[campo]); }, 0);
}

function fechaGenerado(idReporte) {
  const texto = 'Generado el ' + new Date().toLocaleString('es-VE', { dateStyle: 'long', timeStyle: 'short' });
  document.querySelector('#' + idReporte + ' .fecha-reporte').textContent = texto;
}

function htmlResumen(datos) {
  return datos.map(function (d) {
    return '<div class="dato-b3"><b>' + esc(d.valor) + '</b><span>' + esc(d.texto) + '</span></div>';
  }).join('');
}

// grafico de barras apiladas: cada fila es un elemento y cada serie un color
function htmlGrafico(filas, series, etiqueta) {
  const maximo = Math.max(1, ...filas.map(function (f) {
    return series.reduce(function (t, s) { return t + n(f[s.campo]); }, 0);
  }));
  const barras = filas.map(function (f) {
    const total = series.reduce(function (t, s) { return t + n(f[s.campo]); }, 0);
    const segmentos = series.map(function (s) {
      const ancho = (n(f[s.campo]) / maximo) * 100;
      return ancho > 0
        ? '<div class="segmento ' + s.clase + '" style="width:' + ancho + '%" title="' + esc(s.texto + ': ' + n(f[s.campo])) + '"></div>'
        : '';
    }).join('');
    return '<div class="fila-barra"><span class="etiqueta" title="' + esc(etiqueta(f)) + '">' + esc(etiqueta(f)) + '</span>'
      + '<div class="pista">' + segmentos + '</div><span class="cifra">' + total + '</span></div>';
  }).join('');
  const leyenda = '<div class="leyenda-b3">' + series.map(function (s) {
    return '<span><i class="' + s.clase + '"></i>' + esc(s.texto) + '</span>';
  }).join('') + '</div>';
  return barras + leyenda;
}

// tabla con todas las filas y una fila de totales, solo para el pdf
function htmlTablaCompleta(columnas, filas, totales) {
  return '<table class="tabla-impresion"><thead><tr>'
    + columnas.map(function (c) { return '<th>' + esc(c.titulo) + '</th>'; }).join('')
    + '</tr></thead><tbody>'
    + filas.map(function (f) {
      return '<tr>' + columnas.map(function (c) {
        return '<td>' + esc(c.valor ? c.valor(f) : f[c.clave]) + '</td>';
      }).join('') + '</tr>';
    }).join('')
    + '</tbody><tfoot><tr>'
    + columnas.map(function (c) { return '<td>' + esc(totales[c.clave] !== undefined ? totales[c.clave] : '') + '</td>'; }).join('')
    + '</tr></tfoot></table>';
}

// ---------- reporte 1: incidencias por via ----------

const columnasIncidencias = [
  { clave: 'codigoVia', titulo: 'Código' },
  { clave: 'nombreVia', titulo: 'Vía' },
  { clave: 'tipoVia', titulo: 'Tipo' },
  {
    clave: 'estadoVia', titulo: 'Estado',
    ordenar: function (f) { return nombresEstadoVia[f.estadoVia] || f.estadoVia; },
    valor: function (f) { return nombresEstadoVia[f.estadoVia] || f.estadoVia; },
    html: function (f) {
      return '<span class="etiqueta-estado ' + esc(f.estadoVia) + '">' + esc(nombresEstadoVia[f.estadoVia] || f.estadoVia) + '</span>';
    }
  },
  { clave: 'preliminares', titulo: 'Preliminares' },
  { clave: 'activas', titulo: 'Activas' },
  { clave: 'activasCriticas', titulo: 'Críticas' },
  { clave: 'resueltas', titulo: 'Resueltas' },
  { clave: 'paradasAsociadas', titulo: 'Paradas' }
];

export async function cargarReporteIncidencias() {
  const res = await api.reporteIncidenciasVia();
  if (!res.ok) {
    mostrarMensaje('No se pudo cargar el reporte de incidencias: ' + res.mensaje, 'err');
    return;
  }
  const filas = (res.datos || []).map(function (f) {
    return Object.assign({}, f, {
      preliminares: n(f.preliminares), activas: n(f.activas), activasCriticas: n(f.activasCriticas),
      resueltas: n(f.resueltas), paradasAsociadas: n(f.paradasAsociadas)
    });
  });

  const totales = {
    codigoVia: 'Totales', nombreVia: filas.length + ' vías',
    preliminares: sumar(filas, 'preliminares'), activas: sumar(filas, 'activas'),
    activasCriticas: sumar(filas, 'activasCriticas'), resueltas: sumar(filas, 'resueltas'),
    paradasAsociadas: sumar(filas, 'paradasAsociadas')
  };
  const conIncidencias = filas.filter(function (f) { return f.preliminares + f.activas + f.resueltas > 0; }).length;

  document.getElementById('ri-resumen').innerHTML = htmlResumen([
    { valor: filas.length, texto: 'Vías registradas' },
    { valor: conIncidencias, texto: 'Vías con incidencias' },
    { valor: totales.preliminares, texto: 'Preliminares' },
    { valor: totales.activas, texto: 'Activas' },
    { valor: totales.activasCriticas, texto: 'Activas críticas' },
    { valor: totales.resueltas, texto: 'Resueltas' }
  ]);

  // en el grafico, las 10 vias con mas incidencias; las criticas se separan de las demas activas
  const top = filas.map(function (f) {
    return Object.assign({}, f, { activasNoCriticas: f.activas - f.activasCriticas });
  }).filter(function (f) {
    return f.preliminares + f.activas + f.resueltas > 0;
  }).sort(function (a, b) {
    return (b.preliminares + b.activas + b.resueltas) - (a.preliminares + a.activas + a.resueltas);
  }).slice(0, 10);

  document.getElementById('ri-grafico').innerHTML = top.length
    ? htmlGrafico(top, [
      { campo: 'activasCriticas', texto: 'Activas críticas', clase: 'c-critica' },
      { campo: 'activasNoCriticas', texto: 'Activas no críticas', clase: 'c-activa' },
      { campo: 'preliminares', texto: 'Preliminares', clase: 'c-preliminar' },
      { campo: 'resueltas', texto: 'Resueltas', clase: 'c-resuelta' }
    ], function (f) { return f.codigoVia + ' · ' + f.nombreVia; })
    : '<p class="texto-suave">No hay incidencias registradas.</p>';

  tablaIncidencias.setDatos(filas);
  document.getElementById('ri-tabla-completa').innerHTML = htmlTablaCompleta(columnasIncidencias, filas, totales);
  fechaGenerado('rep-incidencias');
}

// ---------- reporte 2: paradas por modalidad ----------

function porcentaje(parte, total) {
  return total ? Math.round((parte / total) * 100) + '%' : '0%';
}

const columnasParadas = [
  { clave: 'modalidadTrans', titulo: 'Modalidad', valor: function (f) { return nombresModalidad[f.modalidadTrans] || f.modalidadTrans; }, ordenar: function (f) { return nombresModalidad[f.modalidadTrans] || f.modalidadTrans; } },
  { clave: 'totalParadas', titulo: 'Paradas' },
  { clave: 'activas', titulo: 'Activas' },
  { clave: 'enMantenimiento', titulo: 'En mantenimiento' },
  { clave: 'fueraDeServicio', titulo: 'Fuera de servicio' },
  { clave: 'porcentajeActivas', titulo: '% activas', valor: function (f) { return porcentaje(f.activas, f.totalParadas); }, ordenar: function (f) { return f.activas / (f.totalParadas || 1); } },
  { clave: 'accesibilidadAlta', titulo: 'Accesibilidad alta' },
  { clave: 'tarifaPromedio', titulo: 'Tarifa promedio (Bs.)', valor: function (f) { return f.tarifaPromedio.toFixed(2); }, ordenar: function (f) { return f.tarifaPromedio; } },
  { clave: 'frecuenciaPromedio', titulo: 'Frecuencia promedio (min)', valor: function (f) { return f.frecuenciaPromedio.toFixed(1); }, ordenar: function (f) { return f.frecuenciaPromedio; } }
];

export async function cargarReporteParadas() {
  const res = await api.reporteParadasModalidad();
  if (!res.ok) {
    mostrarMensaje('No se pudo cargar el reporte de paradas: ' + res.mensaje, 'err');
    return;
  }
  const filas = (res.datos || []).map(function (f) {
    return Object.assign({}, f, {
      totalParadas: n(f.totalParadas), activas: n(f.activas), enMantenimiento: n(f.enMantenimiento),
      fueraDeServicio: n(f.fueraDeServicio), accesibilidadAlta: n(f.accesibilidadAlta),
      tarifaPromedio: n(f.tarifaPromedio), frecuenciaPromedio: n(f.frecuenciaPromedio)
    });
  });

  const total = sumar(filas, 'totalParadas');
  const activas = sumar(filas, 'activas');
  const totales = {
    modalidadTrans: 'Totales', totalParadas: total, activas: activas,
    enMantenimiento: sumar(filas, 'enMantenimiento'), fueraDeServicio: sumar(filas, 'fueraDeServicio'),
    porcentajeActivas: porcentaje(activas, total), accesibilidadAlta: sumar(filas, 'accesibilidadAlta')
  };

  document.getElementById('rp-resumen').innerHTML = htmlResumen([
    { valor: filas.length, texto: 'Modalidades' },
    { valor: total, texto: 'Paradas registradas' },
    { valor: porcentaje(activas, total), texto: 'Paradas activas' },
    { valor: totales.enMantenimiento, texto: 'En mantenimiento' },
    { valor: totales.fueraDeServicio, texto: 'Fuera de servicio' },
    { valor: totales.accesibilidadAlta, texto: 'Con accesibilidad alta' }
  ]);

  document.getElementById('rp-grafico').innerHTML = filas.length
    ? htmlGrafico(filas, [
      { campo: 'activas', texto: 'Activas', clase: 'c-resuelta' },
      { campo: 'enMantenimiento', texto: 'En mantenimiento', clase: 'c-mantenimiento' },
      { campo: 'fueraDeServicio', texto: 'Fuera de servicio', clase: 'c-fuera' }
    ], function (f) { return nombresModalidad[f.modalidadTrans] || f.modalidadTrans; })
    : '<p class="texto-suave">No hay paradas registradas.</p>';

  tablaParadas.setDatos(filas);
  document.getElementById('rp-tabla-completa').innerHTML = htmlTablaCompleta(columnasParadas, filas, totales);
  fechaGenerado('rep-paradas');
}

// ---------- pdf ----------

// se marca el reporte elegido y se abre la ventana de imprimir del navegador,
// donde se elige "Guardar como PDF"
function imprimir(idReporte) {
  const reporte = document.getElementById(idReporte);
  reporte.classList.add('reporte-imprimir');
  document.body.classList.add('imprimiendo-b3');
  const limpiar = function () {
    reporte.classList.remove('reporte-imprimir');
    document.body.classList.remove('imprimiendo-b3');
    window.removeEventListener('afterprint', limpiar);
  };
  window.addEventListener('afterprint', limpiar);
  window.print();
}

export function iniciarReportes() {
  tablaIncidencias = crearTabla({
    contenedor: document.getElementById('ri-tabla'),
    columnas: columnasIncidencias,
    ordenInicial: 'nombreVia',
    placeholder: 'Buscar por código, vía, tipo o estado...',
    vacio: 'No hay vías que coincidan.'
  });

  tablaParadas = crearTabla({
    contenedor: document.getElementById('rp-tabla'),
    columnas: columnasParadas,
    ordenInicial: 'modalidadTrans',
    placeholder: 'Buscar modalidad...',
    vacio: 'No hay modalidades que coincidan.'
  });

  const vista = document.getElementById('vista-reportes-transporte');
  vista.addEventListener('click', function (e) {
    const boton = e.target.closest('button');
    if (!boton) return;
    if (boton.dataset.imprimir) imprimir(boton.dataset.imprimir);
    if (boton.dataset.recargar === 'incidencias') cargarReporteIncidencias();
    if (boton.dataset.recargar === 'paradas') cargarReporteParadas();
  });
}

export function cargarReportes() {
  cargarReporteIncidencias();
  cargarReporteParadas();
}
