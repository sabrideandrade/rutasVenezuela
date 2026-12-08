import * as api from './apiHitos.js';

const estadoApp = {
  rol: 'visitante',
  catalogos: { estados: [], municipios: [], parroquias: [], categorias: [] },
  hitos: [],
  total: 0,
  filtros: {
    texto: '',
    estado: '',
    municipio: '',
    parroquia: '',
    categoria: '',
    operativo: '',
    ordenarPor: 'nombreHito',
    direccion: 'asc',
    pagina: 1,
    tamano: 5
  }
};

const textosRol = {
  visitante: 'Rol visitante: puede consultar hitos, zonas, categorías, actividades y puntos de anclaje.',
  guia: 'Rol guía: puede consultar hitos, zonas, categorías, actividades y puntos de anclaje.',
  comercio: 'Rol comercio: puede consultar hitos, zonas, categorías, actividades y puntos de anclaje.',
  institucion: 'Rol institución: puede registrar, editar y eliminar hitos, con sus categorías y horarios. Lo demás es solo de consulta.',
  administrador: 'Rol administrador: gestiona los hitos, las zonas, las categorías, las actividades culturales y los puntos de anclaje.'
};

const diasSemana = ['lunes', 'martes', 'miercoles', 'jueves', 'viernes', 'sabado', 'domingo'];
const nombreDia = {
  lunes: 'Lunes',
  martes: 'Martes',
  miercoles: 'Miércoles',
  jueves: 'Jueves',
  viernes: 'Viernes',
  sabado: 'Sábado',
  domingo: 'Domingo'
};

function el(id) {
  return document.getElementById(id);
}

// evita que un texto con simbolos rompa el html
function esc(valor) {
  return String(valor === null || valor === undefined ? '' : valor)
    .replace(/&/g, '&amp;')
    .replace(/</g, '&lt;')
    .replace(/>/g, '&gt;')
    .replace(/"/g, '&quot;');
}

function mostrarMensaje(texto, tipo) {
  const caja = el('alerta-global');
  caja.textContent = texto;
  caja.className = 'alerta ' + (tipo === 'ok' ? 'alerta-ok' : 'alerta-err');
  caja.style.display = 'block';
  setTimeout(function () {
    caja.style.display = 'none';
  }, 6000);
}

function unicos(lista) {
  const resultado = [];
  lista.forEach(function (x) {
    if (resultado.indexOf(x) < 0) resultado.push(x);
  });
  return resultado.sort(function (a, b) {
    return a.localeCompare(b, 'es');
  });
}

function llenarSelect(id, valores, textoInicial) {
  const select = el(id);
  const actual = select.value;
  select.innerHTML = '';
  select.add(new Option(textoInicial, ''));
  valores.forEach(function (v) {
    select.add(new Option(v, v));
  });
  if (valores.indexOf(actual) >= 0) select.value = actual;
}

function llenarMunicipios() {
  const estado = el('hit-estado').value;
  const lista = estadoApp.catalogos.municipios
    .filter(function (m) { return !estado || m.nombreEstado === estado; })
    .map(function (m) { return m.nombreMunicipio; });
  llenarSelect('hit-municipio', unicos(lista), 'Todos los municipios');
  llenarParroquias();
}

function llenarParroquias() {
  const estado = el('hit-estado').value;
  const municipio = el('hit-municipio').value;
  const lista = estadoApp.catalogos.parroquias
    .filter(function (p) {
      return (!estado || p.nombreEstado === estado) && (!municipio || p.nombreMunicipio === municipio);
    })
    .map(function (p) { return p.nombreParroquia; });
  llenarSelect('hit-parroquia', unicos(lista), 'Todas las parroquias');
}

function claseOperativo(operativo) {
  if (operativo === 'disponible') return 'badge-verde';
  if (operativo === 'enRestauracion') return 'badge-ambar';
  return 'badge-rojo';
}

// junta los dias que tienen el mismo horario, por ejemplo "Lunes a viernes 08:00-17:00"
function resumirHorarios(texto) {
  if (!texto) return 'Sin horario registrado';

  const grupos = {};
  texto.split(', ').forEach(function (parte) {
    const separado = parte.split(' ');
    const dia = separado[0];
    const horas = separado[1];
    if (!grupos[horas]) grupos[horas] = [];
    grupos[horas].push(dia);
  });

  return Object.keys(grupos).map(function (horas) {
    const dias = grupos[horas].sort(function (a, b) {
      return diasSemana.indexOf(a) - diasSemana.indexOf(b);
    });
    const seguidos = dias.every(function (d, i) {
      return i === 0 || diasSemana.indexOf(d) === diasSemana.indexOf(dias[i - 1]) + 1;
    });
    let textoDias;
    if (dias.length > 2 && seguidos) {
      textoDias = nombreDia[dias[0]] + ' a ' + nombreDia[dias[dias.length - 1]];
    } else {
      textoDias = dias.map(function (d) { return nombreDia[d]; }).join(', ');
    }
    return textoDias + ' ' + horas;
  }).join(' / ');
}

async function cargarHitos() {
  const res = await api.buscarHitos(estadoApp.filtros);
  if (!res.ok) {
    mostrarMensaje(res.mensaje, 'err');
    el('tabla-hitos-body').innerHTML = '<tr><td colspan="8" class="texto-suave">No se pudieron cargar los hitos.</td></tr>';
    return;
  }

  const lista = res.datos || [];

  // si se borro el ultimo hito de la pagina se vuelve a la anterior
  if (lista.length === 0 && estadoApp.filtros.pagina > 1) {
    estadoApp.filtros.pagina--;
    await cargarHitos();
    return;
  }

  estadoApp.hitos = lista;
  estadoApp.total = lista.length > 0 ? Number(lista[0].totalRegistros) : 0;
  dibujarTabla();
}

function dibujarTabla() {
  const f = estadoApp.filtros;
  const totalPaginas = Math.max(1, Math.ceil(estadoApp.total / f.tamano));

  if (estadoApp.hitos.length === 0) {
    el('tabla-hitos-body').innerHTML = '<tr><td colspan="8" class="texto-suave">No hay hitos con esos filtros.</td></tr>';
  } else {
    el('tabla-hitos-body').innerHTML = estadoApp.hitos.map(function (h, i) {
      return '<tr>'
        + '<td><strong>' + esc(h.nombreHito) + '</strong></td>'
        + '<td>' + esc(h.nombreEstado) + '</td>'
        + '<td>' + esc(h.nombreMunicipio) + '</td>'
        + '<td>' + esc(h.nombreParroquia) + '</td>'
        + '<td><span class="badge ' + claseOperativo(h.estadoOperativo) + '">' + esc(h.estadoOperativo) + '</span></td>'
        + '<td>' + (h.libreAcceso ? 'Libre' : 'Con horario') + '</td>'
        + '<td>' + esc(h.categorias) + '</td>'
        + '<td>'
        + '<button class="btn btn-pequeno" type="button" data-accion="ver" data-i="' + i + '">Ver ficha</button> '
        + '<button class="btn btn-pequeno solo-admin" type="button" data-accion="editar" data-i="' + i + '">Editar</button> '
        + '<button class="btn btn-pequeno btn-peligro solo-admin" type="button" data-accion="eliminar" data-i="' + i + '">Eliminar</button>'
        + '</td>'
        + '</tr>';
    }).join('');
  }

  // solo las columnas de esta tabla, las otras pantallas tienen su propio orden
  document.querySelectorAll('#vista-hitos th.ordenable').forEach(function (th) {
    let flecha = ' ⇅';
    if (f.ordenarPor === th.dataset.col) {
      flecha = f.direccion === 'asc' ? ' ▲' : ' ▼';
    }
    th.textContent = th.dataset.titulo + flecha;
  });

  const desde = estadoApp.total > 0 ? (f.pagina - 1) * f.tamano + 1 : 0;
  const hasta = Math.min(f.pagina * f.tamano, estadoApp.total);
  el('total-hitos').textContent = estadoApp.total + ' hitos encontrados';
  el('hit-info').textContent = 'Mostrando ' + desde + ' a ' + hasta + ' de ' + estadoApp.total
    + ' · Página ' + f.pagina + ' de ' + totalPaginas;
  el('hit-ant').disabled = f.pagina <= 1;
  el('hit-sig').disabled = f.pagina >= totalPaginas;
}

async function mostrarFicha(i) {
  const hito = estadoApp.hitos[i];
  const res = await api.consultarFicha(hito);
  if (!res.ok || !res.datos || res.datos.length === 0) {
    mostrarMensaje(res.ok ? 'No se encontró la ficha del hito.' : res.mensaje, 'err');
    return;
  }

  const d = res.datos[0];
  const horario = d.libreAcceso ? 'Libre acceso' : resumirHorarios(d.horarios);
  const ficha = el('ficha-hito');

  ficha.style.display = 'block';
  ficha.innerHTML = '<div class="flex-entre">'
    + '<h2 style="margin:0;">' + esc(d.nombreHito) + '</h2>'
    + '<button class="btn btn-pequeno" type="button" data-accion="cerrar">Cerrar</button>'
    + '</div>'
    + '<div style="margin-top:8px;">'
    + '<span class="badge ' + claseOperativo(d.estadoOperativo) + '">' + esc(d.estadoOperativo) + '</span> '
    + '<span class="texto-suave">' + esc(d.nombreEstado) + ' › ' + esc(d.nombreMunicipio) + ' › ' + esc(d.nombreParroquia) + '</span>'
    + '</div>'
    + '<div class="grid-ficha">'
    + '<div><b>Categorías</b>' + esc(d.categorias) + '</div>'
    + '<div><b>Horario</b>' + esc(horario) + '</div>'
    + '<div><b>Coordenadas</b>' + esc(d.latitud) + ', ' + esc(d.longitud) + '</div>'
    + '<div><b>Estado de conservación</b>' + esc(d.estadoConservacion || 'Sin dato') + '</div>'
    + '<div><b>Actividades culturales</b>' + esc(d.cantidadActividades) + '</div>'
    + '<div><b>Puntos de anclaje</b>' + esc(d.cantidadAnclajes) + '</div>'
    + '</div>';

  ficha.scrollIntoView({ behavior: 'smooth', block: 'nearest' });
}

// ---------- formularios de nuevo hito y editar hito ----------

const conservaciones = ['bueno', 'regular', 'malo'];
const estadosOperativos = ['disponible', 'enRestauracion', 'clausuradoTemporalmente', 'cerradoPermanentemente'];

let modoForm = 'nuevo';
let hitoEnEdicion = null;

// lee el texto de horarios de la ficha, por ejemplo "lunes 08:00-17:00, martes 08:00-17:00"
function leerHorarios(texto) {
  const dias = [];
  const rangos = [];
  if (texto) {
    texto.split(', ').forEach(function (parte) {
      const separado = parte.split(' ');
      dias.push(separado[0]);
      if (rangos.indexOf(separado[1]) < 0) rangos.push(separado[1]);
    });
  }
  return { dias: dias, rangos: rangos };
}

function valorNumero(id) {
  const texto = el(id).value.trim();
  if (texto === '') return null;
  const n = Number(texto);
  return isNaN(n) ? null : n;
}

function llenarMunicipiosForm() {
  const estado = el('fh-estado').value;
  const lista = estadoApp.catalogos.municipios
    .filter(function (m) { return m.nombreEstado === estado; })
    .map(function (m) { return m.nombreMunicipio; });
  llenarSelect('fh-municipio', unicos(lista), 'Selecciona un municipio');
  llenarParroquiasForm();
}

function llenarParroquiasForm() {
  const estado = el('fh-estado').value;
  const municipio = el('fh-municipio').value;
  const lista = estadoApp.catalogos.parroquias
    .filter(function (p) { return p.nombreEstado === estado && p.nombreMunicipio === municipio; })
    .map(function (p) { return p.nombreParroquia; });
  llenarSelect('fh-parroquia', unicos(lista), 'Selecciona una parroquia');
}

function actualizarHorarioForm() {
  const libre = el('fh-libre').checked;
  const varios = modoForm === 'editar' && hitoEnEdicion && hitoEnEdicion.horarioVarios;
  el('fh-horario').style.display = libre ? 'none' : 'block';
  el('fh-horario-nota').style.display = varios ? 'block' : 'none';
  el('fh-horario-campos').style.display = varios ? 'none' : 'block';
}

function mostrarErrorForm(texto) {
  const caja = el('error-form');
  caja.textContent = texto;
  caja.style.display = texto ? 'block' : 'none';
}

// arma el formulario vacio o con los datos de la ficha
function prepararFormulario(modo, ficha) {
  modoForm = modo;
  el('form-hito').reset();
  mostrarErrorForm('');

  const edicion = modo === 'editar';
  el('titulo-form').textContent = edicion ? 'Editar hito' : 'Nuevo hito';
  el('fh-operativo-campo').style.display = edicion ? 'block' : 'none';

  llenarSelect('fh-estado', unicos(estadoApp.catalogos.estados.map(function (e) { return e.nombreEstado; })), 'Selecciona un estado');
  llenarSelect('fh-conservacion', conservaciones, 'Sin dato');
  llenarSelect('fh-operativo', estadosOperativos, 'Selecciona');

  const actuales = edicion && ficha.categorias ? ficha.categorias.split(', ') : [];
  el('fh-categorias').innerHTML = estadoApp.catalogos.categorias.map(function (c) {
    const marcada = actuales.indexOf(c.nombreCategoria) >= 0 ? ' checked' : '';
    return '<label class="check-label"><input type="checkbox" value="' + esc(c.nombreCategoria) + '"' + marcada + '> '
      + esc(c.nombreCategoria) + '</label>';
  }).join('');

  const horarios = edicion ? leerHorarios(ficha.horarios) : { dias: [], rangos: [] };
  el('fh-dias').innerHTML = diasSemana.map(function (d) {
    const marcado = horarios.dias.indexOf(d) >= 0 ? ' checked' : '';
    return '<label class="check-label"><input type="checkbox" value="' + d + '"' + marcado + '> ' + nombreDia[d] + '</label>';
  }).join('');

  ['fh-estado', 'fh-municipio', 'fh-parroquia', 'fh-nombre'].forEach(function (id) {
    el(id).disabled = edicion;
  });

  if (edicion) {
    el('fh-estado').value = ficha.nombreEstado;
    llenarMunicipiosForm();
    el('fh-municipio').value = ficha.nombreMunicipio;
    llenarParroquiasForm();
    el('fh-parroquia').value = ficha.nombreParroquia;
    el('fh-nombre').value = ficha.nombreHito;
    el('fh-latitud').value = ficha.latitud;
    el('fh-longitud').value = ficha.longitud;
    el('fh-elevacion').value = ficha.elevacion;
    el('fh-altura').value = ficha.alturaEstructura;
    el('fh-conservacion').value = ficha.estadoConservacion || '';
    el('fh-operativo').value = ficha.estadoOperativo;
    el('fh-libre').checked = ficha.libreAcceso;

    if (horarios.rangos.length === 1) {
      const partes = horarios.rangos[0].split('-');
      el('fh-apertura').value = partes[0];
      el('fh-cierre').value = partes[1];
    }

    hitoEnEdicion = {
      nombreEstado: ficha.nombreEstado,
      nombreMunicipio: ficha.nombreMunicipio,
      nombreParroquia: ficha.nombreParroquia,
      nombreHito: ficha.nombreHito,
      libreAcceso: ficha.libreAcceso,
      categoriasActuales: actuales,
      horarioVarios: !ficha.libreAcceso && horarios.rangos.length > 1
    };
  } else {
    hitoEnEdicion = null;
    llenarMunicipiosForm();
  }

  actualizarHorarioForm();
  el('dialogo-hito').showModal();
}

function abrirNuevo() {
  prepararFormulario('nuevo', null);
}

async function abrirEdicion(i) {
  const res = await api.consultarFicha(estadoApp.hitos[i]);
  if (!res.ok || !res.datos || res.datos.length === 0) {
    mostrarMensaje(res.ok ? 'No se encontró el hito.' : res.mensaje, 'err');
    return;
  }
  prepararFormulario('editar', res.datos[0]);
}

function leerFormulario() {
  const marcados = function (selector) {
    return Array.from(document.querySelectorAll(selector + ' input:checked')).map(function (c) { return c.value; });
  };
  const edicion = modoForm === 'editar';
  const altura = valorNumero('fh-altura');

  return {
    nombreEstado: edicion ? hitoEnEdicion.nombreEstado : el('fh-estado').value,
    nombreMunicipio: edicion ? hitoEnEdicion.nombreMunicipio : el('fh-municipio').value,
    nombreParroquia: edicion ? hitoEnEdicion.nombreParroquia : el('fh-parroquia').value,
    nombreHito: edicion ? hitoEnEdicion.nombreHito : el('fh-nombre').value.trim(),
    libreAcceso: el('fh-libre').checked,
    latitud: valorNumero('fh-latitud'),
    longitud: valorNumero('fh-longitud'),
    elevacion: valorNumero('fh-elevacion'),
    altura: altura === null ? 0 : altura,
    conservacion: el('fh-conservacion').value,
    operativo: el('fh-operativo').value,
    categorias: marcados('#fh-categorias'),
    dias: marcados('#fh-dias'),
    apertura: el('fh-apertura').value,
    cierre: el('fh-cierre').value
  };
}

// devuelve el texto del error o vacio si todo esta bien
function validarFormulario(d) {
  if (!d.nombreEstado || !d.nombreMunicipio || !d.nombreParroquia) return 'Selecciona el estado, el municipio y la parroquia.';
  if (!d.nombreHito) return 'Escribe el nombre del hito.';
  if (d.latitud === null || d.latitud < -90 || d.latitud > 90) return 'La latitud debe estar entre -90 y 90.';
  if (d.longitud === null || d.longitud < -180 || d.longitud > 180) return 'La longitud debe estar entre -180 y 180.';
  if (d.elevacion === null) return 'Escribe la elevación del hito.';
  if (d.altura < 0) return 'La altura de la estructura no puede ser negativa.';
  if (d.categorias.length === 0) return 'El hito debe tener al menos una categoría.';

  const horarioFijo = modoForm === 'editar' && hitoEnEdicion.horarioVarios;
  if (!d.libreAcceso && !horarioFijo) {
    if (d.dias.length === 0) return 'Si el hito no es de libre acceso, marca los días de visita.';
    if (!d.apertura || !d.cierre) return 'Indica la hora de apertura y la de cierre.';
    if (d.apertura >= d.cierre) return 'La hora de apertura debe ser menor que la de cierre.';
  }
  return '';
}

// ejecuta los pasos en orden y se detiene en el primer error
async function ejecutarPasos(pasos) {
  for (const paso of pasos) {
    const res = await paso();
    if (!res.ok) return res;
  }
  return { ok: true };
}

function pasosDeEdicion(d) {
  const h = hitoEnEdicion;
  const pasos = [];

  // primero se agregan las categorias nuevas, asi nunca se queda sin ninguna
  d.categorias.forEach(function (c) {
    if (h.categoriasActuales.indexOf(c) < 0) pasos.push(function () { return api.agregarCategoria(h, c); });
  });

  // si pasa a pagado el horario tiene que existir antes de cambiar el hito
  if (!d.libreAcceso && !h.horarioVarios) {
    pasos.push(function () { return api.cambiarHorario(h, d.dias, d.apertura, d.cierre); });
  }

  pasos.push(function () { return api.actualizarHito(h, d); });

  // si pasa a libre acceso se borra el horario despues de cambiar el hito
  if (d.libreAcceso && !h.libreAcceso) {
    pasos.push(function () { return api.cambiarHorario(h, [], null, null); });
  }

  h.categoriasActuales.forEach(function (c) {
    if (d.categorias.indexOf(c) < 0) pasos.push(function () { return api.quitarCategoria(h, c); });
  });

  return pasos;
}

async function guardarFormulario(e) {
  e.preventDefault();
  mostrarErrorForm('');

  const datos = leerFormulario();
  const error = validarFormulario(datos);
  if (error) {
    mostrarErrorForm(error);
    return;
  }

  const boton = el('btn-guardar-form');
  boton.disabled = true;

  let res;
  if (modoForm === 'nuevo') {
    res = await api.registrarHito(datos);
  } else {
    res = await ejecutarPasos(pasosDeEdicion(datos));
  }

  boton.disabled = false;

  if (res.ok) {
    el('dialogo-hito').close();
    el('ficha-hito').style.display = 'none';
    mostrarMensaje('El hito "' + datos.nombreHito + '" fue ' + (modoForm === 'nuevo' ? 'registrado.' : 'actualizado.'), 'ok');
  } else {
    // el mensaje viene de la base de datos
    mostrarErrorForm(res.mensaje);
  }
  await cargarHitos();
}

function configurarFormulario() {
  el('btn-nuevo-hito').addEventListener('click', abrirNuevo);
  el('btn-cancelar-form').addEventListener('click', function () { el('dialogo-hito').close(); });
  el('form-hito').addEventListener('submit', guardarFormulario);
  el('fh-estado').addEventListener('change', llenarMunicipiosForm);
  el('fh-municipio').addEventListener('change', llenarParroquiasForm);
  el('fh-libre').addEventListener('change', actualizarHorarioForm);
}

// ---------- eliminar y filtros ----------

async function eliminarHito(i) {
  const hito = estadoApp.hitos[i];
  if (!confirm('¿Seguro que deseas eliminar el hito "' + hito.nombreHito + '"?')) return;

  const res = await api.eliminarHito(hito);
  if (res.ok) {
    mostrarMensaje('El hito "' + hito.nombreHito + '" fue eliminado.', 'ok');
    el('ficha-hito').style.display = 'none';
    await cargarHitos();
  } else {
    // el mensaje viene de la base de datos
    mostrarMensaje(res.mensaje, 'err');
  }
}

function aplicarFiltros() {
  const f = estadoApp.filtros;
  f.texto = el('hit-texto').value.trim();
  f.estado = el('hit-estado').value;
  f.municipio = el('hit-municipio').value;
  f.parroquia = el('hit-parroquia').value;
  f.categoria = el('hit-categoria').value;
  f.operativo = el('hit-operativo').value;
  f.pagina = 1;
  cargarHitos();
}

function limpiarFiltros() {
  el('hit-texto').value = '';
  el('hit-estado').value = '';
  llenarMunicipios();
  el('hit-categoria').value = '';
  el('hit-operativo').value = '';
  aplicarFiltros();
}

// el selector de rol es el de la pagina principal
// institucion y administrador gestionan hitos, solo el administrador gestiona el resto
function configurarRol() {
  const selector = el('selector-rol');
  const actualizar = function () {
    estadoApp.rol = selector.value;
    document.body.classList.toggle('admin', selector.value === 'institucion' || selector.value === 'administrador');
    document.body.classList.toggle('total', selector.value === 'administrador');
    document.querySelectorAll('.nota-rol').forEach(function (nota) {
      nota.textContent = textosRol[selector.value];
    });
  };
  selector.addEventListener('change', actualizar);
  actualizar();
}

function configurarEventos() {
  configurarFormulario();
  el('hit-filtrar').addEventListener('click', aplicarFiltros);
  el('hit-limpiar').addEventListener('click', limpiarFiltros);

  el('hit-texto').addEventListener('keydown', function (e) {
    if (e.key === 'Enter') aplicarFiltros();
  });
  el('hit-estado').addEventListener('change', llenarMunicipios);
  el('hit-municipio').addEventListener('change', llenarParroquias);

  document.querySelectorAll('#vista-hitos th.ordenable').forEach(function (th) {
    th.addEventListener('click', function () {
      const f = estadoApp.filtros;
      if (f.ordenarPor === th.dataset.col) {
        f.direccion = f.direccion === 'asc' ? 'desc' : 'asc';
      } else {
        f.ordenarPor = th.dataset.col;
        f.direccion = 'asc';
      }
      f.pagina = 1;
      cargarHitos();
    });
  });

  el('hit-tamano').addEventListener('change', function (e) {
    estadoApp.filtros.tamano = Number(e.target.value);
    estadoApp.filtros.pagina = 1;
    cargarHitos();
  });
  el('hit-ant').addEventListener('click', function () {
    if (estadoApp.filtros.pagina > 1) {
      estadoApp.filtros.pagina--;
      cargarHitos();
    }
  });
  el('hit-sig').addEventListener('click', function () {
    estadoApp.filtros.pagina++;
    cargarHitos();
  });

  el('tabla-hitos-body').addEventListener('click', function (e) {
    const boton = e.target.closest('button');
    if (!boton) return;
    if (boton.dataset.accion === 'ver') mostrarFicha(Number(boton.dataset.i));
    if (boton.dataset.accion === 'editar') abrirEdicion(Number(boton.dataset.i));
    if (boton.dataset.accion === 'eliminar') eliminarHito(Number(boton.dataset.i));
  });

  el('ficha-hito').addEventListener('click', function (e) {
    const boton = e.target.closest('button');
    if (boton && boton.dataset.accion === 'cerrar') el('ficha-hito').style.display = 'none';
  });

  // si en otra pantalla cambian las zonas o las categorias, se vuelven a pedir las listas
  document.addEventListener('catalogos-cambiaron', cargarListas);
}

// listas de estados, municipios, parroquias y categorias para los filtros y los formularios
async function cargarListas() {
  const res = await api.cargarCatalogos();
  if (res.ok) {
    estadoApp.catalogos = res.datos;
    llenarSelect('hit-estado', unicos(res.datos.estados.map(function (e) { return e.nombreEstado; })), 'Todos los estados');
    llenarMunicipios();
    llenarSelect('hit-categoria', unicos(res.datos.categorias.map(function (c) { return c.nombreCategoria; })), 'Todas las categorías');
  } else {
    mostrarMensaje(res.mensaje, 'err');
  }
}

async function iniciar() {
  configurarRol();
  configurarEventos();
  llenarSelect('hit-operativo', ['disponible', 'enRestauracion', 'clausuradoTemporalmente', 'cerradoPermanentemente'], 'Cualquiera');

  await cargarListas();
  await cargarHitos();
}

// este modulo se carga cuando principal.js ya coloco las pantallas en la pagina
iniciar();
