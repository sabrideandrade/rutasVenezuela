// funciones pequenas que usan varias pantallas

export function el(id) {
  return document.getElementById(id);
}

// evita que un texto con simbolos rompa el html
export function esc(valor) {
  return String(valor === null || valor === undefined ? '' : valor)
    .replace(/&/g, '&amp;')
    .replace(/</g, '&lt;')
    .replace(/>/g, '&gt;')
    .replace(/"/g, '&quot;');
}

let temporizador = null;

// mensaje verde o rojo arriba de la pagina
export function mostrarMensaje(texto, tipo) {
  const caja = el('alerta-global');
  caja.textContent = texto;
  caja.className = 'alerta ' + (tipo === 'ok' ? 'alerta-ok' : 'alerta-err');
  caja.style.display = 'block';
  caja.scrollIntoView({ behavior: 'smooth', block: 'nearest' });
  clearTimeout(temporizador);
  temporizador = setTimeout(function () {
    caja.style.display = 'none';
  }, 6000);
}

export function unicos(lista) {
  const resultado = [];
  lista.forEach(function (x) {
    if (resultado.indexOf(x) < 0) resultado.push(x);
  });
  return resultado.sort(function (a, b) {
    return String(a).localeCompare(String(b), 'es');
  });
}

// fecha de hoy como texto aaaa-mm-dd, igual que viene de la base de datos
export function hoy() {
  const d = new Date();
  return d.getFullYear() + '-' + String(d.getMonth() + 1).padStart(2, '0') + '-' + String(d.getDate()).padStart(2, '0');
}

// un hito se identifica por cuatro datos, aqui se juntan en un solo texto para los select
export function claveHito(h) {
  return [h.nombreEstado, h.nombreMunicipio, h.nombreParroquia, h.nombreHito].join('|');
}

export function leerClaveHito(texto) {
  const partes = texto.split('|');
  return {
    nombreEstado: partes[0],
    nombreMunicipio: partes[1],
    nombreParroquia: partes[2],
    nombreHito: partes[3]
  };
}

// opciones de un select con todos los hitos, mas el texto inicial
export function opcionesHitos(hitos) {
  const ordenados = hitos.slice().sort(function (a, b) {
    return a.nombreHito.localeCompare(b.nombreHito, 'es');
  });
  return [{ valor: '', texto: 'Selecciona un hito' }].concat(ordenados.map(function (h) {
    return {
      valor: claveHito(h),
      texto: h.nombreHito + ' (' + h.nombreEstado + ' › ' + h.nombreMunicipio + ' › ' + h.nombreParroquia + ')'
    };
  }));
}
