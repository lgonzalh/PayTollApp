// pt-api.js — Capa de datos directa a Supabase (reemplaza al backend .NET).
// Todas las operaciones llaman a funciones SQL (RPC) del esquema public.
(function () {

    function client() {
        if (!window.pt || !window.pt.client) {
            throw new Error('Supabase no está configurado. Revisa js/config.js.');
        }
        return window.pt.client;
    }

    async function rpc(fn, args) {
        var res = await client().rpc(fn, args || {});
        if (res.error) {
            throw new Error(res.error.message || 'Error al ejecutar la operación.');
        }
        return res.data;
    }

    window.ptApi = {
        // Autenticación
        login: function (correoElectronico, contrasena) {
            return rpc('pt_login', { p_correo: correoElectronico, p_contrasena: contrasena });
        },
        registrarUsuario: function (d) {
            return rpc('pt_registrar_usuario', {
                p_cedula: d.cedula,
                p_nombre: d.nombre,
                p_correo: d.correoElectronico,
                p_contrasena: d.contrasena
            });
        },
        perfil: function (cedula) {
            return rpc('pt_perfil', { p_cedula: cedula });
        },

        // Vehículos
        vehiculos: function (cedula) {
            return rpc('pt_vehiculos', { p_cedula: cedula });
        },
        registrarVehiculo: function (d) {
            return rpc('pt_registrar_vehiculo', {
                p_cedula: d.cedula,
                p_placa: d.placa,
                p_categoria: d.categoriaVehiculo
            });
        },

        // Recargas / extracto
        recargar: function (d) {
            return rpc('pt_recargar', {
                p_cedula: d.cedula,
                p_monto: d.monto,
                p_metodo: d.metodoPago
            });
        },
        extracto: function (cedula) {
            return rpc('pt_extracto', { p_cedula: cedula });
        },

        // Solicitudes / contacto
        crearSolicitud: function (d) {
            return rpc('pt_crear_solicitud', {
                p_cedula: d.cedula,
                p_tipo: d.tipoSolicitud,
                p_descripcion: d.descripcion
            });
        },
        enviarContacto: function (d) {
            return rpc('pt_enviar_contacto', {
                p_id_usuario: d.idUsuario,
                p_nombre: d.nombre,
                p_correo: d.correo,
                p_mensaje: d.mensaje
            });
        },

        // Editor SQL (diagnóstico)
        ejecutarSql: function (query) {
            return rpc('pt_ejecutar_sql', { p_query: query });
        }
    };
})();
