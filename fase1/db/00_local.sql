-- Solo para pruebas locales. En Supabase NO se ejecuta: auth.uid() y el rol
-- authenticated ya existen. Se imita aquí lo mismo que hace Supabase, para que
-- las pruebas corran igual en los dos lados.
create schema if not exists auth;
create or replace function auth.uid() returns uuid
language sql stable as $$
  select nullif(nullif(current_setting('request.jwt.claims', true), '')::jsonb->>'sub', '')::uuid
$$;
do $$ begin
  if not exists (select 1 from pg_roles where rolname = 'authenticated') then
    create role authenticated nologin;
  end if;
end $$;
grant usage on schema auth to authenticated;
grant execute on function auth.uid() to authenticated;
