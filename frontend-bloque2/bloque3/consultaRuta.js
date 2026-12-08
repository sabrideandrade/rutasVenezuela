import * as api from './apiBloque3.js';
import { crearTabla } from '../bloque1/tabla.js';
import { el, esc, mostrarMensaje } from '../bloque1/utilidades.js';
import { etiqueta, siNo } from './utilidadesB3.js';

// consulta 6 del enunciado: paradas disponibles a lo largo de una ruta
// y si las vias adyacentes estan operativas y sin incidencias activas

let tabla;
let rutas = [];

export async function cargarRutas() {
  const { data, error } = await api.supabase.from('ruta').select('nombreEstado,nombreMunicipio,nombreRuta');
  const select = el('cr-ruta');
  if (error) {
    mostrarMensaje('No se pudieron leer las rutas: ' + error.message, 'err');
    return;
  }
  rutas = (data || []).slice().sort(function (a, b) { return a.nombreRuta.localeCompare(b.nombreRuta, 'es'); });
  const actual = select.value;
  select.innerHTML = '<option value="">Selecciona una ruta</option>' + rutas.map(function (r, k) {
    return '<option value="' + k + '">' + esc(r.nombreRuta + ' (' + r.nombreMunicipio + ', ' + r.nombreEstado + ')') + '</option>';
  }).join('');
  select.value = actual;
}

async function consultar() {
  const k = el('cr-ruta').value;
  if (k === '') {
    mostrarMensaje('Selecciona una ruta.', 'err');
    return;
  }
  const r = rutas[Number(k)];
  const res = await api.paradasPorRuta(r.nombreEstado, r.nombreMunicipio, r.nombreRuta);
  if (!res.ok) {
    mostrarMensaje(res.mensaje, 'err');
    return;
  }
  const filas = res.datos || [];
  const disponibles = filas.filter(function (f) { return f.disponibleTransbordo; }).length;
  el('cr-resumen').textContent = filas.length
    ? filas.length + ' parada(s) a lo largo de la ruta, ' + disponibles + ' disponible(s) para transbordo.'
    : 'La ruta no tiene paradas como etapa ni cerca de sus hitos.';
  tabla.setDatos(filas.map(function (f) { return Object.assign({}, f, { distanciaMetros: Math.round(Number(f.distanciaMetros)) }); }));
}

export function iniciarConsultaRuta() {
  tabla = crearTabla({
    contenedor: el('tabla-consulta-ruta'),
    columnas: [
      { clave: 'numeroSecuencia', titulo: 'Etapa' },
      { clave: 'relacion', titulo: 'Relación con la ruta' },
      { clave: 'codigoOficial', titulo: 'Código' },
      { clave: 'nombreParada', titulo: 'Parada' },
      { clave: 'modalidadTrans', titulo: 'Modalidad' },
      { clave: 'disponibilidadOperativa', titulo: 'Disponibilidad', html: function (f) { return etiqueta(f.disponibilidadOperativa); } },
      { clave: 'distanciaMetros', titulo: 'Distancia (m)' },
      { clave: 'viasOperativas', titulo: 'Vías operativas', html: function (f) { return siNo(f.viasOperativas); } },
      { clave: 'incidenciasActivas', titulo: 'Incid. activas' },
      { clave: 'disponibleTransbordo', titulo: 'Transbordo', html: function (f) { return siNo(f.disponibleTransbordo); } }
    ],
    ordenInicial: 'numeroSecuencia',
    placeholder: 'Buscar parada...',
    vacio: 'Selecciona una ruta y pulsa Consultar.'
  });
  el('cr-consultar').addEventListener('click', consultar);
}
