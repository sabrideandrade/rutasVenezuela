import { supabase, llamarFuncion } from './apiHitos.js';
import { el, esc, mostrarMensaje } from './utilidades.js';

// Pestana Reportes (Iliany).
// Toma la seccion vista-reportes de la pagina, genera cada reporte con una funcion de la base de datos
// y permite descargarlo en PDF y en Excel.
// Los reportes estan integrados en la pagina, sin herramienta externa de reportes.

// si es true se oculta lo que ya tenia la pestana y se muestra solo este centro de reportes
const reemplazarPestanaAnterior = true;

// librerias que se cargan solo cuando se descarga un archivo
const URL_JSPDF = 'https://esm.sh/jspdf@2.5.2';
const URL_AUTOTABLE = 'https://esm.sh/jspdf-autotable@3.8.4?deps=jspdf@2.5.2';
const URL_XLSX = 'https://esm.sh/xlsx@0.18.5';

const nombreRol = {
  visitante: 'Visitante',
  guia: 'Guía',
  comercio: 'Comercio',
  institucion: 'Institución',
  administrador: 'Administrador'
};

const estadosOperativos = ['disponible', 'enRestauracion', 'clausuradoTemporalmente', 'cerradoPermanentemente'];

const estado = {
  catalogos: { estados: [], categorias: [] },
  reporteId: null,
  resultado: null,
  generando: false,
  orden: { clave: null, dir: 1 }
};

// ---------- formato de los valores ----------

function dosDigitos(n) {
  return String(n).padStart(2, '0');
}

function formatearFecha(valor) {
  if (!valor) return '-';
  const d = new Date(valor);
  if (isNaN(d.getTime())) return String(valor);
  return dosDigitos(d.getDate()) + '/' + dosDigitos(d.getMonth() + 1) + '/' + d.getFullYear();
}

function formatearFechaHora(d) {
  return formatearFecha(d) + ' ' + dosDigitos(d.getHours()) + ':' + dosDigitos(d.getMinutes());
}

function vacio(v) {
  return v === null || v === undefined || v === '';
}

function obtener(columna, fila) {
  return columna.valor ? columna.valor(fila) : fila[columna.clave];
}

// texto que se ve en la tabla y en el PDF
function texto(columna, fila) {
  const v = obtener(columna, fila);
  if (vacio(v)) return '-';
  if (columna.tipo === 'entero') return String(Number(v));
  if (columna.tipo === 'decimal') return Number(v).toFixed(2);
  if (columna.tipo === 'porcentaje') return Number(v).toFixed(1) + '%';
  if (columna.tipo === 'fecha') return formatearFecha(v);
  return String(v);
}

// valor que va al Excel: los numeros se guardan como numeros para que se puedan sumar
function valorExcel(columna, fila) {
  const v = obtener(columna, fila);
  if (vacio(v)) return '';
  if (columna.tipo === 'entero' || columna.tipo === 'decimal' || columna.tipo === 'porcentaje') return Number(v);
  if (columna.tipo === 'fecha') return formatearFecha(v);
  return String(v);
}

function esNumerica(columna) {
  return columna.tipo === 'entero' || columna.tipo === 'decimal' || columna.tipo === 'porcentaje';
}

function sumar(filas, clave) {
  return filas.reduce(function (total, f) { return total + (Number(f[clave]) || 0); }, 0);
}

// ---------- definicion de los reportes ----------

const reportes = [
  {
    id: 'ranking',
    codigo: 'P08 / HU-79-R',
    titulo: 'Ranking de rutas por calidad y seguridad',
    descripcion: 'Ordena las rutas por su calificación y su índice de seguridad promedio, con el número de evaluaciones y de recorridos completados. Sirve para saber qué rutas funcionan mejor y cuáles hay que revisar.',
    roles: ['institucion', 'administrador'],
    funcion: 'fn_ranking_rutas',
    script: 'bloque2/funcionesReportesBloque2.sql',
    filtros: [
      { id: 'estado', etiqueta: 'Estado', tipo: 'estado' },
      { id: 'categoria', etiqueta: 'Categoría', tipo: 'categoria' },
      { id: 'minEval', etiqueta: 'Mínimo de evaluaciones', tipo: 'numero', valor: 0 }
    ],
    consultar: function (v) {
      return llamarFuncion('fn_ranking_rutas', {
        p_estado: v.estado || null,
        p_categoria: v.categoria || null,
        p_min_eval: Number(v.minEval || 0)
      });
    },
    preparar: function (filas) {
      return filas.map(function (f, i) { return Object.assign({}, f, { posicion: i + 1 }); });
    },
    columnas: [
      { clave: 'posicion', titulo: '#', tipo: 'entero' },
      { clave: 'nombreRuta', titulo: 'Ruta', tipo: 'texto' },
      { clave: 'nombreEstado', titulo: 'Estado', tipo: 'texto' },
      { clave: 'nombreMunicipio', titulo: 'Municipio', tipo: 'texto' },
      { clave: 'tipoRuta', titulo: 'Tipo', tipo: 'texto' },
      { clave: 'nivelDificultad', titulo: 'Dificultad', tipo: 'texto' },
      { clave: 'cantidadEvaluaciones', titulo: 'Evaluaciones', tipo: 'entero' },
      { clave: 'promedioCalificacion', titulo: 'Calificación', tipo: 'decimal' },
      { clave: 'promedioSeguridad', titulo: 'Seguridad', tipo: 'decimal' },
      { clave: 'recorridosCompletados', titulo: 'Recorridos completados', tipo: 'entero' }
    ],
    resumen: function (filas) {
      return [
        ['Rutas', filas.length],
        ['Evaluaciones', sumar(filas, 'cantidadEvaluaciones')],
        ['Recorridos completados', sumar(filas, 'recorridosCompletados')]
      ];
    }
  },
  {
    id: 'conservacion',
    codigo: 'P07 / HU-78-R',
    titulo: 'Estado de conservación del patrimonio',
    descripcion: 'Muestra cada hito con sus categorías, su estado operativo y de conservación, las incidencias activas por severidad, la fecha de la última incidencia y la calificación promedio. Los hitos con más incidencias críticas salen primero.',
    roles: ['institucion', 'administrador'],
    funcion: 'reporteConservacionHitos',
    script: 'sql/funcionesReportes.sql',
    filtros: [
      { id: 'estado', etiqueta: 'Estado', tipo: 'estado' },
      { id: 'categoria', etiqueta: 'Categoría', tipo: 'categoria' },
      { id: 'operativo', etiqueta: 'Estado operativo', tipo: 'lista', opciones: [{ valor: '', texto: 'Todos' }].concat(estadosOperativos.map(function (o) { return { valor: o, texto: o }; })) }
    ],
    consultar: function (v) {
      return llamarFuncion('reporteConservacionHitos', {
        pestado: v.estado || null,
        pcategoria: v.categoria || null,
        pestadooperativo: v.operativo || null
      });
    },
    columnas: [
      { clave: 'nombreHito', titulo: 'Hito', tipo: 'texto' },
      { clave: 'nombreEstado', titulo: 'Estado', tipo: 'texto' },
      { clave: 'nombreMunicipio', titulo: 'Municipio', tipo: 'texto' },
      { clave: 'categorias', titulo: 'Categorías', tipo: 'texto' },
      { clave: 'estadoOperativo', titulo: 'Operativo', tipo: 'texto' },
      { clave: 'estadoConservacion', titulo: 'Conservación', tipo: 'texto' },
      { clave: 'incidenciasCriticas', titulo: 'Críticas', tipo: 'entero', destacar: function (f) { return Number(f.incidenciasCriticas) > 0; } },
      { clave: 'incidenciasMedias', titulo: 'Medias', tipo: 'entero' },
      { clave: 'incidenciasBajas', titulo: 'Bajas', tipo: 'entero' },
      { clave: 'ultimaIncidencia', titulo: 'Última incidencia', tipo: 'fecha' },
      { clave: 'cantidadEvaluaciones', titulo: 'Evaluaciones', tipo: 'entero' },
      { clave: 'promedioCalificacion', titulo: 'Calificación', tipo: 'decimal' }
    ],
    resumen: function (filas) {
      const conIncidencias = filas.filter(function (f) {
        return Number(f.incidenciasCriticas) + Number(f.incidenciasMedias) + Number(f.incidenciasBajas) > 0;
      }).length;
      return [
        ['Hitos', filas.length],
        ['Hitos con incidencias activas', conIncidencias],
        ['Incidencias críticas', sumar(filas, 'incidenciasCriticas')],
        ['Incidencias medias', sumar(filas, 'incidenciasMedias')],
        ['Incidencias bajas', sumar(filas, 'incidenciasBajas')]
      ];
    }
  },
  {
    id: 'hitosEstado',
    codigo: 'Bloque 1',
    titulo: 'Hitos turísticos por estado',
    descripcion: 'Resume cuántos hitos hay en cada estado, cuántos son de libre acceso o con horario, cuántos están disponibles y cuántas actividades culturales y puntos de anclaje tienen.',
    roles: ['institucion', 'administrador'],
    funcion: 'reporteHitosPorEstado',
    script: 'sql/funcionesReportes.sql',
    filtros: [
      { id: 'estado', etiqueta: 'Estado', tipo: 'estado' }
    ],
    consultar: function (v) {
      return llamarFuncion('reporteHitosPorEstado', { pestado: v.estado || null });
    },
    columnas: [
      { clave: 'nombreEstado', titulo: 'Estado', tipo: 'texto' },
      { clave: 'totalHitos', titulo: 'Total de hitos', tipo: 'entero' },
      { clave: 'hitosLibres', titulo: 'Libre acceso', tipo: 'entero' },
      { clave: 'hitosConHorario', titulo: 'Con horario', tipo: 'entero' },
      { clave: 'hitosDisponibles', titulo: 'Disponibles', tipo: 'entero' },
      { clave: 'hitosNoDisponibles', titulo: 'No disponibles', tipo: 'entero' },
      { clave: 'actividadesCulturales', titulo: 'Actividades culturales', tipo: 'entero' },
      { clave: 'puntosAnclaje', titulo: 'Puntos de anclaje', tipo: 'entero' }
    ],
    resumen: function (filas) {
      return [
        ['Estados', filas.length],
        ['Hitos', sumar(filas, 'totalHitos')],
        ['Actividades culturales', sumar(filas, 'actividadesCulturales')],
        ['Puntos de anclaje', sumar(filas, 'puntosAnclaje')]
      ];
    }
  },
  {
    id: 'popularidad',
    codigo: 'HU-77-R',
    titulo: 'Popularidad de las categorías',
    descripcion: 'Compara las categorías de hitos por número de visitas y por calificación promedio de las evaluaciones. Sirve para saber qué tipos de lugares atraen más a los visitantes.',
    roles: ['administrador'],
    funcion: 'reportePopularidadCategorias',
    script: 'sql/funcionesReportes.sql',
    filtros: [],
    consultar: function () {
      return llamarFuncion('reportePopularidadCategorias', {});
    },
    columnas: [
      { clave: 'nombreCategoria', titulo: 'Categoría', tipo: 'texto' },
      { clave: 'cantidadHitos', titulo: 'Hitos', tipo: 'entero' },
      { clave: 'totalVisitas', titulo: 'Visitas', tipo: 'entero' },
      { clave: 'cantidadEvaluaciones', titulo: 'Evaluaciones', tipo: 'entero' },
      { clave: 'promedioCalificacion', titulo: 'Calificación promedio', tipo: 'decimal' }
    ],
    resumen: function (filas) {
      return [
        ['Categorías', filas.length],
        ['Visitas', sumar(filas, 'totalVisitas')],
        ['Evaluaciones', sumar(filas, 'cantidadEvaluaciones')]
      ];
    }
  },
  {
    id: 'demografia',
    codigo: 'HU-77-R',
    titulo: 'Demografía de los visitantes',
    descripcion: 'Muestra de qué países vienen los visitantes registrados y cuál es su idioma nativo, con la cantidad y el porcentaje de cada uno.',
    roles: ['administrador'],
    funcion: 'reporteDemografiaVisitantes',
    script: 'sql/funcionesReportes.sql',
    filtros: [
      { id: 'dimension', etiqueta: 'Mostrar', tipo: 'lista', opciones: [
        { valor: '', texto: 'País de origen e idioma nativo' },
        { valor: 'pais', texto: 'Solo país de origen' },
        { valor: 'idioma', texto: 'Solo idioma nativo' }
      ] }
    ],
    consultar: function (v) {
      return llamarFuncion('reporteDemografiaVisitantes', { pdimension: v.dimension || null });
    },
    columnas: [
      { clave: 'tipoDimension', titulo: 'Dato', tipo: 'texto', valor: function (f) { return f.tipoDimension === 'pais' ? 'País de origen' : 'Idioma nativo'; } },
      { clave: 'valor', titulo: 'Valor', tipo: 'texto' },
      { clave: 'cantidadVisitantes', titulo: 'Visitantes', tipo: 'entero' },
      { clave: 'porcentaje', titulo: 'Porcentaje', tipo: 'porcentaje' }
    ],
    resumen: function (filas) {
      const paises = filas.filter(function (f) { return f.tipoDimension === 'pais'; });
      const idiomas = filas.filter(function (f) { return f.tipoDimension === 'idioma'; });
      return [
        ['Visitantes', paises.length ? sumar(paises, 'cantidadVisitantes') : sumar(idiomas, 'cantidadVisitantes')],
        ['Países distintos', paises.length],
        ['Idiomas distintos', idiomas.length]
      ];
    }
  }
];

// ---------- rol y reporte actual ----------

function rolActual() {
  const selector = el('selector-rol');
  return selector ? selector.value : 'administrador';
}

function reportesPermitidos() {
  const rol = rolActual();
  return reportes.filter(function (r) { return r.roles.indexOf(rol) >= 0; });
}

function reporteActual() {
  return reportes.find(function (r) { return r.id === estado.reporteId; });
}

// ---------- interfaz ----------

function construirInterfaz(seccion) {
  const raiz = document.createElement('div');
  raiz.id = 'rpt-raiz';
  raiz.innerHTML = '<div class="tarjeta">'
    + '<div class="flex-entre">'
    + '<div><h2 style="margin:0;">Centro de reportes</h2>'
    + '<span class="texto-suave">Genera cada reporte y descárgalo en PDF o en Excel</span></div>'
    + '</div>'
    + '<div id="rpt-sinacceso" class="alerta alerta-info" style="display:none; margin-top:14px;"></div>'
    + '<div id="rpt-controles" style="margin-top:14px;">'
    + '<div class="campo rpt-selector"><label for="rpt-selector">Reporte</label><select id="rpt-selector"></select></div>'
    + '<p id="rpt-descripcion" class="texto-suave"></p>'
    + '<div id="rpt-filtros" class="grid-formulario"></div>'
    + '<div style="margin-top:12px;"><button id="rpt-generar" class="btn btn-primario" type="button">Generar reporte</button></div>'
    + '</div>'
    + '</div>'
    + '<div id="rpt-resultado" class="tarjeta" style="display:none;">'
    + '<div class="flex-entre">'
    + '<div><h2 id="rpt-titulo" style="margin:0;"></h2><span id="rpt-subtitulo" class="texto-suave"></span></div>'
    + '<div class="rpt-botones">'
    + '<button id="rpt-pdf" class="btn btn-primario" type="button">Descargar PDF</button>'
    + '<button id="rpt-excel" class="btn" type="button">Descargar Excel</button>'
    + '</div>'
    + '</div>'
    + '<div id="rpt-kpis" class="rpt-kpis"></div>'
    + '<div class="rpt-tabla-wrap"><table class="rpt-tabla"><thead id="rpt-thead"></thead><tbody id="rpt-tbody"></tbody></table></div>'
    + '<p id="rpt-pie" class="texto-suave" style="margin-bottom:0;"></p>'
    + '</div>';

  if (reemplazarPestanaAnterior) {
    Array.from(seccion.children).forEach(function (hijo) {
      hijo.setAttribute('data-rpt-oculto', '1');
    });
  }
  seccion.appendChild(raiz);
}

function opcionesDeFiltro(filtro) {
  if (filtro.tipo === 'estado') {
    return [{ valor: '', texto: 'Todos los estados' }].concat(estado.catalogos.estados.map(function (e) { return { valor: e, texto: e }; }));
  }
  if (filtro.tipo === 'categoria') {
    return [{ valor: '', texto: 'Todas las categorías' }].concat(estado.catalogos.categorias.map(function (c) { return { valor: c, texto: c }; }));
  }
  return filtro.opciones || [];
}

function leerFiltros(reporte) {
  const valores = {};
  reporte.filtros.forEach(function (f) {
    const campo = el('rpt-f-' + f.id);
    valores[f.id] = campo ? campo.value : '';
  });
  return valores;
}

function dibujarFiltros(reporte, anteriores) {
  const contenedor = el('rpt-filtros');
  contenedor.innerHTML = reporte.filtros.map(function (f) {
    const id = 'rpt-f-' + f.id;
    let control;
    if (f.tipo === 'numero') {
      control = '<input id="' + id + '" type="number" min="0" step="1" value="' + esc(f.valor) + '">';
    } else {
      control = '<select id="' + id + '">' + opcionesDeFiltro(f).map(function (o) {
        return '<option value="' + esc(o.valor) + '">' + esc(o.texto) + '</option>';
      }).join('') + '</select>';
    }
    return '<div class="campo"><label for="' + id + '">' + esc(f.etiqueta) + '</label>' + control + '</div>';
  }).join('');

  if (anteriores) {
    reporte.filtros.forEach(function (f) {
      const campo = el('rpt-f-' + f.id);
      if (campo && anteriores[f.id] !== undefined) campo.value = anteriores[f.id];
    });
  }
}

function describirFiltros(reporte, valores) {
  if (!reporte.filtros.length) return 'Sin filtros';
  return reporte.filtros.map(function (f) {
    const valor = valores[f.id];
    let textoValor = 'Todos';
    if (f.tipo === 'numero') {
      textoValor = String(valor === '' ? 0 : valor);
    } else if (valor) {
      const opcion = opcionesDeFiltro(f).find(function (o) { return o.valor === valor; });
      textoValor = opcion ? opcion.texto : valor;
    } else if (f.tipo === 'lista') {
      const primera = opcionesDeFiltro(f)[0];
      textoValor = primera ? primera.texto : 'Todos';
    }
    return f.etiqueta + ': ' + textoValor;
  }).join(' | ');
}

function actualizarPorRol() {
  const permitidos = reportesPermitidos();
  const aviso = el('rpt-sinacceso');
  const controles = el('rpt-controles');

  if (!permitidos.length) {
    aviso.textContent = 'El rol ' + (nombreRol[rolActual()] || rolActual()) + ' no tiene reportes asignados. Los reportes están disponibles para los roles Institución y Administrador.';
    aviso.style.display = 'block';
    controles.style.display = 'none';
    el('rpt-resultado').style.display = 'none';
    return;
  }

  aviso.style.display = 'none';
  controles.style.display = 'block';

  const selector = el('rpt-selector');
  selector.innerHTML = permitidos.map(function (r) {
    return '<option value="' + esc(r.id) + '">' + esc(r.titulo) + ' (' + esc(r.codigo) + ')</option>';
  }).join('');

  if (!permitidos.some(function (r) { return r.id === estado.reporteId; })) {
    estado.reporteId = permitidos[0].id;
  }
  selector.value = estado.reporteId;

  const reporte = reporteActual();
  el('rpt-descripcion').textContent = reporte.descripcion;
  dibujarFiltros(reporte, null);

  if (estado.resultado && permitidos.indexOf(estado.resultado.reporte) < 0) {
    estado.resultado = null;
    el('rpt-resultado').style.display = 'none';
  }
}

// ---------- generar y mostrar ----------

function textoDeError(reporte, mensaje) {
  if (/could not find the function|schema cache|does not exist/i.test(mensaje)) {
    return 'Falta la función "' + reporte.funcion + '" en la base de datos. Ejecuta ' + reporte.script + ' en el SQL Editor de Supabase y vuelve a intentar.';
  }
  return mensaje;
}

async function generar() {
  const reporte = reporteActual();
  if (!reporte || estado.generando) return;

  estado.generando = true;
  const boton = el('rpt-generar');
  boton.disabled = true;
  boton.textContent = 'Generando...';

  const filtros = leerFiltros(reporte);
  const res = await reporte.consultar(filtros);

  estado.generando = false;
  boton.disabled = false;
  boton.textContent = 'Generar reporte';

  if (!res.ok) {
    mostrarMensaje(textoDeError(reporte, res.mensaje), 'err');
    return;
  }

  let filas = res.datos || [];
  if (reporte.preparar) filas = reporte.preparar(filas);

  estado.resultado = {
    reporte: reporte,
    filas: filas,
    descripcionFiltros: describirFiltros(reporte, filtros),
    generado: new Date(),
    rol: rolActual()
  };
  estado.orden = { clave: null, dir: 1 };
  dibujarResultado();
}

function comparar(columna, a, b) {
  const x = obtener(columna, a);
  const y = obtener(columna, b);
  if (vacio(x) && vacio(y)) return 0;
  if (vacio(x)) return 1;
  if (vacio(y)) return -1;
  if (esNumerica(columna)) return Number(x) - Number(y);
  if (columna.tipo === 'fecha') return new Date(x) - new Date(y);
  return String(x).localeCompare(String(y), 'es', { numeric: true });
}

function filasOrdenadas() {
  const r = estado.resultado;
  const lista = r.filas.slice();
  if (estado.orden.clave) {
    const columna = r.reporte.columnas.find(function (c) { return c.clave === estado.orden.clave; });
    lista.sort(function (a, b) { return estado.orden.dir * comparar(columna, a, b); });
  }
  return lista;
}

function dibujarResultado() {
  const r = estado.resultado;
  const columnas = r.reporte.columnas;
  const filas = filasOrdenadas();

  el('rpt-titulo').textContent = r.reporte.titulo;
  el('rpt-subtitulo').textContent = r.reporte.codigo + ' | Generado el ' + formatearFechaHora(r.generado) + ' | ' + r.descripcionFiltros;

  el('rpt-kpis').innerHTML = filas.length
    ? r.reporte.resumen(r.filas).map(function (k) {
      return '<div class="rpt-kpi"><b>' + esc(k[1]) + '</b>' + esc(k[0]) + '</div>';
    }).join('')
    : '';

  el('rpt-thead').innerHTML = '<tr>' + columnas.map(function (c) {
    let flecha = ' ⇅';
    if (estado.orden.clave === c.clave) flecha = estado.orden.dir > 0 ? ' ▲' : ' ▼';
    return '<th class="rpt-th' + (esNumerica(c) ? ' rpt-num' : '') + '" data-clave="' + esc(c.clave) + '">' + esc(c.titulo) + flecha + '</th>';
  }).join('') + '</tr>';

  el('rpt-tbody').innerHTML = filas.length
    ? filas.map(function (f) {
      return '<tr>' + columnas.map(function (c) {
        let clase = esNumerica(c) ? 'rpt-num' : '';
        if (c.destacar && c.destacar(f)) clase += ' rpt-alerta';
        return '<td class="' + clase + '">' + esc(texto(c, f)) + '</td>';
      }).join('') + '</tr>';
    }).join('')
    : '<tr><td colspan="' + columnas.length + '" class="texto-suave">No hay datos para este reporte con esos filtros.</td></tr>';

  el('rpt-pie').textContent = filas.length + ' registros';
  el('rpt-pdf').disabled = filas.length === 0;
  el('rpt-excel').disabled = filas.length === 0;
  el('rpt-resultado').style.display = 'block';
}

// ---------- exportar ----------

function quitarAcentos(s) {
  return s.normalize('NFD').replace(/[\u0300-\u036f]/g, '');
}

function nombreArchivo() {
  const r = estado.resultado;
  const hoy = r.generado.getFullYear() + '-' + dosDigitos(r.generado.getMonth() + 1) + '-' + dosDigitos(r.generado.getDate());
  const base = quitarAcentos(r.reporte.titulo).toLowerCase().replace(/[^a-z0-9]+/g, '-').replace(/^-|-$/g, '');
  return 'reporte-' + base + '-' + hoy;
}

// datos del reporte tal como se ven en pantalla, para armar el PDF y el Excel
function datosParaExportar() {
  const r = estado.resultado;
  const columnas = r.reporte.columnas;
  const filas = filasOrdenadas();
  return {
    titulo: r.reporte.titulo,
    codigo: r.reporte.codigo,
    generado: formatearFechaHora(r.generado),
    rol: nombreRol[r.rol] || r.rol,
    filtros: r.descripcionFiltros,
    kpis: r.reporte.resumen(r.filas),
    columnas: columnas,
    encabezados: columnas.map(function (c) { return c.titulo; }),
    textos: filas.map(function (f) { return columnas.map(function (c) { return texto(c, f); }); }),
    valores: filas.map(function (f) { return columnas.map(function (c) { return valorExcel(c, f); }); })
  };
}

function descargarBlob(blob, nombre) {
  const url = URL.createObjectURL(blob);
  const enlace = document.createElement('a');
  enlace.href = url;
  enlace.download = nombre;
  document.body.appendChild(enlace);
  enlace.click();
  document.body.removeChild(enlace);
  setTimeout(function () { URL.revokeObjectURL(url); }, 2000);
}

async function descargarPdf() {
  const d = datosParaExportar();
  const nombre = nombreArchivo() + '.pdf';

  try {
    const moduloPdf = await import(URL_JSPDF);
    const moduloTabla = await import(URL_AUTOTABLE);
    const JsPdf = moduloPdf.jsPDF || (moduloPdf.default && moduloPdf.default.jsPDF) || moduloPdf.default;
    const autoTable = moduloTabla.default || moduloTabla.autoTable;

    const doc = new JsPdf({ orientation: d.encabezados.length > 6 ? 'landscape' : 'portrait', unit: 'pt', format: 'a4' });
    const ancho = doc.internal.pageSize.getWidth();
    const alto = doc.internal.pageSize.getHeight();

    // encabezado
    doc.setFillColor(31, 41, 55);
    doc.rect(0, 0, ancho, 64, 'F');
    doc.setTextColor(255, 255, 255);
    doc.setFont('helvetica', 'bold');
    doc.setFontSize(11);
    doc.text('RutasVenezuela', 36, 26);
    doc.setFontSize(16);
    doc.text(d.titulo, 36, 48);

    // datos del reporte
    doc.setTextColor(55, 65, 81);
    doc.setFont('helvetica', 'normal');
    doc.setFontSize(9);
    let y = 84;
    const lineas = [
      'Reporte ' + d.codigo + '   |   Generado el ' + d.generado + '   |   Rol: ' + d.rol,
      'Filtros: ' + d.filtros
    ];
    if (d.kpis.length) {
      lineas.push('Resumen: ' + d.kpis.map(function (k) { return k[0] + ': ' + k[1]; }).join('   |   '));
    }
    lineas.forEach(function (linea) {
      const partes = doc.splitTextToSize(linea, ancho - 72);
      doc.text(partes, 36, y);
      y += partes.length * 12;
    });

    const estilosColumnas = {};
    d.columnas.forEach(function (c, i) {
      if (esNumerica(c)) estilosColumnas[i] = { halign: 'right' };
    });

    autoTable(doc, {
      head: [d.encabezados],
      body: d.textos,
      startY: y + 6,
      margin: { left: 36, right: 36, bottom: 40 },
      styles: { fontSize: 8, cellPadding: 4, overflow: 'linebreak' },
      headStyles: { fillColor: [31, 41, 55], textColor: 255, fontStyle: 'bold' },
      alternateRowStyles: { fillColor: [249, 250, 251] },
      columnStyles: estilosColumnas,
      showHead: 'everyPage'
    });

    // pie de pagina
    const paginas = doc.getNumberOfPages();
    for (let i = 1; i <= paginas; i++) {
      doc.setPage(i);
      doc.setFontSize(8);
      doc.setTextColor(107, 114, 128);
      doc.text('RutasVenezuela - ' + d.titulo, 36, alto - 20);
      doc.text('Página ' + i + ' de ' + paginas, ancho - 36, alto - 20, { align: 'right' });
    }

    doc.save(nombre);
    mostrarMensaje('Se descargó ' + nombre, 'ok');
  } catch (error) {
    console.error(error);
    mostrarMensaje('No se pudo cargar el generador de PDF (revisa tu conexión a internet). Se abrió la vista de impresión: elige "Guardar como PDF".', 'err');
    imprimirReporte(d);
  }
}

async function descargarExcel() {
  const d = datosParaExportar();
  const nombre = nombreArchivo() + '.xlsx';

  try {
    const modulo = await import(URL_XLSX);
    const XLSX = modulo.utils ? modulo : (modulo.default || modulo);

    const hojaDatos = [
      ['RutasVenezuela - ' + d.titulo],
      ['Reporte ' + d.codigo + ' | Generado el ' + d.generado + ' | Rol: ' + d.rol],
      ['Filtros: ' + d.filtros],
      d.kpis.length ? [d.kpis.map(function (k) { return k[0] + ': ' + k[1]; }).join(' | ')] : [],
      [],
      d.encabezados
    ].concat(d.valores);

    const hoja = XLSX.utils.aoa_to_sheet(hojaDatos);
    hoja['!cols'] = d.encabezados.map(function (titulo, i) {
      let ancho = titulo.length;
      d.textos.forEach(function (fila) { ancho = Math.max(ancho, String(fila[i]).length); });
      return { wch: Math.min(Math.max(ancho + 2, 10), 60) };
    });

    const libro = XLSX.utils.book_new();
    XLSX.utils.book_append_sheet(libro, hoja, 'Reporte');
    XLSX.writeFile(libro, nombre);
    mostrarMensaje('Se descargó ' + nombre, 'ok');
  } catch (error) {
    console.error(error);
    descargarCsv(d);
    mostrarMensaje('No se pudo cargar el generador de Excel (revisa tu conexión a internet). Se descargó un archivo CSV, que Excel también abre.', 'err');
  }
}

function descargarCsv(d) {
  const celda = function (v) { return '"' + String(v).replace(/"/g, '""') + '"'; };
  const lineas = [d.encabezados.map(celda).join(',')].concat(d.textos.map(function (f) { return f.map(celda).join(','); }));
  const blob = new Blob(['\ufeff' + lineas.join('\r\n')], { type: 'text/csv;charset=utf-8;' });
  descargarBlob(blob, nombreArchivo() + '.csv');
}

// plan B del PDF: abre una pagina limpia con el reporte para imprimirla o guardarla como PDF
function imprimirReporte(d) {
  const ventana = window.open('', '_blank');
  if (!ventana) {
    mostrarMensaje('El navegador bloqueó la ventana de impresión. Permite las ventanas emergentes para este sitio.', 'err');
    return;
  }
  const encabezado = d.columnas.map(function (c) {
    return '<th' + (esNumerica(c) ? ' class="n"' : '') + '>' + esc(c.titulo) + '</th>';
  }).join('');
  const cuerpo = d.textos.map(function (fila) {
    return '<tr>' + fila.map(function (v, i) {
      return '<td' + (esNumerica(d.columnas[i]) ? ' class="n"' : '') + '>' + esc(v) + '</td>';
    }).join('') + '</tr>';
  }).join('');

  ventana.document.write('<!DOCTYPE html><html lang="es"><head><meta charset="UTF-8"><title>' + esc(d.titulo) + '</title>'
    + '<style>body{font-family:Segoe UI,Arial,sans-serif;color:#1f2937;margin:24px}h1{font-size:20px;margin:0 0 4px}'
    + 'p{font-size:12px;color:#4b5563;margin:2px 0}table{width:100%;border-collapse:collapse;margin-top:14px;font-size:11px}'
    + 'th{background:#1f2937;color:#fff;text-align:left;padding:6px}td{padding:5px 6px;border-bottom:1px solid #e5e7eb}'
    + '.n{text-align:right}tr:nth-child(even) td{background:#f9fafb}</style></head><body>'
    + '<h1>RutasVenezuela - ' + esc(d.titulo) + '</h1>'
    + '<p>Reporte ' + esc(d.codigo) + ' | Generado el ' + esc(d.generado) + ' | Rol: ' + esc(d.rol) + '</p>'
    + '<p>Filtros: ' + esc(d.filtros) + '</p>'
    + '<table><thead><tr>' + encabezado + '</tr></thead><tbody>' + cuerpo + '</tbody></table></body></html>');
  ventana.document.close();
  ventana.focus();
  setTimeout(function () { ventana.print(); }, 300);
}

// ---------- listas de filtros ----------

async function cargarCatalogos() {
  const resultados = await Promise.all([
    supabase.from('estado').select('nombreEstado'),
    supabase.from('categoria').select('nombreCategoria')
  ]);
  if (!resultados[0].error) {
    estado.catalogos.estados = (resultados[0].data || []).map(function (e) { return e.nombreEstado; })
      .sort(function (a, b) { return a.localeCompare(b, 'es'); });
  }
  if (!resultados[1].error) {
    estado.catalogos.categorias = (resultados[1].data || []).map(function (c) { return c.nombreCategoria; })
      .sort(function (a, b) { return a.localeCompare(b, 'es'); });
  }
}

async function recargarListas() {
  await cargarCatalogos();
  const reporte = reporteActual();
  if (reporte && el('rpt-filtros')) dibujarFiltros(reporte, leerFiltros(reporte));
}

// ---------- inicio ----------

export async function iniciarReportes() {
  const seccion = document.getElementById('vista-reportes');
  if (!seccion) {
    console.warn('No se encontro la seccion vista-reportes, no se cargan los reportes.');
    return;
  }

  construirInterfaz(seccion);
  await cargarCatalogos();
  actualizarPorRol();

  el('rpt-selector').addEventListener('change', function (e) {
    estado.reporteId = e.target.value;
    const reporte = reporteActual();
    el('rpt-descripcion').textContent = reporte.descripcion;
    dibujarFiltros(reporte, null);
    generar();
  });

  el('rpt-generar').addEventListener('click', generar);
  el('rpt-pdf').addEventListener('click', descargarPdf);
  el('rpt-excel').addEventListener('click', descargarExcel);

  el('rpt-thead').addEventListener('click', function (e) {
    const th = e.target.closest('th.rpt-th');
    if (!th || !estado.resultado) return;
    const clave = th.dataset.clave;
    if (estado.orden.clave === clave) {
      estado.orden.dir = -estado.orden.dir;
    } else {
      estado.orden = { clave: clave, dir: 1 };
    }
    dibujarResultado();
  });

  const selectorRol = el('selector-rol');
  if (selectorRol) selectorRol.addEventListener('change', actualizarPorRol);

  // si en otra pantalla cambian los estados o las categorias, se actualizan los filtros
  document.addEventListener('catalogos-cambiaron', recargarListas);

  // la primera vez que se abre la pestana se genera el reporte
  const observador = new MutationObserver(function () {
    if (seccion.classList.contains('activa') && !estado.resultado && reporteActual() && reportesPermitidos().length) {
      recargarListas().then(generar);
    }
  });
  observador.observe(seccion, { attributes: true, attributeFilter: ['class'] });
  if (seccion.classList.contains('activa') && reportesPermitidos().length) generar();
}
