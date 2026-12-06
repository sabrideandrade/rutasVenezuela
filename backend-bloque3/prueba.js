// Prueba rapida del backend del bloque 3 contra Supabase.
// Uso: crear el archivo .env (ver .env.example), luego:
//   npm install
//   node prueba.js
import { listarVias, consultarVia } from './vias.js';
import { listarParadas, paradasCercanas, paradasPorRuta } from './paradas.js';
import { listarIncidencias } from './incidencias.js';
import { reporteIncidenciasPorVia, reporteParadasPorModalidad } from './reportes.js';

function mostrar(titulo, resultado) {
  console.log(`\n=== ${titulo} ===`);
  if (!resultado.ok) {
    console.log('ERROR:', resultado.mensaje);
    return;
  }
  if (resultado.paginacion) console.log('Paginacion:', resultado.paginacion);
  console.dir(resultado.datos, { depth: 3 });
}

mostrar('Vias (pagina 1, ordenadas por incidencias activas)',
  await listarVias({ orden: 'incidenciasActivas', direccion: 'desc', limite: 5 }));

mostrar('Ficha de la via V-CCS-002', await consultarVia('V-CCS-002'));

mostrar('Paradas de metro (pagina 1)',
  await listarParadas({ modalidad: 'metro', limite: 5 }));

mostrar('Paradas cercanas a la Plaza Bolivar de Caracas (900 m)',
  await paradasCercanas({ latitud: 10.506098, longitud: -66.914602, elevacion: 900, radio: 900 }));

mostrar('Consulta 6: paradas de una ruta',
  await paradasPorRuta('Distrito Capital', 'Libertador', 'Ruta del Casco Histórico'));

mostrar('Incidencias confirmadas (vista publica)',
  await listarIncidencias({ estadoConfirmacion: 'confirmado', limite: 5 }));

mostrar('Reporte: incidencias por via', await reporteIncidenciasPorVia());

mostrar('Reporte: paradas por modalidad', await reporteParadasPorModalidad());
