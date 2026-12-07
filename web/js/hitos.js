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
  visitante: 'Rol visitante: puede explorar los hitos y ver la ficha de cada uno.',
  guia: 'Rol guía: puede explorar los hitos y ver la ficha de cada uno.',
  comercio: 'Rol comercio: puede explorar los hitos y ver la ficha de cada uno.',
  institucion: 'Rol institución: puede explorar los hitos y eliminar los que no estén en uso.',
  administrador: 'Rol administrador: puede explorar los hitos y eliminar los que no estén en uso.'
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
  const estado = el('filtro-estado').value;
  const lista = estadoApp.catalogos.municipios
    .filter(function (m) { return !estado || m.nombreEstado === estado; })
    .map(function (m) { return m.nombreMunicipio; });
  llenarSelect('filtro-municipio', unicos(lista), 'Todos los municipios');
  llenarParroquias();
}

function llenarParroquias() {
  const estado = el('filtro-estado').value;
  const municipio = el('filtro-municipio').value;
  const lista = estadoApp.catalogos.parroquias
    .filter(function (p) {
      return (!estado || p.nombreEstado === estado) && (!municipio || p.nombreMunicipio === municipio);
    })
    .map(function (p) { return p.nombreParroquia; });
  llenarSelect('filtro-parroquia', unicos(lista), 'Todas las parroquias');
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
        + '<button class="btn btn-pequeno btn-peligro solo-admin" type="button" data-accion="eliminar" data-i="' + i + '">Eliminar</button>'
        + '</td>'
        + '</tr>';
    }).join('');
  }

  document.querySelectorAll('th.ordenable').forEach(function (th) {
    let flecha = ' ⇅';
    if (f.ordenarPor === th.dataset.col) {
      flecha = f.direccion === 'asc' ? ' ▲' : ' ▼';
    }
    th.textContent = th.dataset.titulo + flecha;
  });

  const desde = estadoApp.total > 0 ? (f.pagina - 1) * f.tamano + 1 : 0;
  const hasta = Math.min(f.pagina * f.tamano, estadoApp.total);
  el('total-hitos').textContent = estadoApp.total + ' hitos encontrados';
  el('info-paginado').textContent = 'Mostrando ' + desde + ' a ' + hasta + ' de ' + estadoApp.total
    + ' · Página ' + f.pagina + ' de ' + totalPaginas;
  el('btn-pag-ant').disabled = f.pagina <= 1;
  el('btn-pag-sig').disabled = f.pagina >= totalPaginas;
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
  f.texto = el('filtro-texto').value.trim();
  f.estado = el('filtro-estado').value;
  f.municipio = el('filtro-municipio').value;
  f.parroquia = el('filtro-parroquia').value;
  f.categoria = el('filtro-categoria').value;
  f.operativo = el('filtro-operativo').value;
  f.pagina = 1;
  cargarHitos();
}

function limpiarFiltros() {
  el('filtro-texto').value = '';
  el('filtro-estado').value = '';
  llenarMunicipios();
  el('filtro-categoria').value = '';
  el('filtro-operativo').value = '';
  aplicarFiltros();
}

function configurarRol() {
  const selector = el('selector-rol');
  const actualizar = function () {
    estadoApp.rol = selector.value;
    document.body.classList.toggle('admin', selector.value === 'institucion' || selector.value === 'administrador');
    el('banner-rol').textContent = textosRol[selector.value];
  };
  selector.addEventListener('change', actualizar);
  actualizar();
}

function configurarEventos() {
  el('btn-filtrar').addEventListener('click', aplicarFiltros);
  el('btn-limpiar-filtros').addEventListener('click', limpiarFiltros);

  el('filtro-texto').addEventListener('keydown', function (e) {
    if (e.key === 'Enter') aplicarFiltros();
  });
  el('filtro-estado').addEventListener('change', llenarMunicipios);
  el('filtro-municipio').addEventListener('change', llenarParroquias);

  document.querySelectorAll('th.ordenable').forEach(function (th) {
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

  el('select-tamano').addEventListener('change', function (e) {
    estadoApp.filtros.tamano = Number(e.target.value);
    estadoApp.filtros.pagina = 1;
    cargarHitos();
  });
  el('btn-pag-ant').addEventListener('click', function () {
    if (estadoApp.filtros.pagina > 1) {
      estadoApp.filtros.pagina--;
      cargarHitos();
    }
  });
  el('btn-pag-sig').addEventListener('click', function () {
    estadoApp.filtros.pagina++;
    cargarHitos();
  });

  el('tabla-hitos-body').addEventListener('click', function (e) {
    const boton = e.target.closest('button');
    if (!boton) return;
    if (boton.dataset.accion === 'ver') mostrarFicha(Number(boton.dataset.i));
    if (boton.dataset.accion === 'eliminar') eliminarHito(Number(boton.dataset.i));
  });

  el('ficha-hito').addEventListener('click', function (e) {
    const boton = e.target.closest('button');
    if (boton && boton.dataset.accion === 'cerrar') el('ficha-hito').style.display = 'none';
  });
}

async function iniciar() {
  configurarRol();
  configurarEventos();
  llenarSelect('filtro-operativo', ['disponible', 'enRestauracion', 'clausuradoTemporalmente', 'cerradoPermanentemente'], 'Cualquiera');

  const res = await api.cargarCatalogos();
  if (res.ok) {
    estadoApp.catalogos = res.datos;
    llenarSelect('filtro-estado', unicos(res.datos.estados.map(function (e) { return e.nombreEstado; })), 'Todos los estados');
    llenarMunicipios();
    llenarSelect('filtro-categoria', unicos(res.datos.categorias.map(function (c) { return c.nombreCategoria; })), 'Todas las categorías');
  } else {
    mostrarMensaje(res.mensaje, 'err');
  }

  await cargarHitos();
}

// el script es un modulo, asi que la pagina ya esta cargada cuando llega aqui
iniciar();
