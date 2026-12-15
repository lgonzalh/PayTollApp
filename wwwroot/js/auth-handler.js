// auth-handler.js — Sesión y navegación (login / logout / verificación de entrada)
// Funciona en TODAS las páginas: arma el botón del navbar, el modal de login y
// las guardas de entrada/salida de forma consistente.
(function () {
    'use strict';

    var SESSION_KEY = 'loggedInUser';
    var TOKEN_KEY = 'authToken';

    function getUser() {
        try {
            return JSON.parse(localStorage.getItem(SESSION_KEY) || 'null');
        } catch (e) {
            return null;
        }
    }

    function isLoggedIn() {
        var u = getUser();
        return !!(u && (u.id || u.Id));
    }

    function clearSession() {
        localStorage.removeItem(SESSION_KEY);
        localStorage.removeItem(TOKEN_KEY);
    }

    // Busca (o crea) el <li> del navbar donde va el control de sesión.
    function authArea() {
        var nav = document.querySelector('.navbar-nav');
        if (!nav) return null;

        var li = document.getElementById('authArea') ||
                 document.querySelector('.navbar-nav .nav-item.ms-3');
        if (li) {
            li.id = 'authArea';
            return li;
        }

        li = document.createElement('li');
        li.id = 'authArea';
        li.className = 'nav-item ms-3';
        nav.appendChild(li);
        return li;
    }

    // Crea el modal de login en páginas que no lo traen (about, contact, register…).
    function ensureLoginModal() {
        if (document.getElementById('loginModal')) return;
        if (!document.body) return;
        var html =
            '<div class="modal fade" id="loginModal" tabindex="-1" aria-labelledby="loginModalLabel" aria-hidden="true">' +
            '  <div class="modal-dialog modal-dialog-centered">' +
            '    <div class="modal-content" style="background: rgba(44,62,80,0.95); color:#fff; border:none; border-radius:10px;">' +
            '      <div class="modal-header border-0">' +
            '        <h5 class="modal-title" id="loginModalLabel">Iniciar Sesión</h5>' +
            '        <button type="button" class="btn-close btn-close-white" data-bs-dismiss="modal" aria-label="Cerrar"></button>' +
            '      </div>' +
            '      <form id="loginForm">' +
            '        <div class="modal-body">' +
            '          <div class="mb-3">' +
            '            <label for="correo_electronico" class="form-label text-white">Correo Electrónico</label>' +
            '            <input type="email" class="form-control" id="correo_electronico" required>' +
            '          </div>' +
            '          <div class="mb-3">' +
            '            <label for="contrasena" class="form-label text-white">Contraseña</label>' +
            '            <input type="password" class="form-control" id="contrasena" required>' +
            '          </div>' +
            '          <div class="d-grid">' +
            '            <button type="submit" class="btn btn-primary">Inicia Sesión</button>' +
            '          </div>' +
            '        </div>' +
            '      </form>' +
            '      <div class="modal-footer border-0">' +
            '        <p class="text-white-50 small mb-0">¿No tienes cuenta? <a href="register.html" class="text-white">Regístrate aquí</a></p>' +
            '      </div>' +
            '    </div>' +
            '  </div>' +
            '</div>';
        document.body.insertAdjacentHTML('beforeend', html);
    }

    function showLoginModal() {
        ensureLoginModal();
        var el = document.getElementById('loginModal');
        if (el && window.bootstrap && window.bootstrap.Modal) {
            var m = window.bootstrap.Modal.getInstance(el);
            if (!m) m = new window.bootstrap.Modal(el);
            m.show();
        }
    }

    function hideLoginModal() {
        var el = document.getElementById('loginModal');
        if (el && window.bootstrap && window.bootstrap.Modal) {
            var m = window.bootstrap.Modal.getInstance(el);
            if (m) m.hide();
        }
    }

    function logout() {
        clearSession();
        window.location.href = 'index.html';
    }

    function renderNav() {
        var area = authArea();
        if (!area) return;

        var user = getUser();
        var greeting = document.getElementById('userGreeting');
        var onServices = /services\.html/i.test(window.location.pathname);

        if (isLoggedIn()) {
            if (greeting) greeting.textContent = '¡Hola de nuevo ' + (user.nombre || user.Nombre || '') + '!';

            var irServicios = onServices
                ? ''
                : '<a class="btn btn-outline-light rounded-pill px-4 me-2" href="services.html">Ir a Servicios</a>';

            area.innerHTML = irServicios +
                '<button type="button" class="btn btn-outline-danger rounded-pill px-4" id="btnLogout">Cerrar Sesión</button>';

            var out = document.getElementById('btnLogout');
            if (out) out.addEventListener('click', logout);
        } else {
            if (greeting) greeting.textContent = '';

            area.innerHTML =
                '<button type="button" class="btn btn-outline-light rounded-pill px-4" id="btnLogin">Acceder</button>';

            var into = document.getElementById('btnLogin');
            if (into) into.addEventListener('click', showLoginModal);
        }
    }

    async function handleLogin(event) {
        event.preventDefault();

        var emailEl = document.getElementById('correo_electronico');
        var passEl = document.getElementById('contrasena');
        var email = emailEl ? emailEl.value : '';
        var password = passEl ? passEl.value : '';

        try {
            var response = await window.ptApi.login(email, password);
            var user = response && response.usuario;
            if (user) {
                localStorage.setItem(SESSION_KEY, JSON.stringify(user));
            }

            hideLoginModal();

            // Verificación de entrada: al iniciar sesión se entra a la app.
            window.location.href = 'services.html';
        } catch (error) {
            console.error('Error detallado:', error);
            alert('Error en el inicio de sesión: ' + error.message);
        }
    }

    function init() {
        // Verificación de entrada: páginas internas exigen sesión.
        var needsAuth = document.body && document.body.getAttribute('data-requires-auth') === 'true';
        if (needsAuth && !isLoggedIn()) {
            window.location.replace('index.html');
            return;
        }

        renderNav();

        // Delegado: sirve para el modal existente y para el creado dinámicamente.
        document.addEventListener('submit', function (e) {
            if (e.target && e.target.id === 'loginForm') handleLogin(e);
        });
    }

    if (document.readyState === 'loading') {
        document.addEventListener('DOMContentLoaded', init);
    } else {
        init();
    }
})();
