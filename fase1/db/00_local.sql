-- Solo para pruebas locales. En Supabase NO se ejecuta: auth.uid() ya existe.
create schema if not exists auth;
create or replace function auth.uid() returns uuid
language sql stable as $$ select nullif(current_setting('hilos.uid', true), '')::uuid $$;

-- Rol de la aplicación: sin privilegios especiales, para que las políticas apliquen.
do $$ begin
  if not exists (select 1 from pg_roles where rolname = 'hilos_app') then
    create role hilos_app nologin;
  end if;
end $$;
grant usage on schema hilos, auth to hilos_app;
grant select, insert, update, delete on all tables in schema hilos to hilos_app;
grant usage, select on all sequences in schema hilos to hilos_app;
grant execute on all functions in schema hilos to hilos_app;
grant execute on function auth.uid() to hilos_app;
