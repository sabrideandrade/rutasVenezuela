import * as api from './apiBloque3.js';
import { crearTablaServidor } from './tablaServidor.js';
import { abrirFormulario } from '../bloque1/formulario.js';
import { el, esc, mostrarMensaje } from '../bloque1/utilidades.js';
import { usuarioActual, puede } from './sesion.js';
import {
  etiqueta, siNo, texto, leerLista, horariosATexto, leerHorarios, opciones, selectFiltro, datoFicha
} from './utilidadesB3.js';

let tabla;
const filtros = { modalidad: '', disponibilidad: '' };

const modalidades = ['metro', 'autobus', 'cable', 'trolebus', 'embarcacion'];
const disponibilidades = ['activa', 'enMantenimiento', 'fueraDeServicio'];
const accesibilidades = ['alto', 'medio', 'bajo'];
const equipamientos = ['techo', 'marquesina', 'iluminacionNocturna', 'puntoVenta', 'taquilla', 'vigilancia', 'estacionamiento', 'moduloBicicletas'];

const nombresModalidad = { metro: 'Metro', autobus: 'Autobús', cable: 'Teleférico / cable', trolebus: 'Trolebús', embarcacion: 'Embarcación' };

function textoModalidad(m) {
  return nombresModalidad[m] || m;
}

export function cargarParadas() {
  return tabla.desdeInicio();
}

async function despuesDeCambiar(textoOk) {
  mostrarMensaje(textoOk, 'ok');
  el('ficha-parada').style.display = 'none';
  await tabla.recargar();
}

// campos comunes de crear y editar; p trae los valores actuales al editar
function camposParada(p, editando) {
  const campos = [];
  if (!editando) campos.push({ id: 'codigoOficial', etiqueta: 'Código oficial', requerido: true, largo: 30 });
  campos.push(
    { id: 'nombreParada', etiqueta: 'Nombre', requerido: true, largo: 120, valor: p.nombreParada },
    { id: 'modalidadTrans', etiqueta: 'Modalidad', tipo: 'lista', requerido: true, largo: 40, opciones: modalidades, valor: p.modalidadTrans },
    { id: 'nivelAccesibilidad', etiqueta: 'Nivel de accesibilidad', tipo: 'select', opciones: opciones(accesibilidades), valor: p.nivelAccesibilidad || 'medio' }
  );
  if (editando) {
    campos.push({ id: 'disponibilidadOperativa', etiqueta: 'Disponibilidad', tipo: 'select', opciones: opciones(disponibilidades), valor: p.disponibilidadOperativa });
  }
  campos.push(
    { id: 'tarifaBasica', etiqueta: 'Tarifa básica (Bs.)', tipo: 'number', requerido: true, valor: p.tarifaBasica },
    { id: 'frecuenciaPaso', etiqueta: 'Frecuencia de paso (min)', tipo: 'number', requerido: true, positivo: true, valor: p.frecuenciaPaso },
    { id: 'capacidadAforo', etiqueta: 'Capacidad (personas)', tipo: 'number', requerido: true, positivo: true, valor: p.capacidadAforo },
    { id: 'latitud', etiqueta: 'Latitud (-90 a 90)', tipo: 'number', requerido: true, min: -90, max: 90, valor: p.latitud },
    { id: 'longitud', etiqueta: 'Longitud (-180 a 180)', tipo: 'number', requerido: true, min: -180, max: 180, valor: p.longitud },
    { id: 'elevacion', etiqueta: 'Elevación (m)', tipo: 'number', requerido: true, valor: p.elevacion },
    { id: 'alturaEstructura', etiqueta: 'Altura de la estructura (m)', tipo: 'number', valor: p.alturaEstructura === undefined ? 0 : p.alturaEstructura },
    { id: 'vias', etiqueta: 'Códigos de las vías (separados por coma, mínimo una)', requerido: true, ancho: true, valor: p.vias },
    { id: 'equipamiento', etiqueta: 'Equipamiento (separado por coma): ' + equipamientos.join(', '), ancho: true, valor: p.equipamiento },
    { id: 'horarios', etiqueta: 'Horarios (uno por línea, ej. 06:00-12:00)', tipo: 'textarea', valor: p.horarios }
  );
  return campos;
}

function datosDelFormulario(v) {
  const h = leerHorarios(v.horarios);
  if (h.error) return { error: h.error };
  const vias = leerLista(v.vias);
  if (vias.length === 0) return { error: 'La parada debe asociarse al menos a una vía (RR-56).' };
  const equipo = leerLista(v.equipamiento);
  const malo = equipo.find(function (e) { return equipamientos.indexOf(e) < 0; });
  if (malo) return { error: 'El equipamiento "' + malo + '" no es válido. Usa: ' + equipamientos.join(', ') };
  return {
    datos: {
      codigoOficial: v.codigoOficial, nombreParada: v.nombreParada, modalidadTrans: v.modalidadTrans,
      nivelAccesibilidad: v.nivelAccesibilidad, disponibilidadOperativa: v.disponibilidadOperativa,
      tarifaBasica: v.tarifaBasica, frecuenciaPaso: v.frecuenciaPaso, capacidadAforo: v.capacidadAforo,
      latitud: v.latitud, longitud: v.longitud, elevacion: v.elevacion, alturaEstructura: v.alturaEstructura || 0,
      vias: vias, horarios: h.horarios, equipamiento: equipo
    }
  };
}

function abrirNueva() {
  abrirFormulario({
    titulo: 'Nueva parada de transporte',
    texto: 'Al guardar se calculan sus hitos cercanos (a 800 m o menos).',
    campos: camposParada({}, false),
    alGuardar: async function (v) {
      const d = datosDelFormulario(v);
      if (d.error) return { ok: false, mensaje: d.error };
      const res = await api.crearParada(usuarioActual(), d.datos);
      if (res.ok) await despuesDeCambiar('La parada ' + v.codigoOficial + ' fue registrada.');
      return res;
    }
  });
}

async function abrirEditar(fila) {
  const res = await api.consultarParada(fila.codigoOficial);
  if (!res.ok) return mostrarMensaje(res.mensaje, 'err');
  const p = res.datos;
  const actuales = Object.assign({}, p, {
    vias: (p.vias || []).map(function (v) { return v.codigoVia; }).join(', '),
    equipamiento: (p.equipamiento || []).join(', '),
    horarios: horariosATexto(p.horarios)
  });
  abrirFormulario({
    titulo: 'Editar parada ' + p.codigoOficial,
    texto: 'Una parada no puede quedar activa si todas sus vías están en cierre total (RR-57).',
    campos: camposParada(actuales, true),
    alGuardar: async function (v) {
      const d = datosDelFormulario(v);
      if (d.error) return { ok: false, mensaje: d.error };
      const r = await api.actualizarParada(usuarioActual(), p.codigoOficial, d.datos);
      if (r.ok) await despuesDeCambiar('La parada ' + p.codigoOficial + ' fue actualizada.');
      return r;
    }
  });
}

async function eliminar(fila) {
  if (!confirm('¿Seguro que deseas eliminar la parada "' + fila.nombreParada + '"?')) return;
  const res = await api.eliminarParada(usuarioActual(), fila.codigoOficial);
  if (res.ok) {
    await despuesDeCambiar('La parada ' + fila.codigoOficial + ' fue eliminada.');
  } else {
    mostrarMensaje(res.mensaje, 'err');
  }
}

async function verFicha(fila) {
  const res = await api.consultarParada(fila.codigoOficial);
  if (!res.ok) return mostrarMensaje(res.mensaje, 'err');
  const p = res.datos;
  const ficha = el('ficha-parada');

  const vias = (p.vias || []).map(function (v) {
    return '<li>' + esc(v.codigoVia) + ' · ' + esc(v.nombreVia) + ' ' + etiqueta(v.estadoVia)
      + (v.operativa ? '' : ' <span class="texto-suave">(con incidencias o cerrada)</span>') + '</li>';
  }).join('');
  const horarios = (p.horarios || []).map(function (h) {
    return String(h.horaApertura).slice(0, 5) + ' a ' + String(h.horaCierre).slice(0, 5);
  }).join(' · ');
  const hitos = (p.hitosCercanos || []).map(function (h) {
    return '<li>' + esc(h.nombreHito) + ' <span class="texto-suave">(' + esc(h.nombreMunicipio) + ', ' + esc(h.nombreEstado) + ')</span> · '
      + Math.round(Number(h.distanciaMetros)) + ' m</li>';
  }).join('');

  ficha.innerHTML = '<div class="flex-entre"><h2 style="margin:0;">' + esc(p.codigoOficial + ' · ' + p.nombreParada) + '</h2>'
    + '<button type="button" class="btn btn-pequeno" id="cerrar-ficha-parada">Cerrar</button></div>'
    + '<div class="grid-ficha">'
    + datoFicha('Modalidad', esc(textoModalidad(p.modalidadTrans)))
    + datoFicha('Disponibilidad', etiqueta(p.disponibilidadOperativa))
    + datoFicha('Accesibilidad', esc(texto(p.nivelAccesibilidad)))
    + datoFicha('Tarifa básica', esc(p.tarifaBasica + ' Bs.'))
    + datoFicha('Frecuencia de paso', esc(p.frecuenciaPaso + ' min'))
    + datoFicha('Capacidad', esc(p.capacidadAforo + ' personas'))
    + datoFicha('Ubicación', esc(p.latitud + ', ' + p.longitud + ' (' + p.elevacion + ' m)'))
    + datoFicha('Horarios', esc(horarios || '—'))
    + datoFicha('Equipamiento', esc((p.equipamiento || []).map(texto).join(', ') || '—'))
    + '</div>'
    + '<h3>Vías donde está</h3>' + (vias ? '<ul class="lista-b3">' + vias + '</ul>' : '<p class="texto-suave">Ninguna.</p>')
    + '<h3>Hitos cercanos</h3>' + (hitos ? '<ul class="lista-b3">' + hitos + '</ul>' : '<p class="texto-suave">No hay hitos a 800 m o menos.</p>');
  ficha.style.display = 'block';
  el('cerrar-ficha-parada').onclick = function () { ficha.style.display = 'none'; };
  ficha.scrollIntoView({ behavior: 'smooth', block: 'nearest' });
}

export function iniciarParadas() {
  tabla = crearTablaServidor({
    contenedor: el('tabla-paradas'),
    columnas: [
      { clave: 'codigoOficial', titulo: 'Código' },
      { clave: 'nombreParada', titulo: 'Parada' },
      { clave: 'modalidadTrans', titulo: 'Modalidad', valor: function (f) { return textoModalidad(f.modalidadTrans); } },
      { clave: 'tarifaBasica', titulo: 'Tarifa (Bs.)' },
      { clave: 'nivelAccesibilidad', titulo: 'Accesibilidad', valor: function (f) { return texto(f.nivelAccesibilidad); } },
      { clave: 'disponibilidadOperativa', titulo: 'Disponibilidad', html: function (f) { return etiqueta(f.disponibilidadOperativa); } },
      { clave: 'frecuenciaPaso', titulo: 'Frecuencia (min)' },
      { clave: 'vias', titulo: 'Vías', ordenable: false },
      { clave: 'disponibleTransbordo', titulo: 'Transbordo', ordenable: false, html: function (f) { return siNo(f.disponibleTransbordo); } }
    ],
    acciones: [
      { accion: 'ver', texto: 'Ver' },
      { accion: 'editar', texto: 'Editar', mostrar: function () { return puede('gestionar'); } },
      { accion: 'eliminar', texto: 'Eliminar', clase: 'btn-peligro', mostrar: function () { return puede('eliminar'); } }
    ],
    ordenInicial: 'nombreParada',
    placeholder: 'Buscar por código o nombre...',
    vacio: 'No hay paradas que coincidan.',
    cargar: function (p) { return api.listarParadas(p, filtros.modalidad, filtros.disponibilidad); },
    alError: function (m) { mostrarMensaje(m, 'err'); },
    alAccion: function (accion, fila) {
      if (accion === 'ver') verFicha(fila);
      if (accion === 'editar') abrirEditar(fila);
      if (accion === 'eliminar') eliminar(fila);
    }
  });

  const selModalidad = selectFiltro(modalidades, 'Todas las modalidades', function (v) {
    filtros.modalidad = v;
    tabla.desdeInicio();
  });
  Array.from(selModalidad.options).forEach(function (o) { if (o.value) o.textContent = textoModalidad(o.value); });
  tabla.extra.appendChild(selModalidad);
  tabla.extra.appendChild(selectFiltro(disponibilidades, 'Toda disponibilidad', function (v) {
    filtros.disponibilidad = v;
    tabla.desdeInicio();
  }));

  el('btn-nueva-parada').addEventListener('click', abrirNueva);
}
