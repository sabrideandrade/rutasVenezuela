import { esc } from './utilidades.js';

// tabla con buscador, orden por columna y paginado
// los datos se cargan completos y el filtrado se hace en el navegador

function comparar(a, b) {
  const x = a === null || a === undefined ? '' : a;
  const y = b === null || b === undefined ? '' : b;
  if (typeof x === 'number' && typeof y === 'number') return x - y;
  return String(x).localeCompare(String(y), 'es', { numeric: true });
}

export function crearTabla(cfg) {
  const estado = {
    datos: [],
    texto: '',
    filtro: null,
    orden: cfg.ordenInicial || cfg.columnas[0].clave,
    dir: 1,
    pagina: 1,
    tamano: cfg.tamano || 10
  };

  const raiz = cfg.contenedor;
  const columnas = cfg.columnas;
  const acciones = cfg.acciones || [];
  const totalColumnas = columnas.length + (acciones.length ? 1 : 0);

  raiz.innerHTML = '<div class="barra-tabla">'
    + '<input type="search" class="tb-buscar" placeholder="' + esc(cfg.placeholder || 'Buscar...') + '" aria-label="Buscar">'
    + '<div class="tb-extra"></div>'
    + '</div>'
    + '<div class="tabla-wrap"><table><thead><tr>'
    + columnas.map(function (c) {
      return '<th class="ordenable" data-col="' + esc(c.clave) + '" data-titulo="' + esc(c.titulo) + '">' + esc(c.titulo) + '</th>';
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

  function textoDe(columna, fila) {
    return columna.valor ? columna.valor(fila) : fila[columna.clave];
  }

  function textoBusqueda(fila) {
    if (cfg.textoBusqueda) return cfg.textoBusqueda(fila);
    return columnas.map(function (c) { return textoDe(c, fila); }).join(' ');
  }

  function filtrados() {
    const t = estado.texto.toLowerCase();
    const lista = estado.datos.filter(function (f) {
      if (estado.filtro && !estado.filtro(f)) return false;
      return !t || String(textoBusqueda(f)).toLowerCase().indexOf(t) >= 0;
    });
    const col = columnas.find(function (c) { return c.clave === estado.orden; });
    lista.sort(function (a, b) {
      const x = col.ordenar ? col.ordenar(a) : a[col.clave];
      const y = col.ordenar ? col.ordenar(b) : b[col.clave];
      return estado.dir * comparar(x, y);
    });
    return lista;
  }

  function celda(columna, fila) {
    return columna.html ? columna.html(fila) : esc(textoDe(columna, fila));
  }

  function dibujar() {
    const lista = filtrados();
    const paginas = Math.max(1, Math.ceil(lista.length / estado.tamano));
    if (estado.pagina > paginas) estado.pagina = paginas;
    const visibles = lista.slice((estado.pagina - 1) * estado.tamano, estado.pagina * estado.tamano);

    if (visibles.length === 0) {
      cuerpo.innerHTML = '<tr><td colspan="' + totalColumnas + '" class="texto-suave">' + esc(cfg.vacio || 'No hay registros.') + '</td></tr>';
    } else {
      cuerpo.innerHTML = visibles.map(function (fila) {
        const k = estado.datos.indexOf(fila);
        return '<tr>'
          + columnas.map(function (c) { return '<td>' + celda(c, fila) + '</td>'; }).join('')
          + (acciones.length
            ? '<td>' + acciones.map(function (a) {
              return '<button class="btn btn-pequeno ' + esc(a.clase || '') + '" type="button" data-accion="' + esc(a.accion) + '" data-k="' + k + '">' + esc(a.texto) + '</button>';
            }).join(' ') + '</td>'
            : '')
          + '</tr>';
      }).join('');
    }

    raiz.querySelectorAll('th.ordenable').forEach(function (th) {
      let flecha = ' ⇅';
      if (estado.orden === th.dataset.col) flecha = estado.dir > 0 ? ' ▲' : ' ▼';
      th.textContent = th.dataset.titulo + flecha;
    });

    const desde = lista.length ? (estado.pagina - 1) * estado.tamano + 1 : 0;
    const hasta = Math.min(estado.pagina * estado.tamano, lista.length);
    raiz.querySelector('.tb-info').textContent = 'Mostrando ' + desde + ' a ' + hasta + ' de ' + lista.length
      + ' · Página ' + estado.pagina + ' de ' + paginas;
    raiz.querySelector('.tb-ant').disabled = estado.pagina <= 1;
    raiz.querySelector('.tb-sig').disabled = estado.pagina >= paginas;
  }

  raiz.addEventListener('click', function (e) {
    const th = e.target.closest('th.ordenable');
    if (th) {
      if (estado.orden === th.dataset.col) {
        estado.dir = -estado.dir;
      } else {
        estado.orden = th.dataset.col;
        estado.dir = 1;
      }
      estado.pagina = 1;
      dibujar();
      return;
    }
    const boton = e.target.closest('button');
    if (!boton) return;
    if (boton.classList.contains('tb-ant') && estado.pagina > 1) {
      estado.pagina--;
      dibujar();
    } else if (boton.classList.contains('tb-sig')) {
      estado.pagina++;
      dibujar();
    } else if (boton.dataset.accion && cfg.alAccion) {
      cfg.alAccion(boton.dataset.accion, estado.datos[Number(boton.dataset.k)]);
    }
  });

  raiz.querySelector('.tb-buscar').addEventListener('input', function (e) {
    estado.texto = e.target.value.trim();
    estado.pagina = 1;
    dibujar();
  });

  selectTamano.addEventListener('change', function () {
    estado.tamano = Number(selectTamano.value);
    estado.pagina = 1;
    dibujar();
  });

  dibujar();

  return {
    extra: raiz.querySelector('.tb-extra'),
    setDatos: function (filas) {
      estado.datos = filas;
      dibujar();
    },
    setFiltro: function (fn) {
      estado.filtro = fn;
    },
    refrescar: function () {
      estado.pagina = 1;
      dibujar();
    }
  };
}
