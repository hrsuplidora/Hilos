-- HILOS · Fase 1 · Pruebas de la regla de visibilidad
-- SQL puro: corre igual en el editor SQL de Supabase y en un Postgres local.
-- Exige una base vacía, inserta datos de prueba, verifica y limpia.
-- Si alguna prueba falla, termina con error.

-- -------------------------------------------------------------------- guarda
do $$
begin
  if (select count(*) from hilos.docs) > 0
  or (select count(*) from hilos.personas) > 0
  or (select count(*) from hilos.puestos) > 0 then
    raise exception 'La verificación solo corre sobre una base vacía. Aquí ya hay datos: no se toca nada.';
  end if;
end $$;

create temp table resultados (n serial, prueba text, esperado text, obtenido text, ok boolean);
grant all on resultados to authenticated;
grant all on sequence resultados_n_seq to authenticated;

create or replace function hilos.probar(nombre text, uid text, consulta text, esperado text)
returns void language plpgsql as $$
declare obtenido text;
begin
  perform set_config('request.jwt.claims',
    case when uid = '' then '' else json_build_object('sub', uid)::text end, false);
  execute consulta into obtenido;
  insert into resultados (prueba, esperado, obtenido, ok)
  values (nombre, esperado, coalesce(obtenido, ''), coalesce(obtenido, '') = esperado);
end $$;
