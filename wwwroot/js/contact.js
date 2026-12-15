// contact.js - Popup de Contacto
$(document).ready(function () {
    // Cuando se envía el formulario
    $('form').submit(async function (event) {
        // Evitar el comportamiento de envío de formulario predeterminado
        event.preventDefault();
  
        // Obtener los valores del formulario
        var nombre = $('#nombre').val();
        var correo = $('#correo').val();
        var mensaje = $('#mensaje').val();
        const loggedInUser = JSON.parse(localStorage.getItem('loggedInUser') || 'null');

        if (!loggedInUser || !loggedInUser.id) {
            alert('Debes iniciar sesión para enviar un mensaje de contacto.');
            return;
        }
  
        // Construir el objeto de datos
        const data = {
            idContacto: 0,
            idUsuario: loggedInUser.id,
            nombre: nombre,
            correo: correo,
            mensaje: mensaje,
            fechaContacto: new Date().toISOString()
        };
  
        try {
            await window.ptApi.enviarContacto(data);
  
            // Mostrar el modal de confirmación existente
            var confirmacionMensaje = '¡Hola ' + nombre + '! Tu mensaje "' + mensaje + '" ha sido enviado correctamente a la dirección de correo ' + correo + '.';
            $('#mensajeConfirmacion').text(confirmacionMensaje);
            $('#confirmacionModal').modal('show');
  
            // Agregar evento para redirigir después de cerrar el modal
            $('#confirmacionModal').on('hidden.bs.modal', function () {
                alert('El usuario ha enviado el mensaje correctamente.');
                window.location.href = 'index.html';
            });
  
        } catch (error) {
            console.error('Error:', error);
            alert('Hubo un problema al enviar el mensaje. Por favor, inténtalo de nuevo.');
        }
    });
  });
