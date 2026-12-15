-- =====================================================================
-- PayTollCard - Acceso directo a Supabase (sin backend .NET)
-- Crea funciones en el esquema `public` (ya expuesto por PostgREST)
-- marcadas como SECURITY DEFINER, para que el frontend (rol `anon`)
-- pueda operar sin exponer los esquemas `servicio`/`usuario` ni
-- otorgar permisos sobre las tablas.
--
-- Idempotente: puedes ejecutarlo varias veces.
-- Pegar en: Supabase -> SQL Editor -> New query -> Run
-- =====================================================================

-- ---------------------------------------------------------------------
-- Utilidad: genera una tarjeta nueva (secuencia 450691 + 5 + 3 + 2)
-- Replica la lógica de Core/Services/TarjetaService.cs
-- ---------------------------------------------------------------------
create or replace function public.pt_crear_tarjeta(p_id_usuario int, p_id_vehiculo int)
returns json
language plpgsql
security definer
set search_path = public, servicio, usuario, pg_temp
as $$
declare
    v_last text;
    v5 int := 25630;
    v3 int := 29;
    v2 int := 78;
    v_num text;
    v_id int;
begin
    select tarjeta_numero into v_last
      from servicio.tarjetas
     order by id_tarjeta desc
     limit 1;

    if v_last is not null and length(v_last) >= 16 then
        v5 := substring(v_last from 7 for 5)::int + 2;
        v3 := substring(v_last from 12 for 3)::int + 3;
        v2 := substring(v_last from 15 for 2)::int;
    end if;

    if v5 >= 100000 then v5 := v5 % 100000; v3 := v3 + 1; end if;
    if v3 >= 1000  then v3 := v3 % 1000;   v2 := v2 + 1; end if;
    if v2 >= 100   then v2 := v2 % 100;    end if;

    v_num := '450691' || lpad(v5::text, 5, '0') || lpad(v3::text, 3, '0') || lpad(v2::text, 2, '0');

    insert into servicio.tarjetas (id_usuario, id_vehiculo, saldo, fecha_creacion, tarjeta_numero)
    values (p_id_usuario, p_id_vehiculo, 0, now(), v_num)
    returning id_tarjeta into v_id;

    return json_build_object('idTarjeta', v_id, 'numeroTarjeta', v_num);
end $$;

-- ---------------------------------------------------------------------
-- Login  (reemplaza POST /api/Usuarios/login)
-- ---------------------------------------------------------------------
create or replace function public.pt_login(p_correo text, p_contrasena text)
returns json
language plpgsql
security definer
set search_path = public, servicio, usuario, pg_temp
as $$
declare r record;
begin
    if p_correo is null or p_correo = '' or p_contrasena is null or p_contrasena = '' then
        raise exception 'Correo electrónico y contraseña son requeridos.';
    end if;

    select id_usuario, nombre, correo_electronico, cedula
      into r
      from usuario.usuarios
     where correo_electronico = p_correo
       and contrasena = p_contrasena
     limit 1;

    if r.id_usuario is null then
        raise exception 'Credenciales incorrectas.';
    end if;

    return json_build_object('usuario', json_build_object(
        'id', r.id_usuario,
        'nombre', r.nombre,
        'correoElectronico', r.correo_electronico,
        'cedula', r.cedula));
end $$;

-- ---------------------------------------------------------------------
-- Registro de usuario  (reemplaza POST /api/Usuarios/register)
-- ---------------------------------------------------------------------
create or replace function public.pt_registrar_usuario(p_cedula text, p_nombre text, p_correo text, p_contrasena text)
returns json
language plpgsql
security definer
set search_path = public, servicio, usuario, pg_temp
as $$
begin
    if p_cedula is null or btrim(p_cedula) = '' then
        raise exception 'La cédula es requerida.';
    end if;
    if exists (select 1 from usuario.usuarios where correo_electronico = p_correo) then
        raise exception 'El correo electrónico ya está registrado.';
    end if;
    if exists (select 1 from usuario.usuarios where cedula = p_cedula) then
        raise exception 'La cédula ya está registrada.';
    end if;

    insert into usuario.usuarios (cedula, nombre, correo_electronico, contrasena)
    values (p_cedula, p_nombre, p_correo, p_contrasena);

    return json_build_object('mensaje', 'Usuario registrado exitosamente.');
end $$;

-- ---------------------------------------------------------------------
-- Perfil  (reemplaza GET /api/Usuarios/perfil/{cedula})
-- ---------------------------------------------------------------------
create or replace function public.pt_perfil(p_cedula text)
returns json
language plpgsql
security definer
set search_path = public, servicio, usuario, pg_temp
as $$
declare r record;
begin
    select id_usuario, cedula, nombre, correo_electronico, fecha_creacion
      into r
      from usuario.usuarios
     where cedula = p_cedula
     limit 1;

    if r.id_usuario is null then
        raise exception 'Usuario no encontrado.';
    end if;

    return json_build_object(
        'id', r.id_usuario,
        'cedula', r.cedula,
        'nombre', r.nombre,
        'correoElectronico', r.correo_electronico,
        'fechaCreacion', r.fecha_creacion);
end $$;

-- ---------------------------------------------------------------------
-- Vehículos por cédula  (reemplaza GET /api/Vehiculos/getByCedula/{cedula})
-- ---------------------------------------------------------------------
create or replace function public.pt_vehiculos(p_cedula text)
returns json
language plpgsql
security definer
set search_path = public, servicio, usuario, pg_temp
as $$
declare v_id int; v_res json;
begin
    select id_usuario into v_id from usuario.usuarios where cedula = p_cedula;
    if v_id is null then
        raise exception 'Usuario no encontrado.';
    end if;

    select coalesce(json_agg(json_build_object(
                'id', v.id_vehiculo,
                'placa', v.placa,
                'categoriaVehiculo', v.categoria_vehiculo)
            order by v.id_vehiculo), '[]'::json)
      into v_res
      from servicio.vehiculos v
     where v.id_usuario = v_id;

    return v_res;
end $$;

-- ---------------------------------------------------------------------
-- Registrar vehículo + crear tarjeta  (reemplaza POST /api/Vehiculos/register)
-- ---------------------------------------------------------------------
create or replace function public.pt_registrar_vehiculo(p_cedula text, p_placa text, p_categoria int)
returns json
language plpgsql
security definer
set search_path = public, servicio, usuario, pg_temp
as $$
declare v_id_usuario int; v_id_vehiculo int; v_tarjeta json;
begin
    select id_usuario into v_id_usuario from usuario.usuarios where cedula = p_cedula;
    if v_id_usuario is null then
        raise exception 'El usuario no existe para registrar el vehículo.';
    end if;

    if exists (select 1 from servicio.vehiculos where placa = p_placa) then
        raise exception 'La placa ya está registrada.';
    end if;

    insert into servicio.vehiculos (id_usuario, placa, categoria_vehiculo)
    values (v_id_usuario, p_placa, p_categoria)
    returning id_vehiculo into v_id_vehiculo;

    v_tarjeta := public.pt_crear_tarjeta(v_id_usuario, v_id_vehiculo);

    return json_build_object(
        'mensaje', 'Vehículo registrado y tarjeta creada exitosamente.',
        'tarjeta', v_tarjeta);
end $$;

-- ---------------------------------------------------------------------
-- Recargar  (reemplaza POST /api/Recargas/recargar)
-- ---------------------------------------------------------------------
create or replace function public.pt_recargar(p_cedula text, p_monto numeric, p_metodo text)
returns json
language plpgsql
security definer
set search_path = public, servicio, usuario, pg_temp
as $$
declare
    v_id_usuario int;
    v_id_tarjeta int;
    v_id_vehiculo int;
    v_precio numeric;
    v_saldo numeric;
    v_nuevo numeric;
    v_numero text;
begin
    select id_usuario into v_id_usuario from usuario.usuarios where cedula = p_cedula;
    if v_id_usuario is null then
        raise exception 'El usuario no existe.';
    end if;

    select id_tarjeta, id_vehiculo, saldo, tarjeta_numero
      into v_id_tarjeta, v_id_vehiculo, v_saldo, v_numero
      from servicio.tarjetas
     where id_usuario = v_id_usuario
     order by id_tarjeta
     limit 1;

    if v_id_tarjeta is null then
        select id_vehiculo into v_id_vehiculo
          from servicio.vehiculos
         where id_usuario = v_id_usuario
         order by id_vehiculo
         limit 1;
        if v_id_vehiculo is null then
            raise exception 'El usuario no tiene vehículos registrados. Registre un vehículo para crear su tarjeta automáticamente.';
        end if;
        perform public.pt_crear_tarjeta(v_id_usuario, v_id_vehiculo);
        select id_tarjeta, id_vehiculo, saldo, tarjeta_numero
          into v_id_tarjeta, v_id_vehiculo, v_saldo, v_numero
          from servicio.tarjetas
         where id_usuario = v_id_usuario
         order by id_tarjeta
         limit 1;
    end if;

    if p_monto is null or p_monto <= 0 then
        raise exception 'El monto de la recarga debe ser mayor que cero.';
    end if;

    select c.precio into v_precio
      from servicio.categorias_vehiculos c
      join servicio.vehiculos v on v.categoria_vehiculo = c.id_categoria
     where v.id_vehiculo = v_id_vehiculo;

    if v_precio is null then
        raise exception 'La categoría del vehículo no existe.';
    end if;

    if mod(p_monto, v_precio) <> 0 then
        raise exception 'El monto de la recarga debe ser un múltiplo de %.', v_precio;
    end if;

    v_nuevo := v_saldo + p_monto;

    update servicio.tarjetas set saldo = v_nuevo where id_tarjeta = v_id_tarjeta;

    insert into servicio.recargas (id_tarjeta, monto, fecha_recarga, metodo_pago)
    values (v_id_tarjeta, p_monto, now(), p_metodo);

    insert into servicio.movimientos
        (id_usuario, id_tarjeta, id_vehiculo, tipomovimiento, monto, saldoanterior, saldonuevo, fecha_movimiento)
    values
        (v_id_usuario, v_id_tarjeta, v_id_vehiculo, 'Recarga Saldo', p_monto, v_saldo, v_nuevo, now());

    return json_build_object(
        'mensaje', 'Recarga realizada exitosamente.',
        'saldoNuevo', v_nuevo,
        'numeroTarjeta', v_numero);
end $$;

-- ---------------------------------------------------------------------
-- Extracto  (reemplaza GET /api/Extracto/{cedula})
-- ---------------------------------------------------------------------
create or replace function public.pt_extracto(p_cedula text)
returns json
language plpgsql
security definer
set search_path = public, servicio, usuario, pg_temp
as $$
declare
    v_id_usuario int;
    v_id_tarjeta int;
    v_numero text;
    v_saldo numeric;
    v_total_rec numeric := 0;
    v_total_pag numeric := 0;
    v_saldo_ini numeric;
    v_movs json;
begin
    select id_usuario into v_id_usuario from usuario.usuarios where cedula = p_cedula;
    if v_id_usuario is null then
        raise exception 'Usuario no encontrado.';
    end if;

    select id_tarjeta, tarjeta_numero, saldo
      into v_id_tarjeta, v_numero, v_saldo
      from servicio.tarjetas
     where id_usuario = v_id_usuario
     order by id_tarjeta
     limit 1;

    if v_id_tarjeta is null then
        raise exception 'No se encontró tarjeta asociada.';
    end if;

    select coalesce(sum(monto), 0) into v_total_rec from servicio.recargas where id_tarjeta = v_id_tarjeta;
    select coalesce(sum(valor), 0) into v_total_pag from servicio.pagos where id_usuario = v_id_usuario;

    v_saldo_ini := v_saldo - v_total_rec + v_total_pag;

    with mov as (
        select p.fecha_pago as fecha,
               'Pago Peaje'::text as descripcion,
               coalesce((select pe.nombre from servicio.peajes pe where pe.id_peaje = p.id_peaje), 'N/A') as peaje,
               (-1 * p.valor) as valor
          from servicio.pagos p
         where p.id_usuario = v_id_usuario
        union all
        select r.fecha_recarga,
               'Recarga Saldo'::text,
               'N/A'::text,
               r.monto
          from servicio.recargas r
         where r.id_tarjeta = v_id_tarjeta
    ),
    mov2 as (
        select fecha, descripcion, peaje, valor,
               v_saldo_ini + sum(valor) over (order by fecha rows between unbounded preceding and current row) as saldo
          from mov
    )
    select coalesce(json_agg(json_build_object(
                'fecha', fecha,
                'descripcion', descripcion,
                'peaje', peaje,
                'valor', valor,
                'saldo', saldo)
            order by fecha), '[]'::json)
      into v_movs
      from mov2;

    return json_build_object(
        'numeroTarjeta',
            case when v_numero is null or length(v_numero) < 8 then v_numero
                 else substring(v_numero from 1 for 4)
                      || repeat('*', length(v_numero) - 8)
                      || substring(v_numero from length(v_numero) - 3 for 4) end,
        'saldoAnterior', v_saldo_ini,
        'totalRecargas', v_total_rec,
        'totalPagos', v_total_pag,
        'saldoActual', v_saldo,
        'movimientos', v_movs);
end $$;

-- ---------------------------------------------------------------------
-- Crear solicitud  (reemplaza POST /api/Solicitudes/crear)
-- ---------------------------------------------------------------------
create or replace function public.pt_crear_solicitud(p_cedula text, p_tipo text, p_descripcion text)
returns json
language plpgsql
security definer
set search_path = public, servicio, usuario, pg_temp
as $$
declare v_id int;
begin
    select id_usuario into v_id from usuario.usuarios where cedula = p_cedula;
    if v_id is null then
        raise exception 'El usuario no existe.';
    end if;

    insert into usuario.solicitudes (id_usuario, tipo_solicitud, descripcion)
    values (v_id, p_tipo, p_descripcion);

    return json_build_object('mensaje', 'Solicitud enviada exitosamente.');
end $$;

-- ---------------------------------------------------------------------
-- Enviar contacto  (reemplaza POST /api/Contactos/enviar)
-- ---------------------------------------------------------------------
create or replace function public.pt_enviar_contacto(p_id_usuario int, p_nombre text, p_correo text, p_mensaje text)
returns json
language plpgsql
security definer
set search_path = public, servicio, usuario, pg_temp
as $$
begin
    insert into usuario.contactos (id_usuario, nombre, correo, mensaje)
    values (p_id_usuario, p_nombre, p_correo, p_mensaje);

    return json_build_object('mensaje', 'Mensaje enviado correctamente.');
end $$;

-- ---------------------------------------------------------------------
-- Editor SQL (diagnóstico)  (reemplaza POST /api/Sql/execute)
-- ATENCION: permite ejecutar SQL arbitrario desde el navegador.
-- ---------------------------------------------------------------------
create or replace function public.pt_ejecutar_sql(p_query text)
returns json
language plpgsql
security definer
set search_path = public, servicio, usuario, pg_temp
as $$
declare r json;
begin
    execute 'select coalesce(json_agg(t), ''[]''::json) from (' || p_query || ') t' into r;
    return r;
end $$;

-- ---------------------------------------------------------------------
-- Permisos para el rol del frontend
-- ---------------------------------------------------------------------
grant execute on function public.pt_crear_tarjeta(int, int)              to anon, authenticated;
grant execute on function public.pt_login(text, text)                    to anon, authenticated;
grant execute on function public.pt_registrar_usuario(text, text, text, text) to anon, authenticated;
grant execute on function public.pt_perfil(text)                         to anon, authenticated;
grant execute on function public.pt_vehiculos(text)                      to anon, authenticated;
grant execute on function public.pt_registrar_vehiculo(text, text, int)  to anon, authenticated;
grant execute on function public.pt_recargar(text, numeric, text)        to anon, authenticated;
grant execute on function public.pt_extracto(text)                       to anon, authenticated;
grant execute on function public.pt_crear_solicitud(text, text, text)    to anon, authenticated;
grant execute on function public.pt_enviar_contacto(int, text, text, text) to anon, authenticated;
grant execute on function public.pt_ejecutar_sql(text)                   to anon, authenticated;
