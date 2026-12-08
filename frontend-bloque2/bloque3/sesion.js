import * as api from './apiBloque3.js';
import { esc, mostrarMensaje } from '../bloque1/utilidades.js';

// usuario con el que se trabaja en las pantallas del bloque 3.
// El rol se toma del selector de la pagina principal y aqui se elige
// un usuario real de ese rol, porque las funciones de la base reciben
// p_id_usuario y validan con el su tipo (visitante, institucion, ...)

const sesion = { rol: 'visitante', idUsuario: null };
const avisos = [];

const textosRol = {
  visitante: 'Rol visitante: consulta vías y paradas, y reporta incidencias (quedan preliminares hasta que una institución las confirme).',
  guia: 'Rol guía: consulta vías y paradas, y reporta incidencias (quedan preliminares hasta que una institución las confirme).',
  comercio: 'Rol comercio: consulta vías, paradas e incidencias confirmadas.',
  institucion: 'Rol institución: registra y modifica vías y paradas; reporta, confirma, prorroga y cierra incidencias.',
  administrador: 'Rol administrador: gestiona vías y paradas (incluido eliminarlas) y puede retirar incidencias.'
};

export function rolActual() {
  return sesion.rol;
}

export function usuarioActual() {
  return sesion.idUsuario;
}

export function puede(accion) {
  const r = sesion.rol;
  const permisos = {
    gestionar: r === 'institucion' || r === 'administrador',
    eliminar: r === 'administrador',
    reportar: r === 'visitante' || r === 'guia' || r === 'institucion',
    institucion: r === 'institucion'
  };
  return Boolean(permisos[accion]);
}

// cada pantalla se registra para volver a cargar cuando cambia el usuario
export function alCambiarUsuario(fn) {
  avisos.push(fn);
}

function aplicarClases() {
  document.body.classList.toggle('b3-gestiona', puede('gestionar'));
  document.body.classList.toggle('b3-elimina', puede('eliminar'));
  document.body.classList.toggle('b3-reporta', puede('reportar'));
  document.body.classList.toggle('b3-institucion', puede('institucion'));
  document.querySelectorAll('.nota-rol-b3').forEach(function (n) { n.textContent = textosRol[sesion.rol] || ''; });
}

async function cargarUsuarios() {
  const selects = document.querySelectorAll('.b3-usuario');
  const res = await api.usuariosPorTipo(sesion.rol);
  if (!res.ok) {
    mostrarMensaje('No se pudieron cargar los usuarios: ' + res.mensaje, 'err');
    sesion.idUsuario = null;
  } else {
    const lista = res.datos || [];
    const html = lista.length
      ? lista.map(function (u) {
        return '<option value="' + u.idUsuario + '">' + esc(u.descripcion) + ' (id ' + u.idUsuario + ')</option>';
      }).join('')
      : '<option value="">No hay usuarios con este rol</option>';
    selects.forEach(function (s) { s.innerHTML = html; });
    sesion.idUsuario = lista.length ? Number(lista[0].idUsuario) : null;
  }
  avisar();
}

function avisar() {
  document.querySelectorAll('.b3-usuario').forEach(function (s) { s.value = sesion.idUsuario === null ? '' : String(sesion.idUsuario); });
  avisos.forEach(function (fn) { fn(); });
}

export function iniciarSesion() {
  const selector = document.getElementById('selector-rol');
  if (selector) {
    sesion.rol = selector.value || 'visitante';
    selector.addEventListener('change', function () {
      sesion.rol = selector.value;
      aplicarClases();
      cargarUsuarios();
    });
  }

  document.querySelectorAll('.b3-usuario').forEach(function (s) {
    s.addEventListener('change', function () {
      sesion.idUsuario = s.value ? Number(s.value) : null;
      avisar();
    });
  });

  aplicarClases();
  return cargarUsuarios();
}
