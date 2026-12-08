// Punto de entrada del bloque 1 (Iliany).
// Agrega las pantallas del bloque a la pagina principal sin tocar los archivos del bloque 2:
// carga los estilos, coloca el menu y las secciones de bloque1.html y arranca cada pantalla.
// Tambien arranca la pestana Reportes (reportes.js).

const carpeta = new URL('./', import.meta.url);

const pantallas = ['vista-hitos', 'vista-zonas', 'vista-categorias', 'vista-actividades', 'vista-anclajes'];

function agregarEstilos() {
  const enlace = document.createElement('link');
  enlace.rel = 'stylesheet';
  enlace.href = new URL('bloque1.css', carpeta).href;
  document.head.appendChild(enlace);
}

async function colocarPantallas() {
  const res = await fetch(new URL('bloque1.html', carpeta));
  if (!res.ok) {
    throw new Error('No se pudo leer bloque1.html (' + res.status + ')');
  }
  const doc = new DOMParser().parseFromString(await res.text(), 'text/html');

  const destinos = {
    menu: document.querySelector('.menu'),
    main: document.querySelector('main'),
    body: document.body
  };

  doc.querySelectorAll('[data-destino]').forEach(function (bloque) {
    const destino = destinos[bloque.dataset.destino];
    Array.from(bloque.children).forEach(function (nodo) {
      destino.appendChild(nodo);
    });
  });
}

// muestra una pantalla del bloque 1 y apaga las demas (las del bloque 2 tambien usan la clase vista)
function mostrarVista(id, alEntrar) {
  document.querySelectorAll('.vista').forEach(function (v) {
    v.classList.toggle('activa', v.id === id);
  });
  document.querySelectorAll('.menu button').forEach(function (b) {
    b.classList.toggle('activo', b.dataset.vista === id);
  });
  if (alEntrar[id]) alEntrar[id]();
}

// cuando esta abierta una pantalla del bloque 1 se oculta el aviso general de rol
function vigilarPantallaActiva() {
  const secciones = pantallas.map(function (id) { return document.getElementById(id); });
  const actualizar = function () {
    const alguna = secciones.some(function (s) { return s.classList.contains('activa'); });
    document.body.classList.toggle('bloque1', alguna);
  };
  const observador = new MutationObserver(actualizar);
  secciones.forEach(function (s) {
    observador.observe(s, { attributes: true, attributeFilter: ['class'] });
  });
  actualizar();
}

async function iniciar() {
  agregarEstilos();
  await colocarPantallas();

  const zonas = await import('./zonas.js');
  const categorias = await import('./categorias.js');
  const actividades = await import('./actividades.js');
  const anclajes = await import('./anclajes.js');
  await import('./hitos.js');

  zonas.iniciarZonas();
  categorias.iniciarCategorias();
  actividades.iniciarActividades();
  anclajes.iniciarAnclajes();

  // al entrar a cada pantalla se vuelven a pedir los datos, por si otra los cambio
  const alEntrar = {
    'vista-zonas': zonas.cargarZonas,
    'vista-categorias': categorias.cargarCategorias,
    'vista-actividades': actividades.cargarActividades,
    'vista-anclajes': anclajes.cargarAnclajes
  };

  pantallas.forEach(function (id) {
    const boton = document.querySelector('.menu button[data-vista="' + id + '"]');
    boton.addEventListener('click', function () { mostrarVista(id, alEntrar); });
  });

  vigilarPantallaActiva();

  // los reportes van aparte: si fallan, las demas pantallas siguen funcionando
  try {
    const reportes = await import('./reportes.js');
    await reportes.iniciarReportes();
  } catch (error) {
    console.error('No se pudo iniciar la pestana Reportes', error);
  }
}

iniciar().catch(function (error) {
  console.error(error);
  const caja = document.getElementById('alerta-global');
  if (caja) {
    caja.textContent = 'No se pudo cargar el bloque 1: ' + error.message;
    caja.className = 'alerta alerta-err';
    caja.style.display = 'block';
  }
});
