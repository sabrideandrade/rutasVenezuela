import { esc } from '../bloque1/utilidades.js';

// funciones pequenas que usan las pantallas del bloque 3

export const textos = {
  habilitada: 'Habilitada', cierreTotal: 'Cierre total', cerradaPermanentemente: 'Cerrada permanentemente',
  activa: 'Activa', enMantenimiento: 'En mantenimiento', fueraDeServicio: 'Fuera de servicio',
  preliminar: 'Preliminar', confirmado: 'Confirmada', activo: 'Activa', resuelto: 'Resuelta',
  bajo: 'Bajo', medio: 'Medio', critico: 'Crítico', alto: 'Alto'
};

export function texto(valor) {
  return valor === null || valor === undefined ? '—' : (textos[valor] || valor);
}

// etiqueta de color para estados y severidades
export function etiqueta(valor) {
  if (valor === null || valor === undefined) return '<span class="texto-suave">—</span>';
  return '<span class="etiqueta-estado ' + esc(valor) + '">' + esc(texto(valor)) + '</span>';
}

export function siNo(valor) {
  return valor ? '<span class="etiqueta-estado habilitada">Sí</span>' : '<span class="etiqueta-estado cierreTotal">No</span>';
}

// "a, b , c" -> ['a', 'b', 'c']
export function leerLista(textoLista) {
  return String(textoLista || '').split(',').map(function (x) { return x.trim(); }).filter(Boolean);
}

// fecha de la base (timestamptz) para mostrar
export function fecha(valor) {
  if (!valor) return '—';
  return new Date(valor).toLocaleString('es-VE', { dateStyle: 'medium', timeStyle: 'short' });
}

// fecha de la base al formato de un input datetime-local
export function fechaParaInput(valor) {
  const d = valor ? new Date(valor) : new Date();
  const dos = function (n) { return String(n).padStart(2, '0'); };
  return d.getFullYear() + '-' + dos(d.getMonth() + 1) + '-' + dos(d.getDate()) + 'T' + dos(d.getHours()) + ':' + dos(d.getMinutes());
}

// valor de un input datetime-local a texto ISO con zona horaria
export function fechaDeInput(valor) {
  return valor ? new Date(valor).toISOString() : null;
}

// tramos: una linea por tramo con 6 numeros
// latitud inicio, longitud inicio, elevacion inicio, latitud fin, longitud fin, elevacion fin
export function tramosATexto(tramos) {
  return (tramos || []).map(function (t) {
    return [t.inicioLatitud, t.inicioLongitud, t.inicioElevacion, t.finLatitud, t.finLongitud, t.finElevacion].join(', ');
  }).join('\n');
}

export function leerTramos(textoTramos) {
  const lineas = String(textoTramos || '').split('\n').map(function (l) { return l.trim(); }).filter(Boolean);
  const tramos = [];
  for (let i = 0; i < lineas.length; i++) {
    const n = lineas[i].split(',').map(function (x) { return Number(x.trim()); });
    if (n.length !== 6 || n.some(isNaN)) {
      return { error: 'El tramo de la línea ' + (i + 1) + ' debe tener 6 números separados por comas.' };
    }
    tramos.push({
      inicioLatitud: n[0], inicioLongitud: n[1], inicioElevacion: n[2],
      finLatitud: n[3], finLongitud: n[4], finElevacion: n[5]
    });
  }
  if (tramos.length === 0) return { error: 'La vía debe tener al menos un tramo (RR-51).' };
  return { tramos: tramos };
}

// horarios: una linea por horario con el formato 06:00-12:00
export function horariosATexto(horarios) {
  return (horarios || []).map(function (h) {
    return String(h.horaApertura).slice(0, 5) + '-' + String(h.horaCierre).slice(0, 5);
  }).join('\n');
}

export function leerHorarios(textoHorarios) {
  const lineas = String(textoHorarios || '').split('\n').map(function (l) { return l.trim(); }).filter(Boolean);
  const horarios = [];
  for (let i = 0; i < lineas.length; i++) {
    const m = lineas[i].match(/^(\d{1,2}:\d{2})\s*-\s*(\d{1,2}:\d{2})$/);
    if (!m) return { error: 'El horario de la línea ' + (i + 1) + ' debe escribirse así: 06:00-12:00' };
    horarios.push({ horaApertura: m[1], horaCierre: m[2] });
  }
  return { horarios: horarios };
}

// opciones de un select a partir de una lista de valores
export function opciones(valores, textoVacio) {
  const lista = valores.map(function (v) { return { valor: v, texto: texto(v) }; });
  return textoVacio ? [{ valor: '', texto: textoVacio }].concat(lista) : lista;
}

// select pequeno para la barra de filtros de una tabla
export function selectFiltro(valores, textoTodos, alCambiar) {
  const s = document.createElement('select');
  s.innerHTML = '<option value="">' + esc(textoTodos) + '</option>'
    + valores.map(function (v) { return '<option value="' + esc(v) + '">' + esc(texto(v)) + '</option>'; }).join('');
  s.addEventListener('change', function () { alCambiar(s.value); });
  return s;
}

// bloque de la ficha: etiqueta en negrita y valor
export function datoFicha(titulo, valorHtml) {
  return '<div><b>' + esc(titulo) + '</b>' + valorHtml + '</div>';
}
