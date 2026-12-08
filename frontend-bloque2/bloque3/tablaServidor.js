import { esc } from '../bloque1/utilidades.js';

// tabla con buscador, orden por columna y paginado hechos en la base de datos:
// cada cambio vuelve a llamar a la funcion fn_listar_* con el texto, la columna,
// la direccion, el tamano de pagina y la pagina, y la base devuelve solo esas filas
// junto con el total de registros (columna totalRegistros)

export function crearTablaServidor(cfg) {
  const estado = {
    texto: '',
    orden: cfg.ordenInicial || cfg.columnas[0].clave,
    direccion: cfg.direccionInicial || 'asc',
    pagina: 1,
    tamano: cfg.tamano || 10,
    total: 0,
    filas: []
  };

  const raiz = cfg.contenedor;
  const columnas = cfg.columnas;
  const acciones = cfg.acciones || [];
  const totalColumnas = columnas.length + (acciones.length ? 1 : 0);
  let temporizador = null;
  let pedido = 0;

  raiz.innerHTML = '<div class="barra-tabla">'
    + '<input type="search" class="tb-buscar" placeholder="' + esc(cfg.placeholder || 'Buscar...') + '" aria-label="Buscar">'
    + '<div class="tb-extra"></div>'
    + '</div>'
    + '<div class="tabla-wrap"><table><thead><tr>'
    + columnas.map(function (c) {
      return c.ordenable === false
        ? '<th>' + esc(c.titulo) + '</th>'
        : '<th class="ordenable" data-col="' + esc(c.clave) + '" data-titulo="' + esc(c.titulo) + '">' + esc(c.titulo) + '</th>';
    }).join('')
    + (acciones.length ? '<th>Acciones</th>' : '')
    + '</tr></thead><tbody></tbody></table></div>'
    + '<div class="paginado"><span class="tb-info"></span>'
    + '<div style="display:flex; gap:8px; align-items:center;">'
    + '<span>Filas:</span>'
    + '<select class="tb-tam" aria-label="Filas por página" style="width:auto; padding:4px 8px;">'
    + '<option value="5">5</option><option value="10">10</option><option value="20">20</option></select>'
    + '<button type="button" class="btn btn-pequeno tb-ant">Anterior</button>'
    + '<button type="button" class="btn btn-pequeno tb-sig">Siguiente</button>'
    + '</div></div>';

  const cuerpo = raiz.querySelector('tbody');
  const selectTamano = raiz.querySelector('.tb-tam');
  selectTamano.value = String(estado.tamano);

  function celda(c, fila) {
    if (c.html) return c.html(fila);
    return esc(c.valor ? c.valor(fila) : fila[c.clave]);
  }

  function dibujar() {
    if (estado.filas.length === 0) {
      cuerpo.innerHTML = '<tr><td colspan="' + totalColumnas + '" class="texto-suave">' + esc(cfg.vacio || 'No hay registros.') + '</td></tr>';
    } else {
      cuerpo.innerHTML = estado.filas.map(function (fila, k) {
        const botones = acciones.filter(function (a) { return !a.mostrar || a.mostrar(fila); });
        return '<tr>'
          + columnas.map(function (c) { return '<td>' + celda(c, fila) + '</td>'; }).join('')
          + (acciones.length
            ? '<td>' + botones.map(function (a) {
              return '<button class="btn btn-pequeno ' + esc(a.clase || '') + '" type="button" data-accion="' + esc(a.accion) + '" data-k="' + k + '">' + esc(a.texto) + '</button>';
            }).join(' ') + '</td>'
            : '')
          + '</tr>';
      }).join('');
    }

    raiz.querySelectorAll('th.ordenable').forEach(function (th) {
      let flecha = ' ⇅';
      if (estado.orden === th.dataset.col) flecha = estado.direccion === 'asc' ? ' ▲' : ' ▼';
      th.textContent = th.dataset.titulo + flecha;
    });

    const paginas = Math.max(1, Math.ceil(estado.total / estado.tamano));
    const desde = estado.total ? (estado.pagina - 1) * estado.tamano + 1 : 0;
    const hasta = Math.min(estado.pagina * estado.tamano, estado.total);
    raiz.querySelector('.tb-info').textContent = 'Mostrando ' + desde + ' a ' + hasta + ' de ' + estado.total
      + ' · Página ' + estado.pagina + ' de ' + paginas;
    raiz.querySelector('.tb-ant').disabled = estado.pagina <= 1;
    raiz.querySelector('.tb-sig').disabled = estado.pagina >= paginas;
  }

  async function cargar() {
    const numero = ++pedido;
    const res = await cfg.cargar({
      busqueda: estado.texto || null,
      orden: estado.orden,
      direccion: estado.direccion,
      limite: estado.tamano,
      pagina: estado.pagina
    });
    if (numero !== pedido) return; // llego una respuesta vieja
    if (!res.ok) {
      estado.filas = [];
      estado.total = 0;
      dibujar();
      if (cfg.alError) cfg.alError(res.mensaje);
      return;
    }
    estado.filas = res.datos || [];
    estado.total = estado.filas.length ? Number(estado.filas[0].totalRegistros) : 0;
    // si se borro la ultima fila de una pagina, se regresa a la anterior
    if (estado.filas.length === 0 && estado.pagina > 1) {
      estado.pagina--;
      return cargar();
    }
    dibujar();
  }

  raiz.addEventListener('click', function (e) {
    const th = e.target.closest('th.ordenable');
    if (th) {
      if (estado.orden === th.dataset.col) {
        estado.direccion = estado.direccion === 'asc' ? 'desc' : 'asc';
      } else {
        estado.orden = th.dataset.col;
        estado.direccion = 'asc';
      }
      estado.pagina = 1;
      cargar();
      return;
    }
    const boton = e.target.closest('button');
    if (!boton) return;
    if (boton.classList.contains('tb-ant') && estado.pagina > 1) {
      estado.pagina--;
      cargar();
    } else if (boton.classList.contains('tb-sig')) {
      estado.pagina++;
      cargar();
    } else if (boton.dataset.accion && cfg.alAccion) {
      cfg.alAccion(boton.dataset.accion, estado.filas[Number(boton.dataset.k)]);
    }
  });

  // se espera un momento despues de escribir para no llamar a la base en cada tecla
  raiz.querySelector('.tb-buscar').addEventListener('input', function (e) {
    clearTimeout(temporizador);
    temporizador = setTimeout(function () {
      estado.texto = e.target.value.trim();
      estado.pagina = 1;
      cargar();
    }, 300);
  });

  selectTamano.addEventListener('change', function () {
    estado.tamano = Number(selectTamano.value);
    estado.pagina = 1;
    cargar();
  });

  dibujar();

  return {
    extra: raiz.querySelector('.tb-extra'),
    recargar: cargar,
    desdeInicio: function () {
      estado.pagina = 1;
      return cargar();
    }
  };
}
