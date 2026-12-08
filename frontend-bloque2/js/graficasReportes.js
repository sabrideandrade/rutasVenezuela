const URL_CHART = 'https://esm.sh/chart.js@4.4.7/auto';

const PALETA = [
  '#2563eb',
  '#059669',
  '#d97706',
  '#7c3aed',
  '#dc2626',
  '#0891b2',
  '#4f46e5'
];

let instanciaGrafica = null;

// Limpia flechas de ordenamiento y repara posibles acentos dañados al leer la tabla
function limpiarTexto(texto) {
  return String(texto || '')
    .replace(/â‡…|â–²|â–¼|[⇅▲▼↑↓↕]/g, '')
    .replace(/Ã¡/g, 'á')
    .replace(/Ã©/g, 'é')
    .replace(/Ã­/g, 'í')
    .replace(/Ã³/g, 'ó')
    .replace(/Ãº/g, 'ú')
    .replace(/Ã±/g, 'ñ')
    .replace(/Ã/g, 'Á')
    .replace(/Ã‰/g, 'É')
    .replace(/Ã/g, 'Í')
    .replace(/Ã“/g, 'Ó')
    .replace(/Ãš/g, 'Ú')
    .replace(/Ã‘/g, 'Ñ')
    .replace(/CategorÃa/g, 'Categoría')
    .replace(/MÃnimo/g, 'Mínimo')
    .replace(/\s+/g, ' ')
    .trim();
}

function parsearNumero(valor) {
  const limpio = String(valor || '').replace(/%/g, '').trim();
  if (!limpio || limpio === '-' || /[\/:]/.test(limpio)) return NaN;
  if (/^\d{1,3}(\.\d{3})+(,\d+)?$/.test(limpio)) {
    return Number(limpio.replace(/\./g, '').replace(',', '.'));
  }
  if (/^-?\d+,\d+$/.test(limpio)) {
    return Number(limpio.replace(',', '.'));
  }
  return Number(limpio);
}

function nombreArchivoPng(titulo, sufijo) {
  const hoy = new Date();
  const fecha = [
    hoy.getFullYear(),
    String(hoy.getMonth() + 1).padStart(2, '0'),
    String(hoy.getDate()).padStart(2, '0')
  ].join('-');

  const base = limpiarTexto(titulo)
    .normalize('NFD')
    .replace(/[\u0300-\u036f]/g, '')
    .toLowerCase()
    .replace(/[^a-z0-9]+/g, '-')
    .replace(/^-|-$/g, '') || 'reporte';

  return `grafica-${base}${sufijo ? '-' + sufijo : ''}-${fecha}.png`;
}

function inyectarEstilos() {
  if (document.getElementById('rv-estilos-grafica')) return;
  const style = document.createElement('style');
  style.id = 'rv-estilos-grafica';
  style.textContent = `
    .rv-modal-fondo {
      position: fixed;
      inset: 0;
      background: rgba(15, 23, 42, 0.65);
      display: flex;
      align-items: center;
      justify-content: center;
      z-index: 9999;
      padding: 20px;
    }
    .rv-modal-caja {
      background: #ffffff;
      border-radius: 10px;
      width: 100%;
      max-width: 980px;
      max-height: 92vh;
      overflow-y: auto;
      padding: 20px 24px;
      box-shadow: 0 20px 40px rgba(0, 0, 0, 0.25);
    }
    .rv-modal-cabecera {
      display: flex;
      justify-content: space-between;
      align-items: center;
      gap: 12px;
      margin-bottom: 14px;
    }
    .rv-modal-cabecera h3 {
      margin: 0;
      font-size: 18px;
      color: #111827;
    }
    .rv-modal-cerrar {
      background: transparent;
      border: none;
      font-size: 26px;
      line-height: 1;
      cursor: pointer;
      color: #6b7280;
    }
    .rv-modal-controles {
      display: flex;
      flex-wrap: wrap;
      gap: 12px;
      align-items: center;
      margin-bottom: 16px;
    }
    .rv-modal-controles label {
      font-size: 13px;
      color: #374151;
      display: flex;
      align-items: center;
      gap: 6px;
    }
    .rv-modal-controles select {
      padding: 6px 10px;
      border: 1px solid #d1d5db;
      border-radius: 6px;
      font-size: 13px;
      background: #ffffff;
    }
    .rv-canvas-wrap {
      position: relative;
      width: 100%;
      min-height: 400px;
      background: #ffffff;
    }
  `;
  document.head.appendChild(style);
}

function extraerDatosDesdeTabla() {
  const thead = document.getElementById('rpt-thead');
  const tbody = document.getElementById('rpt-tbody');
  if (!thead || !tbody) return null;

  const encabezados = Array.from(thead.querySelectorAll('th')).map((th) =>
    limpiarTexto(th.textContent)
  );
  const filas = Array.from(tbody.querySelectorAll('tr'))
    .map((tr) => Array.from(tr.querySelectorAll('td')).map((td) => limpiarTexto(td.textContent)))
    .filter((celdas) => celdas.length === encabezados.length && celdas.length > 1);

  if (!encabezados.length || !filas.length) return null;

  const esIndice = (h) => /^(#|n°|no\.?|nro\.?)$/i.test(h);

  // Detecta la columna principal de etiquetas (maneja el caso especial de Demografía: Dato + Valor)
  const idxDato = encabezados.findIndex((h) => /^dato$/i.test(h));
  const idxValor = encabezados.findIndex((h) => /^valor$/i.test(h));

  let etiquetas = [];
  const columnasIgnorar = new Set();

  if (idxDato !== -1 && idxValor !== -1) {
    etiquetas = filas.map((f) => `${f[idxValor]} (${f[idxDato]})`);
    columnasIgnorar.add(idxDato);
    columnasIgnorar.add(idxValor);
  } else {
    let idxEtiqueta = encabezados.findIndex((h, i) => {
      if (esIndice(h)) return false;
      return filas.some((f) => Number.isNaN(parsearNumero(f[i])) && f[i] !== '' && f[i] !== '-');
    });
    if (idxEtiqueta === -1) idxEtiqueta = 0;
    etiquetas = filas.map((f) => f[idxEtiqueta] || 'Sin nombre');
    columnasIgnorar.add(idxEtiqueta);
  }

  // Extrae todas las columnas numéricas graficables
  const series = [];
  encabezados.forEach((nombre, i) => {
    if (columnasIgnorar.has(i) || esIndice(nombre)) return;
    const numeros = filas.map((f) => parsearNumero(f[i]));
    const validos = numeros.filter((n) => !Number.isNaN(n)).length;
    if (validos > 0 && validos >= Math.ceil(filas.length * 0.5)) {
      series.push({
        id: `col_${i}`,
        nombre,
        color: PALETA[series.length % PALETA.length],
        valores: numeros.map((n) => (Number.isNaN(n) ? 0 : n))
      });
    }
  });

  if (!series.length) return null;

  const tituloEl = document.getElementById('rpt-titulo');
  const subtituloEl = document.getElementById('rpt-subtitulo');

  return {
    titulo: tituloEl ? limpiarTexto(tituloEl.textContent) : 'Reporte Rutas Venezuela',
    subtitulo: subtituloEl ? limpiarTexto(subtituloEl.textContent) : '',
    etiquetas,
    series
  };
}

function descargarCanvas(canvas, titulo, sufijo) {
  const enlace = document.createElement('a');
  enlace.download = nombreArchivoPng(titulo, sufijo);
  enlace.href = canvas.toDataURL('image/png', 1.0);
  document.body.appendChild(enlace);
  enlace.click();
  document.body.removeChild(enlace);
}

// Respaldo nativo en Canvas si el día de la defensa no hay conexión a internet
function dibujarGraficaLocal(canvas, datos, seriesActivas) {
  const ancho = 900;
  const alto = Math.max(440, datos.etiquetas.length * 38 + 150);
  canvas.width = ancho;
  canvas.height = alto;
  const ctx = canvas.getContext('2d');

  ctx.fillStyle = '#ffffff';
  ctx.fillRect(0, 0, ancho, alto);

  ctx.fillStyle = '#111827';
  ctx.font = 'bold 18px Segoe UI, Arial, sans-serif';
  ctx.fillText(`RutasVenezuela - ${datos.titulo}`, 24, 34);

  ctx.fillStyle = '#6b7280';
  ctx.font = '12px Segoe UI, Arial, sans-serif';
  ctx.fillText(datos.subtitulo, 24, 54);

  let lx = 24;
  seriesActivas.forEach((s) => {
    ctx.fillStyle = s.color;
    ctx.fillRect(lx, 68, 12, 12);
    ctx.fillStyle = '#374151';
    ctx.font = '12px Segoe UI, Arial, sans-serif';
    ctx.fillText(s.nombre, lx + 16, 79);
    lx += ctx.measureText(s.nombre).width + 32;
  });

  const margenIzq = 230;
  const margenDer = 55;
  const margenSup = 104;
  const areaAncho = ancho - margenIzq - margenDer;

  let maxVal = 0;
  seriesActivas.forEach((s) => s.valores.forEach((v) => { if (v > maxVal) maxVal = v; }));
  if (maxVal === 0) maxVal = 1;

  const paso = Math.max(32, Math.floor((alto - margenSup - 30) / Math.max(datos.etiquetas.length, 1)));
  const altoBarra = Math.max(6, Math.floor((paso - 8) / Math.max(seriesActivas.length, 1)));

  datos.etiquetas.forEach((etiq, idx) => {
    const yBase = margenSup + idx * paso;
    ctx.fillStyle = '#1f2937';
    ctx.font = '12px Segoe UI, Arial, sans-serif';
    ctx.fillText(etiq.length > 30 ? `${etiq.slice(0, 29)}…` : etiq, 24, yBase + paso / 2);

    seriesActivas.forEach((s, sIdx) => {
      const val = s.valores[idx] || 0;
      const w = Math.max((val / maxVal) * areaAncho, 2);
      const y = yBase + sIdx * (altoBarra + 2);
      ctx.fillStyle = s.color;
      ctx.fillRect(margenIzq, y, w, altoBarra);
      ctx.fillStyle = '#374151';
      ctx.font = '11px Segoe UI, Arial, sans-serif';
      ctx.fillText(String(Number(val.toFixed(2))), margenIzq + w + 6, y + altoBarra - 1);
    });
  });
}

async function abrirModalGrafica() {
  const datos = extraerDatosDesdeTabla();
  if (!datos) {
    alert('No hay datos numéricos en la tabla actual para generar la gráfica.');
    return;
  }

  let ChartLib = null;
  try {
    const modulo = await import(URL_CHART);
    ChartLib = modulo.default || modulo.Chart;
  } catch (err) {
    console.warn('No se pudo cargar Chart.js; se usará el modo local.', err);
  }

  const anterior = document.getElementById('rv-modal-grafica');
  if (anterior) anterior.remove();

  const fondo = document.createElement('div');
  fondo.id = 'rv-modal-grafica';
  fondo.className = 'rv-modal-fondo';

  const opciones = [
    '<option value="todas">Todas las métricas</option>',
    ...datos.series.map((s) => `<option value="${s.id}">${s.nombre}</option>`)
  ].join('');

  fondo.innerHTML = `
    <div class="rv-modal-caja">
      <div class="rv-modal-cabecera">
        <h3>Gráfica: ${datos.titulo}</h3>
        <button type="button" id="rv-cerrar-modal" class="rv-modal-cerrar" title="Cerrar">&times;</button>
      </div>
      <div class="rv-modal-controles">
        <label>Métrica <select id="rv-sel-metrica">${opciones}</select></label>
        ${ChartLib ? '<label>Orientación <select id="rv-sel-eje"><option value="x">Barras verticales</option><option value="y">Barras horizontales</option></select></label>' : ''}
        <button type="button" id="rv-btn-png" class="btn btn-primario">Descargar PNG</button>
      </div>
      <div class="rv-canvas-wrap" id="rv-canvas-wrap">
        <canvas id="rv-canvas-grafica"></canvas>
      </div>
    </div>
  `;

  document.body.appendChild(fondo);

  const canvas = document.getElementById('rv-canvas-grafica');
  const wrap = document.getElementById('rv-canvas-wrap');
  const selMetrica = document.getElementById('rv-sel-metrica');
  const selEje = document.getElementById('rv-sel-eje');

  const fondoBlancoPlugin = {
    id: 'fondoBlancoRV',
    beforeDraw(chart) {
      const { ctx } = chart;
      ctx.save();
      ctx.globalCompositeOperation = 'destination-over';
      ctx.fillStyle = '#ffffff';
      ctx.fillRect(0, 0, chart.width, chart.height);
      ctx.restore();
    }
  };

  function renderizar() {
    const idSel = selMetrica.value;
    const eje = selEje ? selEje.value : 'y';
    const seriesActivas = idSel === 'todas'
      ? datos.series
      : datos.series.filter((s) => s.id === idSel);

    if (instanciaGrafica) {
      instanciaGrafica.destroy();
      instanciaGrafica = null;
    }

    if (!ChartLib) {
      dibujarGraficaLocal(canvas, datos, seriesActivas);
      return;
    }

    wrap.style.height = `${eje === 'y' ? Math.max(420, datos.etiquetas.length * 44 + 120) : 440}px`;

    instanciaGrafica = new ChartLib(canvas.getContext('2d'), {
      type: 'bar',
      data: {
        labels: datos.etiquetas,
        datasets: seriesActivas.map((s) => ({
          label: s.nombre,
          data: s.valores,
          backgroundColor: s.color,
          borderRadius: 4
        }))
      },
      options: {
        responsive: true,
        maintainAspectRatio: false,
        animation: false,
        indexAxis: eje,
        plugins: {
          legend: { position: 'top' },
          title: {
            display: true,
            text: datos.titulo,
            font: { size: 16, weight: 'bold' },
            padding: { top: 6, bottom: 4 }
          },
          subtitle: {
            display: Boolean(datos.subtitulo),
            text: datos.subtitulo,
            font: { size: 11 },
            color: '#6b7280',
            padding: { bottom: 14 }
          }
        },
        scales: {
          x: { beginAtZero: true },
          y: { beginAtZero: true }
        }
      },
      plugins: [fondoBlancoPlugin]
    });
  }

  function cerrar() {
    if (instanciaGrafica) {
      instanciaGrafica.destroy();
      instanciaGrafica = null;
    }
    fondo.remove();
  }

  selMetrica.addEventListener('change', renderizar);
  if (selEje) selEje.addEventListener('change', renderizar);
  document.getElementById('rv-btn-png').addEventListener('click', () => {
    const sufijo = selMetrica.value === 'todas' ? '' : selMetrica.value;
    descargarCanvas(canvas, datos.titulo, sufijo);
  });
  document.getElementById('rv-cerrar-modal').addEventListener('click', cerrar);
  fondo.addEventListener('click', (e) => {
    if (e.target === fondo) cerrar();
  });

  renderizar();

  // Descarga automática apenas se dibuja la gráfica
  requestAnimationFrame(() => descargarCanvas(canvas, datos.titulo, ''));
}

function conectarBotonGrafica() {
  inyectarEstilos();
  const btnExcel = document.getElementById('rpt-excel');
  if (!btnExcel || !btnExcel.parentElement) return;

  let btnGrafica = document.getElementById('rpt-grafica-b2');
  if (!btnGrafica) {
    btnGrafica = document.createElement('button');
    btnGrafica.id = 'rpt-grafica-b2';
    btnGrafica.type = 'button';
    btnGrafica.className = 'btn';
    btnGrafica.textContent = 'Descargar Gráfica';
    btnGrafica.addEventListener('click', abrirModalGrafica);
    btnExcel.insertAdjacentElement('afterend', btnGrafica);
  }

  // Mantiene el botón deshabilitado cuando no hay filas en el reporte
  if (btnGrafica.disabled !== btnExcel.disabled) {
    btnGrafica.disabled = btnExcel.disabled;
  }
}

const observador = new MutationObserver(() => conectarBotonGrafica());
observador.observe(document.documentElement, {
  childList: true,
  subtree: true,
  attributes: true,
  attributeFilter: ['disabled']
});

if (document.readyState === 'loading') {
  document.addEventListener('DOMContentLoaded', conectarBotonGrafica);
} else {
  conectarBotonGrafica();
}
