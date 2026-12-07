import { esc } from './utilidades.js';

// ventana con un formulario que se arma a partir de una lista de campos
// la usan las pantallas de zonas, categorias, actividades y puntos de anclaje

function htmlCampo(c) {
  const id = 'gf-' + c.id;
  const atributos = (c.deshabilitado ? ' disabled' : '') + (c.largo ? ' maxlength="' + c.largo + '"' : '');
  let control;

  if (c.tipo === 'select') {
    control = '<select id="' + id + '"' + (c.deshabilitado ? ' disabled' : '') + '>'
      + (c.opciones || []).map(function (o) {
        return '<option value="' + esc(o.valor) + '">' + esc(o.texto) + '</option>';
      }).join('')
      + '</select>';
  } else if (c.tipo === 'textarea') {
    control = '<textarea id="' + id + '" rows="3"' + atributos + '></textarea>';
  } else if (c.tipo === 'lista') {
    control = '<input id="' + id + '" type="text" list="gl-' + c.id + '" autocomplete="off"' + atributos + '>'
      + '<datalist id="gl-' + c.id + '">'
      + (c.opciones || []).map(function (o) { return '<option value="' + esc(o) + '"></option>'; }).join('')
      + '</datalist>';
  } else {
    const tipo = c.tipo || 'text';
    control = '<input id="' + id + '" type="' + tipo + '"' + (tipo === 'number' ? ' step="any"' : '') + atributos + '>';
  }

  const ancho = c.tipo === 'textarea' || c.ancho ? ' style="grid-column: 1 / -1;"' : '';
  return '<div class="campo"' + ancho + '><label for="' + id + '">' + esc(c.etiqueta) + (c.requerido ? ' *' : '') + '</label>' + control + '</div>';
}

// cfg: titulo, texto, campos, textoGuardar, peligro, alGuardar(valores), alCambiar(idCampo, ctl)
export function abrirFormulario(cfg) {
  const dialogo = document.getElementById('dialogo-generico');
  const form = document.getElementById('form-generico');
  const contenedor = document.getElementById('gen-campos');
  const caja = document.getElementById('gen-error');
  const botonGuardar = document.getElementById('gen-guardar');

  function campoEl(id) {
    return document.getElementById('gf-' + id);
  }

  function leer(c) {
    const v = campoEl(c.id).value;
    if (c.tipo === 'number') {
      if (v.trim() === '') return null;
      const n = Number(v);
      return isNaN(n) ? null : n;
    }
    return c.tipo === 'select' ? v : v.trim();
  }

  function leerTodos() {
    const valores = {};
    cfg.campos.forEach(function (c) { valores[c.id] = leer(c); });
    return valores;
  }

  function mostrarError(texto) {
    caja.textContent = texto;
    caja.style.display = texto ? 'block' : 'none';
  }

  // devuelve el texto del primer error o vacio si todo esta bien
  function validar(valores) {
    for (const c of cfg.campos) {
      const v = valores[c.id];
      if (c.requerido && (v === null || v === '')) return 'El campo "' + c.etiqueta + '" es obligatorio.';
      if (c.tipo === 'number' && v !== null) {
        if (c.positivo && v <= 0) return '"' + c.etiqueta + '" debe ser mayor que 0.';
        if (c.min !== undefined && c.max !== undefined && (v < c.min || v > c.max)) {
          return '"' + c.etiqueta + '" debe estar entre ' + c.min + ' y ' + c.max + '.';
        }
      }
    }
    return '';
  }

  const ctl = {
    valor: function (id) {
      const c = cfg.campos.find(function (x) { return x.id === id; });
      return leer(c);
    },
    poner: function (id, valor) {
      campoEl(id).value = valor === null || valor === undefined ? '' : valor;
    },
    setOpciones: function (id, lista) {
      document.getElementById('gl-' + id).innerHTML = lista.map(function (o) {
        return '<option value="' + esc(o) + '"></option>';
      }).join('');
    }
  };

  document.getElementById('gen-titulo').textContent = cfg.titulo;
  const parrafo = document.getElementById('gen-texto');
  parrafo.textContent = cfg.texto || '';
  parrafo.style.display = cfg.texto ? 'block' : 'none';
  botonGuardar.textContent = cfg.textoGuardar || 'Guardar';
  botonGuardar.className = 'btn ' + (cfg.peligro ? 'btn-peligro' : 'btn-primario');
  mostrarError('');

  contenedor.innerHTML = cfg.campos.map(htmlCampo).join('');
  cfg.campos.forEach(function (c) {
    if (c.valor !== undefined && c.valor !== null) campoEl(c.id).value = c.valor;
  });

  contenedor.oninput = function (e) {
    mostrarError('');
    if (cfg.alCambiar && e.target.id.indexOf('gf-') === 0) cfg.alCambiar(e.target.id.slice(3), ctl);
  };
  document.getElementById('gen-cancelar').onclick = function () { dialogo.close(); };

  form.onsubmit = async function (e) {
    e.preventDefault();
    mostrarError('');
    const valores = leerTodos();
    const error = validar(valores);
    if (error) {
      mostrarError(error);
      return;
    }
    botonGuardar.disabled = true;
    const res = await cfg.alGuardar(valores);
    botonGuardar.disabled = false;
    if (res && res.ok) {
      dialogo.close();
    } else {
      // el mensaje puede venir de la base de datos
      mostrarError(res && res.mensaje ? res.mensaje : 'No se pudo guardar.');
    }
  };

  if (cfg.alCambiar) cfg.alCambiar(null, ctl);
  dialogo.showModal();
}
