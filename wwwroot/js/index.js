// index.js

var myCarousel = document.querySelector('#imageCarousel');
var carousel = new bootstrap.Carousel(myCarousel, {interval: 3000, ride: 'carousel'});

document.addEventListener('DOMContentLoaded', function() {
    const loginForm = document.getElementById('loginForm');
    const passwordInput = document.getElementById('contrasena');
    const correoInput = document.getElementById('correo_electronico');

    // Verificar que los elementos existen
    if (loginForm && passwordInput && correoInput) {
        // Manejo del formulario de inicio de sesión
        loginForm.addEventListener('submit', function(e) {
            e.preventDefault();

            const correoElectronico = correoInput.value;
            const contrasena = passwordInput.value;

            const data = {
                CorreoElectronico: correoElectronico,
                Contrasena: contrasena
            };

            console.log('Datos enviados al backend:', data);

            window.ptApi.login(correoElectronico, contrasena)
            .then(result => {
                console.log('Inicio de sesión exitoso:', result);
                const loggedInUser = result && result.usuario;
                if (loggedInUser) {
                    localStorage.setItem('loggedInUser', JSON.stringify(loggedInUser));
                }
                alert('Inicio de sesión exitoso.');
                window.location.href = 'services.html';
            })
            .catch(error => {
                console.error('Error:', error);
                alert('Error en el inicio de sesión: ' + error.message);
            });
        });
    } else {
        console.error('Error: Elementos del DOM no encontrados.');
    }
});

