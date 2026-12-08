import { buscarRutas } from './busquedaRutas.js';
import { obtenerRankingRutas } from './reportes.js';
import { consultarExperienciasVigentes } from './experiencias.js';

console.log('--- Probando conexion con Supabase ---');

// 1. Probar busqueda de rutas
const rutas = await buscarRutas();
console.log('1. Busqueda de rutas:', rutas);

// 2. Probar ranking de rutas (REP04)
const ranking = await obtenerRankingRutas();
console.log('2. Ranking de rutas:', ranking);

// 3. Probar consulta de experiencias vigentes
const experiencias = await consultarExperienciasVigentes();
console.log('3. Experiencias vigentes:', experiencias);