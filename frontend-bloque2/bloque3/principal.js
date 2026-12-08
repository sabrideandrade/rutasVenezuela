// Punto de entrada del bloque 3 (transporte, vias e incidencias).
// Agrega las pantallas del bloque a la pagina principal sin tocar los archivos de los otros bloques:
// carga los estilos, coloca el menu y las secciones de bloque3.html y arranca cada pantalla.

const carpeta = new URL('./', import.meta.url);

const pantallas = ['vista-reportes-transporte'];

function agregarEstilos() {
  const enlace = document.createElement('link');
  enlace.rel = 'stylesheet';
  enlace.href = new URL('bloque3.css', carpeta).href;
  document.head.appendChild(enlace);
}

async function colocarPantallas() {
  const res = await fetch(new URL('bloque3.html', carpeta));
  if (!res.ok) {
    throw new Error('No se pudo leer bloque3.html (' + res.status + ')');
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

// muestra una pantalla del bloque 3 y apaga las demas (las de los otros bloques tambien usan la clase vista)
function mostrarVista(id, alEntrar) {
  document.querySelectorAll('.vista').forEach(function (v) {
    v.classList.toggle('activa', v.id === id);
  });
  document.querySelectorAll('.menu button').forEach(function (b) {
    b.classList.toggle('activo', b.dataset.vista === id);
  });
  if (alEntrar[id]) alEntrar[id]();
}

async function iniciar() {
  agregarEstilos();
  await colocarPantallas();

  const reportes = await import('./reportes.js');
  reportes.iniciarReportes();

  // al entrar a cada pantalla se vuelven a pedir los datos, por si cambiaron
  const alEntrar = {
    'vista-reportes-transporte': reportes.cargarReportes
  };

  pantallas.forEach(function (id) {
    const boton = document.querySelector('.menu button[data-vista="' + id + '"]');
    boton.addEventListener('click', function () { mostrarVista(id, alEntrar); });
  });
}

iniciar().catch(function (error) {
  console.error(error);
  const caja = document.getElementById('alerta-global');
  if (caja) {
    caja.textContent = 'No se pudo cargar el bloque 3: ' + error.message;
    caja.className = 'alerta alerta-err';
    caja.style.display = 'block';
  }
});
