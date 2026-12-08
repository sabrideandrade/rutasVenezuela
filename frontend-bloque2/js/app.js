import * as api from './api.js';

// ==========================================
// 1. ESTADO GLOBAL DE LA APLICACION
// ==========================================
const estadoApp = {
  rol: 'visitante',
  catalogos: null,
  rutasLista: [],
  filtros: {
    texto: '',
    estado: '',
    municipio: '',
    categoria: '',
    dificultad: '',
    tipoRuta: '',
    ordenarPor: 'nombreRuta',
    direccion: 'asc',
    pagina: 1,
    tamano: 5
  },
  totalRegistros: 0,
  rutaActual: {
    estado: 'Distrito Capital',
    municipio: 'Libertador',
    nombreRuta: 'Caracas Colonial'
  },
  modoEditor: 'crear',
  pasosEditor: [],
  datosReporte: []
};

// ==========================================
// 2. INICIALIZACION Y CATALOGOS
// ==========================================
document.addEventListener('DOMContentLoaded', async () => {
  configurarNavegacion();
  configurarRol();
  inicializarFechasPorDefecto();

  estadoApp.catalogos = await api.cargarCatalogos();
  llenarSelectoresCatalogo();

  await cargarExplorador();
  await cargarDetalleRuta(estadoApp.rutaActual.estado, estadoApp.rutaActual.municipio, estadoApp.rutaActual.nombreRuta);
  await cargarListaExperienciasComercial();
  await generarReporteRanking();
  actualizarVistaPasosEditor();
});

function mostrarMensaje(texto, tipo = 'ok') {
  const el = document.getElementById('alerta-global');
  el.textContent = texto;
  el.className = `alerta ${tipo === 'ok' ? 'alerta-ok' : 'alerta-err'}`;
  el.style.display = 'block';
  setTimeout(() => { el.style.display = 'none'; }, 5500);
}

function inicializarFechasPorDefecto() {
  const hoy = new Date().toISOString().split('T')[0];
  document.getElementById('rec-fecha').value = hoy;
  document.getElementById('cred-fecha').value = hoy;
  document.getElementById('exp-activacion').value = hoy;
  document.getElementById('exp-vencimiento').value = '2027-02-28';
  document.getElementById('cred-codigo-nuevo').value = `RV-${Math.random().toString(36).substring(2, 6).toUpperCase()}-2026`;
}

function llenarSelectoresCatalogo() {
  const c = estadoApp.catalogos;

  ['filtro-estado', 'ed-estado', 'rep-estado'].forEach(id => {
    const sel = document.getElementById(id);
    c.estados.forEach(e => sel.add(new Option(e.nombreEstado, e.nombreEstado)));
  });

  const llenarMunicipios = (idSelect, estadoFiltro) => {
    const sel = document.getElementById(idSelect);
    const actual = sel.value;
    sel.innerHTML = idSelect === 'filtro-municipio' ? '<option value="">Todos los municipios</option>' : '';
    c.municipios
      .filter(m => !estadoFiltro || m.nombreEstado === estadoFiltro)
      .forEach(m => sel.add(new Option(m.nombreMunicipio, m.nombreMunicipio)));
    if (actual) sel.value = actual;
  };
  llenarMunicipios('filtro-municipio', '');
  llenarMunicipios('ed-municipio', document.getElementById('ed-estado').value);

  document.getElementById('filtro-estado').addEventListener('change', (e) => {
    llenarMunicipios('filtro-municipio', e.target.value);
  });
  document.getElementById('ed-estado').addEventListener('change', (e) => {
    llenarMunicipios('ed-municipio', e.target.value);
  });

  ['filtro-categoria', 'ed-categorias', 'rep-categoria'].forEach(id => {
    const sel = document.getElementById(id);
    c.categorias.forEach(cat => sel.add(new Option(cat.nombreCategoria, cat.nombreCategoria)));
  });

  ['rec-visitante', 'cred-visitante', 'eval-visitante', 'ed-visitante'].forEach(id => {
    const sel = document.getElementById(id);
    c.visitantes.forEach(v => {
      const val = `${v.tipoDocumento}|${v.numeroDocumento}`;
      sel.add(new Option(`${v.numeroDocumento} (${v.tipoDocumento})`, val));
    });
  });

  const selPasoHito = document.getElementById('paso-hito');
  const selCredHito = document.getElementById('cred-hito');
  c.hitos.forEach(h => {
    const val = `${h.nombreEstado}|${h.nombreMunicipio}|${h.nombreParroquia}|${h.nombreHito}`;
    selPasoHito.add(new Option(`${h.nombreHito} (${h.nombreEstado})`, val));
    if (h.libreAcceso === false) {
      selCredHito.add(new Option(`${h.nombreHito} (${h.nombreEstado})`, val));
    }
  });

  const selParada = document.getElementById('paso-parada');
  c.paradas.forEach(p => selParada.add(new Option(`${p.nombreParada} (${p.codigoOficial})`, p.codigoOficial)));

  const selVia = document.getElementById('paso-via');
  c.vias.forEach(v => selVia.add(new Option(`${v.nombreVia} (${v.codigoVia})`, v.codigoVia)));

  const selEdGuia = document.getElementById('ed-select-guia');
  const selExpGuia = document.getElementById('exp-guia');
  c.guias.forEach(g => {
    const val = `${g.rtn}|${g.codigoLicencia}`;
    const txt = `${g.nombreCompleto} (${g.rtn})`;
    selEdGuia.add(new Option(txt, val));
    selExpGuia.add(new Option(txt, val));
  });

  ['cred-rif', 'serv-rif', 'exp-rif'].forEach(id => {
    const sel = document.getElementById(id);
    c.comercios.forEach(com => sel.add(new Option(`${com.razonSocial} (${com.rif})`, com.rif)));
  });

  const selValidador = document.getElementById('val-validador');
  c.comercios.forEach(com => {
    if (com.idUsuario) selValidador.add(new Option(`Comercio: ${com.razonSocial}`, com.idUsuario));
  });
  c.guias.forEach(g => {
    if (g.idUsuario) selValidador.add(new Option(`Guía: ${g.nombreCompleto}`, g.idUsuario));
  });
}

// ==========================================
// 3. NAVEGACION Y ROLES
// ==========================================
function configurarNavegacion() {
  document.querySelectorAll('.menu button').forEach(btn => {
    btn.addEventListener('click', () => activarVista(btn.dataset.vista));
  });
}

function activarVista(idVista) {
  document.querySelectorAll('.vista').forEach(v => v.classList.remove('activa'));
  document.querySelectorAll('.menu button').forEach(b => b.classList.remove('activo'));

  document.getElementById(idVista).classList.add('activa');
  const btnMenu = document.querySelector(`.menu button[data-vista="${idVista}"]`);
  if (btnMenu) btnMenu.classList.add('activo');
}

function configurarRol() {
  const descripcionesRol = {
    visitante: 'Visitante: Explora rutas, consulta itinerarios, registra recorridos, adquiere credenciales y evalúa rutas completadas.',
    guia: 'Guía Turístico: Crea o edita rutas fijas, estructura secuencias de pasos y valida credenciales digitales.',
    comercio: 'Comercio Aliado: Publica servicios comerciales, crea experiencias promocionales y valida credenciales en horario autorizado.',
    institucion: 'Institución Pública: Consulta el ranking de calidad y seguridad de las rutas y supervisa el catálogo.',
    administrador: 'Administrador: Gestión completa para crear o eliminar rutas, asignar o desvincular guías, moderar reseñas y generar reportes.'
  };

  const sel = document.getElementById('selector-rol');
  const banner = document.getElementById('banner-rol');

  const actualizar = () => {
    estadoApp.rol = sel.value;
    banner.textContent = descripcionesRol[estadoApp.rol];
    renderizarTablaRutas();
  };

  sel.addEventListener('change', actualizar);
  actualizar();
}

// ==========================================
// 4. EXPLORADOR DE RUTAS
// ==========================================
async function cargarExplorador() {
  const res = await api.buscarRutas(estadoApp.filtros);
  if (!res.ok) {
    mostrarMensaje(res.mensaje, 'err');
    return;
  }

  estadoApp.rutasLista = res.datos || [];
  estadoApp.totalRegistros = estadoApp.rutasLista.length > 0 ? Number(estadoApp.rutasLista[0].totalRegistros) : 0;

  const selExpRuta = document.getElementById('exp-ruta');
  selExpRuta.innerHTML = '';
  estadoApp.rutasLista.forEach(r => {
    const val = `${r.nombreEstado}|${r.nombreMunicipio}|${r.nombreRuta}`;
    selExpRuta.add(new Option(`${r.nombreRuta} (${r.nombreEstado})`, val));
  });

  renderizarTablaRutas();
}

function renderizarTablaRutas() {
  const tbody = document.getElementById('tabla-rutas-body');
  const totalEl = document.getElementById('total-rutas');
  const infoPag = document.getElementById('info-paginado');

  totalEl.textContent = `${estadoApp.totalRegistros} rutas encontradas`;
  const totalPaginas = Math.max(1, Math.ceil(estadoApp.totalRegistros / estadoApp.filtros.tamano));
  infoPag.textContent = `Página ${estadoApp.filtros.pagina} de ${totalPaginas}`;

  document.getElementById('btn-pag-ant').disabled = estadoApp.filtros.pagina <= 1;
  document.getElementById('btn-pag-sig').disabled = estadoApp.filtros.pagina >= totalPaginas;

  if (estadoApp.rutasLista.length === 0) {
    tbody.innerHTML = '<tr><td colspan="8" class="texto-suave">No se encontraron rutas con los filtros seleccionados.</td></tr>';
    return;
  }

  tbody.innerHTML = estadoApp.rutasLista.map(r => {
    const claseDif = r.nivelDificultad === 'baja' ? 'badge-verde' : (r.nivelDificultad === 'media' ? 'badge-ambar' : 'badge-rojo');
    const btnEliminar = estadoApp.rol === 'administrador'
      ? `<button class="btn btn-pequeno btn-peligro" data-accion="eliminar" data-est="${r.nombreEstado}" data-mun="${r.nombreMunicipio}" data-nom="${r.nombreRuta}">Borrar</button>`
      : '';

    return `
      <tr>
        <td><strong>${r.nombreRuta}</strong></td>
        <td>${r.nombreMunicipio}, ${r.nombreEstado}</td>
        <td><span class="badge">${r.tipoRuta}</span></td>
        <td><span class="badge ${claseDif}">${r.nivelDificultad}</span></td>
        <td>${r.duracionEstimada} min</td>
        <td>${r.categorias || '—'}</td>
        <td>★ ${Number(r.calificacionPromedio).toFixed(1)}</td>
        <td style="display:flex; gap:5px; flex-wrap:wrap;">
          <button class="btn btn-pequeno btn-primario" data-accion="ver" data-est="${r.nombreEstado}" data-mun="${r.nombreMunicipio}" data-nom="${r.nombreRuta}">Ver detalle</button>
          <button class="btn btn-pequeno" data-accion="editar" data-est="${r.nombreEstado}" data-mun="${r.nombreMunicipio}" data-nom="${r.nombreRuta}">Editar</button>
          ${btnEliminar}
        </td>
      </tr>
    `;
  }).join('');
}

document.getElementById('btn-filtrar').addEventListener('click', () => {
  estadoApp.filtros.texto = document.getElementById('filtro-texto').value.trim();
  estadoApp.filtros.estado = document.getElementById('filtro-estado').value;
  estadoApp.filtros.municipio = document.getElementById('filtro-municipio').value;
  estadoApp.filtros.categoria = document.getElementById('filtro-categoria').value;
  estadoApp.filtros.dificultad = document.getElementById('filtro-dificultad').value;
  estadoApp.filtros.tipoRuta = document.getElementById('filtro-tipo').value;
  estadoApp.filtros.pagina = 1;
  cargarExplorador();
});

document.getElementById('btn-limpiar-filtros').addEventListener('click', () => {
  ['filtro-texto', 'filtro-estado', 'filtro-municipio', 'filtro-categoria', 'filtro-dificultad', 'filtro-tipo']
    .forEach(id => { document.getElementById(id).value = ''; });
  estadoApp.filtros = { ...estadoApp.filtros, texto: '', estado: '', municipio: '', categoria: '', dificultad: '', tipoRuta: '', pagina: 1 };
  cargarExplorador();
});

document.querySelectorAll('#vista-explorador th.ordenable').forEach(th => {
  th.addEventListener('click', () => {
    const col = th.dataset.col;
    if (estadoApp.filtros.ordenarPor === col) {
      estadoApp.filtros.direccion = estadoApp.filtros.direccion === 'asc' ? 'desc' : 'asc';
    } else {
      estadoApp.filtros.ordenarPor = col;
      estadoApp.filtros.direccion = 'asc';
    }
    cargarExplorador();
  });
});

document.getElementById('select-tamano').addEventListener('change', (e) => {
  estadoApp.filtros.tamano = Number(e.target.value);
  estadoApp.filtros.pagina = 1;
  cargarExplorador();
});

document.getElementById('btn-pag-ant').addEventListener('click', () => {
  if (estadoApp.filtros.pagina > 1) {
    estadoApp.filtros.pagina--;
    cargarExplorador();
  }
});

document.getElementById('btn-pag-sig').addEventListener('click', () => {
  estadoApp.filtros.pagina++;
  cargarExplorador();
});

document.getElementById('btn-nueva-ruta-rapida').addEventListener('click', () => {
  reiniciarEditor();
  activarVista('vista-editor');
});

document.getElementById('tabla-rutas-body').addEventListener('click', async (e) => {
  const btn = e.target.closest('button');
  if (!btn) return;
  const { accion, est, mun, nom } = btn.dataset;

  if (accion === 'ver') {
    await cargarDetalleRuta(est, mun, nom);
    activarVista('vista-detalle');
  } else if (accion === 'editar') {
    await abrirRutaEnEditor(est, mun, nom);
    activarVista('vista-editor');
  } else if (accion === 'eliminar') {
    if (!confirm(`¿Seguro que deseas eliminar la ruta "${nom}"?`)) return;
    const res = await api.eliminarRuta(est, mun, nom);
    mostrarMensaje(res.ok ? res.datos : res.mensaje, res.ok ? 'ok' : 'err');
    if (res.ok) cargarExplorador();
  }
});

// ==========================================
// 5. DETALLE DE RUTA PARA EL VISITANTE
// ==========================================
document.getElementById('btn-volver-explorador').addEventListener('click', () => activarVista('vista-explorador'));

document.getElementById('btn-toggle-recorrido').addEventListener('click', () => {
  const p = document.getElementById('panel-recorrido');
  p.style.display = p.style.display === 'none' ? 'block' : 'none';
});

document.getElementById('btn-toggle-credencial').addEventListener('click', () => {
  const p = document.getElementById('panel-credencial');
  p.style.display = p.style.display === 'none' ? 'block' : 'none';
});

document.getElementById('btn-toggle-evaluar').addEventListener('click', () => {
  const p = document.getElementById('panel-evaluar');
  p.style.display = p.style.display === 'none' ? 'block' : 'none';
});

document.getElementById('cred-tipo-destino').addEventListener('change', (e) => {
  const esHito = e.target.value === 'hito';
  document.getElementById('grupo-cred-hito').style.display = esHito ? 'block' : 'none';
  document.getElementById('grupo-cred-servicio').style.display = esHito ? 'none' : 'block';
  document.getElementById('grupo-cred-servicio-nombre').style.display = esHito ? 'none' : 'block';
});

async function cargarDetalleRuta(estado, municipio, nombreRuta) {
  estadoApp.rutaActual = { estado, municipio, nombreRuta };

  const [detRes, itRes, guiasRes, servRes, expRes, evalRes] = await Promise.all([
    api.consultarRutaDetalle(estado, municipio, nombreRuta),
    api.consultarItinerarioRuta(estado, municipio, nombreRuta),
    api.consultarGuiasRuta(estado, municipio, nombreRuta),
    api.consultarServiciosRuta(estado, municipio, nombreRuta, document.getElementById('det-servicios-tipologia').value),
    api.consultarExperienciasVigentes(estado, municipio, nombreRuta),
    api.consultarEvaluaciones(estado, municipio, nombreRuta)
  ]);

  const info = (detRes.ok && detRes.datos && detRes.datos[0]) ? detRes.datos[0] : null;
  document.getElementById('det-titulo').textContent = nombreRuta;
  if (info) {
    document.getElementById('det-badges').innerHTML = `
      <span class="badge">${info.tipoRuta}</span>
      <span class="badge">Origen: ${info.nombreMunicipio}, ${info.nombreEstado}</span>
      <span class="badge">Duración: ${info.duracionEstimada} min (Inicio ${info.mejorHorarioInicio})</span>
      <span class="badge">Dificultad ${info.nivelDificultad}</span>
      <span class="badge badge-verde">★ ${Number(info.calificacionPromedio).toFixed(1)} · Seguridad ${Number(info.seguridadPromedio).toFixed(1)}</span>
      <span class="badge">${info.recorridosCompletados} recorridos completados</span>
    `;
  }

  const itBody = document.getElementById('det-itinerario-body');
  const pasos = itRes.datos || [];
  itBody.innerHTML = pasos.length
    ? pasos.map(p => `
        <tr>
          <td><strong>${p.numero_secuencia}</strong></td>
          <td><span class="badge">${p.tipo_paso}</span></td>
          <td>${p.nombre_punto}</td>
          <td class="texto-suave">${p.via_acceso} (${p.modo_transporte})</td>
          <td><strong>${p.minutos_acumulados} min</strong></td>
        </tr>`).join('')
    : '<tr><td colspan="5" class="texto-suave">Sin etapas registradas.</td></tr>';

  const guiasBody = document.getElementById('det-guias-body');
  const guias = guiasRes.datos || [];
  guiasBody.innerHTML = guias.length
    ? guias.map(g => `
        <div style="border-bottom:1px solid #e5e7eb; padding:8px 0;">
          <strong>${g.nombreCompleto}</strong> · <span class="texto-suave">${g.rtn} (${g.acreditacionOficial})</span><br/>
          <span class="texto-suave">Trayectoria: ${g.aniosTrayectoria} años · Idiomas: ${g.idiomas || 'Español'} · Tarifa: $${g.tarifaHoraria}/h</span>
        </div>`).join('')
    : '<p class="texto-suave">No hay guías adscritos todavía a esta ruta.</p>';

  const servBody = document.getElementById('det-servicios-body');
  const servicios = servRes.datos || [];
  servBody.innerHTML = servicios.length
    ? servicios.map(s => `
        <tr>
          <td><strong>${s.nombreServicio}</strong></td>
          <td>${s.razonSocial}</td>
          <td><span class="badge">${s.tipologia}</span></td>
          <td>$${Number(s.precio).toFixed(2)}</td>
        </tr>`).join('')
    : '<tr><td colspan="4" class="texto-suave">No hay servicios vinculados a experiencias en esta ruta.</td></tr>';

  const expBody = document.getElementById('det-experiencias-body');
  const exps = expRes.datos || [];
  expBody.innerHTML = exps.length
    ? exps.map(ex => `
        <div style="border:1px solid #e5e7eb; border-radius:8px; padding:10px; margin-bottom:8px;">
          <div class="flex-entre">
            <strong>${ex.titulo}</strong>
            <span class="badge badge-verde">${ex.porcentajeDescuento}% dto · $${ex.precioTotal}</span>
          </div>
          <p class="texto-suave" style="margin:6px 0;">${ex.descripcion}</p>
          <span class="texto-suave">Comercio: ${ex.nombreComercio} · Guía: ${ex.nombreGuia} · Vence: ${ex.fechaVencimiento} · Código: <strong>${ex.codigoPromocional || 'N/A'}</strong></span>
        </div>`).join('')
    : '<p class="texto-suave">No hay experiencias promocionales vigentes para esta ruta.</p>';

  const evals = evalRes.datos || [];
  document.getElementById('det-resumen-eval').textContent = `${evals.length} evaluaciones verificadas`;
  const evalBody = document.getElementById('det-evaluaciones-body');
  evalBody.innerHTML = evals.length
    ? evals.map(ev => {
        const btnDel = estadoApp.rol === 'administrador'
          ? `<button class="btn btn-pequeno btn-peligro" onclick="window.eliminarResenaAdmin(${ev.codigoResena})">Eliminar reseña</button>`
          : '';
        return `
          <div style="border-bottom:1px solid #e5e7eb; padding:10px 0;" class="flex-entre">
            <div>
              <strong>★ ${ev.calificacion}/5</strong> · Seguridad: <strong>${ev.indiceSeguridad}/5</strong>
              <span class="badge badge-verde">✓ Recorrido verificado</span>
              <span class="texto-suave"> · ${ev.numeroDocumento} (${ev.fechaEmision})</span>
              <p style="margin:5px 0 0;">"${ev.opinion}"</p>
            </div>
            ${btnDel}
          </div>`;
      }).join('')
    : '<p class="texto-suave">Aún no hay evaluaciones registradas para esta ruta.</p>';
}

document.getElementById('det-servicios-tipologia').addEventListener('change', () => {
  const { estado, municipio, nombreRuta } = estadoApp.rutaActual;
  cargarDetalleRuta(estado, municipio, nombreRuta);
});

document.getElementById('form-recorrido').addEventListener('submit', async (e) => {
  e.preventDefault();
  const [tipoDoc, numDoc] = document.getElementById('rec-visitante').value.split('|');
  const res = await api.registrarRecorrido({
    tipoDoc,
    numDoc,
    estadoRuta: estadoApp.rutaActual.estado,
    municipioRuta: estadoApp.rutaActual.municipio,
    nombreRuta: estadoApp.rutaActual.nombreRuta,
    fecha: document.getElementById('rec-fecha').value,
    estadoRecorrido: document.getElementById('rec-estado').value
  });

  if (res.ok) {
    mostrarMensaje(`Recorrido #${res.datos} registrado correctamente.`, 'ok');
    document.getElementById('panel-recorrido').style.display = 'none';
    cargarDetalleRuta(estadoApp.rutaActual.estado, estadoApp.rutaActual.municipio, estadoApp.rutaActual.nombreRuta);
  } else {
    mostrarMensaje(res.mensaje, 'err');
  }
});

document.getElementById('form-credencial').addEventListener('submit', async (e) => {
  e.preventDefault();
  const [tipoDoc, numDoc] = document.getElementById('cred-visitante').value.split('|');
  const tipoDestino = document.getElementById('cred-tipo-destino').value;

  const payload = {
    codigoVerificacion: document.getElementById('cred-codigo-nuevo').value.trim(),
    fechaProgramada: document.getElementById('cred-fecha').value,
    horaProgramada: document.getElementById('cred-hora').value,
    montoAbonado: document.getElementById('cred-monto').value,
    cantidadBeneficiarios: document.getElementById('cred-beneficiarios').value,
    horaInicio: document.getElementById('cred-inicio').value,
    horaFin: document.getElementById('cred-fin').value,
    tipoDoc,
    numDoc
  };

  if (tipoDestino === 'hito') {
    const [estH, munH, parH, nomH] = document.getElementById('cred-hito').value.split('|');
    payload.estadoHito = estH;
    payload.municipioHito = munH;
    payload.parroquia = parH;
    payload.nombreHito = nomH;
  } else {
    payload.rif = document.getElementById('cred-rif').value;
    payload.nombreServicio = document.getElementById('cred-servicio-nombre').value.trim();
  }

  const res = await api.adquirirCredencial(payload);
  if (res.ok) {
    mostrarMensaje(res.datos, 'ok');
    document.getElementById('val-codigo').value = payload.codigoVerificacion;
    document.getElementById('panel-credencial').style.display = 'none';
    inicializarFechasPorDefecto();
  } else {
    mostrarMensaje(res.mensaje, 'err');
  }
});

document.getElementById('form-evaluar').addEventListener('submit', async (e) => {
  e.preventDefault();
  const [tipoDoc, numDoc] = document.getElementById('eval-visitante').value.split('|');
  const res = await api.registrarEvaluacionRuta({
    tipoDoc,
    numDoc,
    estadoRuta: estadoApp.rutaActual.estado,
    municipioRuta: estadoApp.rutaActual.municipio,
    nombreRuta: estadoApp.rutaActual.nombreRuta,
    calificacion: document.getElementById('eval-calificacion').value,
    indiceSeguridad: document.getElementById('eval-seguridad').value,
    opinion: document.getElementById('eval-opinion').value.trim()
  });

  if (res.ok) {
    mostrarMensaje(`Evaluación #${res.datos} publicada con recorrido verificado.`, 'ok');
    document.getElementById('eval-opinion').value = '';
    document.getElementById('panel-evaluar').style.display = 'none';
    cargarDetalleRuta(estadoApp.rutaActual.estado, estadoApp.rutaActual.municipio, estadoApp.rutaActual.nombreRuta);
  } else {
    mostrarMensaje(res.mensaje, 'err');
  }
});

window.eliminarResenaAdmin = async (codigoResena) => {
  if (!confirm(`¿Eliminar la reseña #${codigoResena}?`)) return;
  const res = await api.eliminarEvaluacion(codigoResena);
  mostrarMensaje(res.ok ? res.datos : res.mensaje, res.ok ? 'ok' : 'err');
  if (res.ok) {
    cargarDetalleRuta(estadoApp.rutaActual.estado, estadoApp.rutaActual.municipio, estadoApp.rutaActual.nombreRuta);
  }
};

// ==========================================
// 6. GESTION Y EDITOR DE RUTAS Y GUIAS
// ==========================================
document.getElementById('ed-tipo').addEventListener('change', (e) => {
  document.getElementById('grupo-ed-dinamica').style.display = e.target.value === 'dinamica' ? 'grid' : 'none';
});

document.getElementById('paso-tipo').addEventListener('change', (e) => {
  const esHito = e.target.value === 'hito';
  document.getElementById('grupo-paso-hito').style.display = esHito ? 'block' : 'none';
  document.getElementById('grupo-paso-parada').style.display = esHito ? 'none' : 'block';
});

document.getElementById('btn-agregar-paso').addEventListener('click', () => {
  const tipo = document.getElementById('paso-tipo').value;
  const seq = estadoApp.pasosEditor.length + 1;
  const viaSel = document.getElementById('paso-via');
  const modo = document.getElementById('paso-modo').value;
  const mins = Number(document.getElementById('paso-minutos').value || 0);

  const paso = {
    numeroSecuencia: seq,
    modoTransporte: seq === 1 ? null : modo,
    tiempoDesdeAnterior: seq === 1 ? null : mins,
    codigoVia: seq === 1 ? null : viaSel.value,
    etiquetaVia: seq === 1 ? 'Inicio' : `${viaSel.value} · ${modo}`
  };

  if (tipo === 'hito') {
    const hitoSel = document.getElementById('paso-hito');
    const [estH, munH, parH, nomH] = hitoSel.value.split('|');
    paso.nombreEstadoHito = estH;
    paso.nombreMunicipioHito = munH;
    paso.nombreParroquia = parH;
    paso.nombreHito = nomH;
    paso.codigoOficial = null;
    paso.etiquetaPunto = `Hito: ${nomH}`;
  } else {
    const parSel = document.getElementById('paso-parada');
    paso.nombreEstadoHito = null;
    paso.nombreMunicipioHito = null;
    paso.nombreParroquia = null;
    paso.nombreHito = null;
    paso.codigoOficial = parSel.value;
    paso.etiquetaPunto = `Parada: ${parSel.options[parSel.selectedIndex].text}`;
  }

  estadoApp.pasosEditor.push(paso);
  actualizarVistaPasosEditor();
});

function actualizarVistaPasosEditor() {
  const tbody = document.getElementById('ed-pasos-body');
  const valEl = document.getElementById('ed-validacion-reglas');

  estadoApp.pasosEditor.forEach((p, idx) => {
    p.numeroSecuencia = idx + 1;
    if (idx === 0) {
      p.modoTransporte = null;
      p.tiempoDesdeAnterior = null;
      p.codigoVia = null;
      p.etiquetaVia = 'Inicio del recorrido';
    }
  });

  tbody.innerHTML = estadoApp.pasosEditor.length
    ? estadoApp.pasosEditor.map((p, idx) => `
        <tr>
          <td><strong>${p.numeroSecuencia}</strong></td>
          <td>${p.etiquetaPunto}</td>
          <td class="texto-suave">${p.etiquetaVia}</td>
          <td>${p.tiempoDesdeAnterior ?? 0}</td>
          <td><button type="button" class="btn btn-pequeno btn-peligro" onclick="window.quitarPasoEditor(${idx})">✕</button></td>
        </tr>`).join('')
    : '<tr><td colspan="5" class="texto-suave">Agrega al menos 2 pasos (el primero y el último deben ser hitos).</td></tr>';

  const n = estadoApp.pasosEditor.length;
  const minDos = n >= 2;
  const iniHito = n > 0 && Boolean(estadoApp.pasosEditor[0].nombreHito);
  const finHito = n > 1 && Boolean(estadoApp.pasosEditor[n - 1].nombreHito);

  valEl.innerHTML = `
    ${minDos ? '✓' : '✗'} Mínimo 2 etapas (${n}) ·
    ${iniHito ? '✓' : '✗'} Paso 1 es Hito ·
    ${finHito ? '✓' : '✗'} Último paso es Hito
  `;
}

window.quitarPasoEditor = (idx) => {
  estadoApp.pasosEditor.splice(idx, 1);
  actualizarVistaPasosEditor();
};

function reiniciarEditor() {
  estadoApp.modoEditor = 'crear';
  estadoApp.pasosEditor = [];
  document.getElementById('ed-titulo-vista').textContent = 'Crear nueva ruta';
  document.getElementById('ed-nombre').value = '';
  document.getElementById('ed-nombre').disabled = false;
  document.getElementById('ed-estado').disabled = false;
  document.getElementById('ed-municipio').disabled = false;
  actualizarVistaPasosEditor();
}

document.getElementById('btn-limpiar-editor').addEventListener('click', reiniciarEditor);

async function abrirRutaEnEditor(estado, municipio, nombreRuta) {
  estadoApp.modoEditor = 'editar';
  estadoApp.rutaActual = { estado, municipio, nombreRuta };

  const [detRes, itRes] = await Promise.all([
    api.consultarRutaDetalle(estado, municipio, nombreRuta),
    api.consultarItinerarioRuta(estado, municipio, nombreRuta)
  ]);

  document.getElementById('ed-titulo-vista').textContent = `Editando: ${nombreRuta}`;
  document.getElementById('ed-nombre').value = nombreRuta;
  document.getElementById('ed-nombre').disabled = true;
  document.getElementById('ed-estado').value = estado;
  document.getElementById('ed-estado').dispatchEvent(new Event('change'));
  document.getElementById('ed-municipio').value = municipio;
  document.getElementById('ed-estado').disabled = true;
  document.getElementById('ed-municipio').disabled = true;

  if (detRes.ok && detRes.datos && detRes.datos[0]) {
    const d = detRes.datos[0];
    document.getElementById('ed-duracion').value = d.duracionEstimada;
    document.getElementById('ed-horario').value = d.mejorHorarioInicio;
    document.getElementById('ed-dificultad').value = d.nivelDificultad;
    document.getElementById('ed-tipo').value = d.tipoRuta;
  }

  estadoApp.pasosEditor = (itRes.datos || []).map(p => {
    const hitoEncontrado = estadoApp.catalogos.hitos.find(h => h.nombreHito === p.nombre_punto);
    const paradaEncontrada = estadoApp.catalogos.paradas.find(pa => pa.nombreParada === p.nombre_punto);
    const viaEncontrada = estadoApp.catalogos.vias.find(v => v.nombreVia === p.via_acceso);

    return {
      numeroSecuencia: p.numero_secuencia,
      modoTransporte: p.numero_secuencia === 1 ? null : p.modo_transporte,
      tiempoDesdeAnterior: p.numero_secuencia === 1 ? null : p.minutos_tramo,
      nombreEstadoHito: hitoEncontrado ? hitoEncontrado.nombreEstado : null,
      nombreMunicipioHito: hitoEncontrado ? hitoEncontrado.nombreMunicipio : null,
      nombreParroquia: hitoEncontrado ? hitoEncontrado.nombreParroquia : null,
      nombreHito: hitoEncontrado ? hitoEncontrado.nombreHito : null,
      codigoOficial: paradaEncontrada ? paradaEncontrada.codigoOficial : null,
      codigoVia: p.numero_secuencia === 1 ? null : (viaEncontrada ? viaEncontrada.codigoVia : 'VIA-CCS-01'),
      etiquetaPunto: `${p.tipo_paso}: ${p.nombre_punto}`,
      etiquetaVia: p.numero_secuencia === 1 ? 'Inicio' : `${p.via_acceso} · ${p.modo_transporte}`
    };
  });

  actualizarVistaPasosEditor();
  await cargarGuiasEditor(estado, municipio, nombreRuta);
}

document.getElementById('btn-guardar-ruta').addEventListener('click', async () => {
  const estado = document.getElementById('ed-estado').value;
  const municipio = document.getElementById('ed-municipio').value;
  const nombreRuta = document.getElementById('ed-nombre').value.trim();
  const duracion = document.getElementById('ed-duracion').value;
  const horarioInicio = document.getElementById('ed-horario').value;
  const nivelDificultad = document.getElementById('ed-dificultad').value;
  const tipoRuta = document.getElementById('ed-tipo').value;

  if (!nombreRuta) {
    mostrarMensaje('Debes escribir el nombre de la ruta.', 'err');
    return;
  }

  const etapasLimpias = estadoApp.pasosEditor.map(({ etiquetaPunto, etiquetaVia, ...resto }) => resto);

  if (estadoApp.modoEditor === 'crear') {
    const [tipoDoc, numDoc] = document.getElementById('ed-visitante').value.split('|');
    const res = await api.crearRutaCompleta({
      estado,
      municipio,
      nombreRuta,
      duracion,
      horarioInicio,
      nivelDificultad,
      tipoRuta,
      tipoDoc: tipoRuta === 'dinamica' ? tipoDoc : null,
      numDoc: tipoRuta === 'dinamica' ? numDoc : null,
      etapas: etapasLimpias,
      categorias: [document.getElementById('ed-categorias').value],
      preferencias: tipoRuta === 'dinamica' ? [document.getElementById('ed-pref-transporte').value] : []
    });

    mostrarMensaje(res.ok ? res.datos : res.mensaje, res.ok ? 'ok' : 'err');
    if (res.ok) {
      await cargarExplorador();
      await cargarGuiasEditor(estado, municipio, nombreRuta);
    }
  } else {
    const res1 = await api.actualizarRuta({ estado, municipio, nombreRuta, duracion, horarioInicio, nivelDificultad });
    if (!res1.ok) {
      mostrarMensaje(res1.mensaje, 'err');
      return;
    }
    const res2 = await api.reemplazarEtapasRuta(estado, municipio, nombreRuta, etapasLimpias);
    mostrarMensaje(res2.ok ? `${res1.datos} ${res2.datos}` : res2.mensaje, res2.ok ? 'ok' : 'err');
    if (res2.ok) await cargarExplorador();
  }
});

async function cargarGuiasEditor(estado, municipio, nombreRuta) {
  estadoApp.rutaActual = { estado, municipio, nombreRuta };
  document.getElementById('ed-ruta-guias-label').textContent = `Ruta activa: ${nombreRuta} (${municipio}, ${estado})`;

  const res = await api.consultarGuiasRuta(estado, municipio, nombreRuta);
  const cont = document.getElementById('ed-guias-body');
  const guias = res.datos || [];

  cont.innerHTML = guias.length
    ? guias.map(g => `
        <div class="flex-entre" style="border-bottom:1px solid #e5e7eb; padding:8px 0;">
          <span><strong>${g.nombreCompleto}</strong> · ${g.rtn} (${g.idiomas || 'Español'})</span>
          <button class="btn btn-pequeno btn-peligro" onclick="window.quitarGuiaRuta('${g.rtn}', '${g.codigoLicencia}')">Quitar guía</button>
        </div>`).join('')
    : '<p class="texto-suave">Ningún guía adscrito a esta ruta.</p>';
}

document.getElementById('btn-adscribir-guia').addEventListener('click', async () => {
  const [rtn, codigoLicencia] = document.getElementById('ed-select-guia').value.split('|');
  const { estado, municipio, nombreRuta } = estadoApp.rutaActual;
  const res = await api.asignarGuiaRuta({
    rtn,
    codigoLicencia,
    estadoRuta: estado,
    municipioRuta: municipio,
    nombreRuta
  });
  mostrarMensaje(res.ok ? res.datos : res.mensaje, res.ok ? 'ok' : 'err');
  if (res.ok) cargarGuiasEditor(estado, municipio, nombreRuta);
});

window.quitarGuiaRuta = async (rtn, codigoLicencia) => {
  const { estado, municipio, nombreRuta } = estadoApp.rutaActual;
  const res = await api.desvincularGuiaRuta({
    rtn,
    codigoLicencia,
    estadoRuta: estado,
    municipioRuta: municipio,
    nombreRuta
  });
  mostrarMensaje(res.ok ? res.datos : res.mensaje, res.ok ? 'ok' : 'err');
  if (res.ok) cargarGuiasEditor(estado, municipio, nombreRuta);
};

// ==========================================
// 7. CREDENCIALES Y GESTION COMERCIAL
// ==========================================
document.getElementById('btn-validar-cred').addEventListener('click', async () => {
  const codigo = document.getElementById('val-codigo').value.trim();
  const cont = document.getElementById('val-resultado');

  if (!codigo) {
    cont.innerHTML = '<div class="alerta alerta-err">Ingresa un código de verificación.</div>';
    return;
  }

  const res = await api.consultarCredencial(codigo);
  if (!res.ok || !res.datos || res.datos.length === 0) {
    cont.innerHTML = `<div class="alerta alerta-err">✗ No se encontró ninguna credencial con el código <strong>${codigo}</strong>.</div>`;
    return;
  }

  const c = res.datos[0];
  const esEmitido = c.estadoPase === 'emitido';
  const banner = esEmitido
    ? `<div class="alerta alerta-ok">✓ Credencial válida y lista para canje</div>`
    : `<div class="alerta alerta-err">✗ Estado actual: <strong>${c.estadoPase.toUpperCase()}</strong> (No disponible para nuevo canje)</div>`;

  const botonesAccion = esEmitido
    ? `<div style="display:flex; gap:8px; margin-top:12px;">
         <button class="btn btn-primario" onclick="window.ejecutarCanjeCredencial('${c.codigoVerificacion}')">Canjear ahora</button>
         <button class="btn btn-peligro" onclick="window.ejecutarCancelarCredencial('${c.codigoVerificacion}')">Cancelar pase</button>
       </div>`
    : '';

  cont.innerHTML = `
    ${banner}
    <table>
      <tr><th>Código</th><td><strong>${c.codigoVerificacion}</strong></td></tr>
      <tr><th>Destino / Servicio</th><td>${c.destino_o_servicio}</td></tr>
      <tr><th>Visitante</th><td>${c.numeroDocumento} (${c.tipoDocumento})</td></tr>
      <tr><th>Fecha programada</th><td>${c.fechaProgramada} · ${c.horaProgramada}</td></tr>
      <tr><th>Horario autorizado</th><td>${c.horaInicio} a ${c.horaFin}</td></tr>
      <tr><th>Beneficiarios / Monto</th><td>${c.cantidadBeneficiarios} personas · $${c.montoAbonado}</td></tr>
      <tr><th>Estado</th><td><span class="badge ${esEmitido ? 'badge-verde' : 'badge-rojo'}">${c.estadoPase}</span></td></tr>
    </table>
    ${botonesAccion}
  `;
});

window.ejecutarCanjeCredencial = async (codigo) => {
  const idValida = document.getElementById('val-validador').value;
  const res = await api.canjearCredencial(codigo, idValida);
  if (res.ok) {
    mostrarMensaje(res.datos, 'ok');
    document.getElementById('btn-validar-cred').click();
  } else {
    mostrarMensaje(res.mensaje, 'err');
  }
};

window.ejecutarCancelarCredencial = async (codigo) => {
  const res = await api.cancelarCredencial(codigo);
  if (res.ok) {
    mostrarMensaje(res.datos, 'ok');
    document.getElementById('btn-validar-cred').click();
  } else {
    mostrarMensaje(res.mensaje, 'err');
  }
};

document.getElementById('form-servicio').addEventListener('submit', async (e) => {
  e.preventDefault();
  const res = await api.crearServicio({
    rif: document.getElementById('serv-rif').value,
    nombreServicio: document.getElementById('serv-nombre').value.trim(),
    tipologia: document.getElementById('serv-tipologia').value,
    precio: document.getElementById('serv-precio').value
  });
  mostrarMensaje(res.ok ? res.datos : res.mensaje, res.ok ? 'ok' : 'err');
  if (res.ok) document.getElementById('serv-nombre').value = '';
});

document.getElementById('form-experiencia').addEventListener('submit', async (e) => {
  e.preventDefault();
  const [estadoRuta, municipioRuta, nombreRuta] = document.getElementById('exp-ruta').value.split('|');
  const [rtn, codigoLicencia] = document.getElementById('exp-guia').value.split('|');

  const res = await api.crearExperiencia({
    titulo: document.getElementById('exp-titulo').value.trim(),
    fechaActivacion: document.getElementById('exp-activacion').value,
    descripcion: document.getElementById('exp-descripcion').value.trim(),
    precioTotal: document.getElementById('exp-precio').value,
    cupoMaximo: document.getElementById('exp-cupo').value,
    porcentajeDescuento: document.getElementById('exp-descuento').value,
    fechaVencimiento: document.getElementById('exp-vencimiento').value,
    codigoPromocional: document.getElementById('exp-codigo').value.trim(),
    rif: document.getElementById('exp-rif').value,
    rtn,
    codigoLicencia,
    estadoRuta,
    municipioRuta,
    nombreRuta
  });

  mostrarMensaje(res.ok ? res.datos : res.mensaje, res.ok ? 'ok' : 'err');
  if (res.ok) {
    document.getElementById('exp-titulo').value = '';
    cargarListaExperienciasComercial();
  }
});

async function cargarListaExperienciasComercial() {
  const res = await api.consultarExperienciasVigentes();
  const cont = document.getElementById('com-experiencias-body');
  const lista = res.datos || [];

  cont.innerHTML = lista.length
    ? lista.map(ex => `
        <div class="flex-entre" style="border-bottom:1px solid #e5e7eb; padding:10px 0;">
          <div>
            <strong>${ex.titulo}</strong> · <span class="badge badge-verde">${ex.porcentajeDescuento}% dto · $${ex.precioTotal}</span><br/>
            <span class="texto-suave">Ruta: ${ex.nombreRuta} · Comercio: ${ex.nombreComercio} · Vigencia: ${ex.fechaActivacion} al ${ex.fechaVencimiento}</span>
          </div>
          <button class="btn btn-pequeno btn-peligro" onclick="window.borrarExperiencia('${ex.titulo}', '${ex.fechaActivacion}')">Eliminar</button>
        </div>`).join('')
    : '<p class="texto-suave">No hay experiencias promocionales vigentes.</p>';
}

window.borrarExperiencia = async (titulo, fechaActivacion) => {
  if (!confirm(`¿Eliminar la experiencia "${titulo}"?`)) return;
  const res = await api.eliminarExperiencia(titulo, fechaActivacion);
  mostrarMensaje(res.ok ? res.datos : res.mensaje, res.ok ? 'ok' : 'err');
  if (res.ok) cargarListaExperienciasComercial();
};

// ==========================================
// 8. REPORTES: RANKING DE CALIDAD Y SEGURIDAD
// ==========================================
async function generarReporteRanking() {
  const res = await api.obtenerRankingRutas({
    estado: document.getElementById('rep-estado').value,
    categoria: document.getElementById('rep-categoria').value,
    minEval: document.getElementById('rep-min-eval').value
  });

  if (!res.ok) {
    mostrarMensaje(res.mensaje, 'err');
    return;
  }

  estadoApp.datosReporte = res.datos || [];
  const tbody = document.getElementById('rep04-body');

  tbody.innerHTML = estadoApp.datosReporte.length
    ? estadoApp.datosReporte.map((r, i) => `
        <tr>
          <td><strong>${i + 1}</strong></td>
          <td><strong>${r.nombreRuta}</strong></td>
          <td>${r.nombreMunicipio}, ${r.nombreEstado}</td>
          <td><span class="badge">${r.tipoRuta}</span></td>
          <td>${r.cantidadEvaluaciones}</td>
          <td>★ ${Number(r.promedioCalificacion).toFixed(2)}</td>
          <td>${Number(r.promedioSeguridad).toFixed(2)} / 5.00</td>
          <td>${r.recorridosCompletados}</td>
        </tr>`).join('')
    : '<tr><td colspan="8" class="texto-suave">No hay rutas que cumplan el criterio del reporte.</td></tr>';
}

document.getElementById('btn-generar-rep04').addEventListener('click', generarReporteRanking);

document.getElementById('btn-exportar-csv').addEventListener('click', () => {
  if (!estadoApp.datosReporte.length) {
    mostrarMensaje('No hay filas en el reporte para exportar.', 'err');
    return;
  }
  const encabezados = ['Posicion', 'Ruta', 'Estado', 'Municipio', 'Tipo', 'Evaluaciones', 'Calificacion', 'Seguridad', 'Recorridos'];
  const filas = estadoApp.datosReporte.map((r, i) => [
    i + 1, `"${r.nombreRuta}"`, `"${r.nombreEstado}"`, `"${r.nombreMunicipio}"`,
    r.tipoRuta, r.cantidadEvaluaciones, r.promedioCalificacion, r.promedioSeguridad, r.recorridosCompletados
  ].join(','));

  const csv = [encabezados.join(','), ...filas].join('\n');
  const blob = new Blob([csv], { type: 'text/csv;charset=utf-8;' });
  const enlace = document.createElement('a');
  enlace.href = URL.createObjectURL(blob);
  enlace.download = 'Ranking_Rutas_Venezuela.csv';
  enlace.click();
});