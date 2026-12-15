-- =====================================================================
-- Endurecimiento del acceso (Opción B)
--   1) Activa Row Level Security en las tablas.
--   2) Quita el acceso directo a las tablas para anon/authenticated/public.
--   3) Deja EXECUTE de las funciones pt_* solo para anon/authenticated.
--
-- Seguro: el dueño de tablas y funciones es `postgres` (con BYPASSRLS),
-- por lo que las funciones SECURITY DEFINER siguen funcionando igual.
-- Idempotente.
-- =====================================================================

-- 1) Row Level Security (el dueño la omite; NO se usa FORCE)
alter table usuario.usuarios              enable row level security;
alter table usuario.solicitudes           enable row level security;
alter table usuario.contactos             enable row level security;

alter table servicio.categorias_vehiculos enable row level security;
alter table servicio.movimientos          enable row level security;
alter table servicio.pagos                enable row level security;
alter table servicio.peajes               enable row level security;
alter table servicio.recargas             enable row level security;
alter table servicio.tarjetas             enable row level security;
alter table servicio.vehiculos            enable row level security;

-- 2) Sin acceso directo a las tablas (la app solo usa las funciones pt_*)
revoke all on all tables    in schema usuario  from anon, authenticated, public;
revoke all on all tables    in schema servicio from anon, authenticated, public;
revoke all on all sequences in schema usuario  from anon, authenticated, public;
revoke all on all sequences in schema servicio from anon, authenticated, public;
revoke usage on schema usuario  from anon, authenticated, public;
revoke usage on schema servicio from anon, authenticated, public;

-- 3) EXECUTE de las funciones: fuera de PUBLIC, solo anon/authenticated
revoke execute on function public.pt_crear_tarjeta(int, int)                  from public;
revoke execute on function public.pt_login(text, text)                        from public;
revoke execute on function public.pt_registrar_usuario(text, text, text, text) from public;
revoke execute on function public.pt_perfil(text)                             from public;
revoke execute on function public.pt_vehiculos(text)                          from public;
revoke execute on function public.pt_registrar_vehiculo(text, text, int)      from public;
revoke execute on function public.pt_recargar(text, numeric, text)            from public;
revoke execute on function public.pt_extracto(text)                           from public;
revoke execute on function public.pt_crear_solicitud(text, text, text)        from public;
revoke execute on function public.pt_enviar_contacto(int, text, text, text)   from public;
revoke execute on function public.pt_ejecutar_sql(text)                       from public;

grant execute on function public.pt_crear_tarjeta(int, int)                  to anon, authenticated;
grant execute on function public.pt_login(text, text)                        to anon, authenticated;
grant execute on function public.pt_registrar_usuario(text, text, text, text) to anon, authenticated;
grant execute on function public.pt_perfil(text)                             to anon, authenticated;
grant execute on function public.pt_vehiculos(text)                          to anon, authenticated;
grant execute on function public.pt_registrar_vehiculo(text, text, int)      to anon, authenticated;
grant execute on function public.pt_recargar(text, numeric, text)            to anon, authenticated;
grant execute on function public.pt_extracto(text)                           to anon, authenticated;
grant execute on function public.pt_crear_solicitud(text, text, text)        to anon, authenticated;
grant execute on function public.pt_enviar_contacto(int, text, text, text)   to anon, authenticated;
grant execute on function public.pt_ejecutar_sql(text)                       to anon, authenticated;
