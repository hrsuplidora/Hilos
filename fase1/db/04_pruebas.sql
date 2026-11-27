-- HILOS · Fase 1 · Pruebas de la regla de visibilidad
-- Cada prueba dice qué puesto mira, qué espera ver y qué ve.
-- Si alguna falla, el script termina con error: ninguna migración sigue adelante
-- con una prueba de permisos en rojo.

create or replace function hilos.como(p_uuid text) returns void
language plpgsql security definer as $$
begin perform set_config('hilos.uid', p_uuid, false); end $$;

create temp table resultados (prueba text, esperado text, obtenido text, ok boolean);
grant all on resultados to hilos_app;

create or replace function hilos.probar(
  nombre text, uid text, consulta text, esperado text
) returns void language plpgsql as $$
declare obtenido text;
begin
  perform set_config('hilos.uid', uid, false);
  execute consulta into obtenido;
  obtenido := coalesce(obtenido, '');
  insert into resultados values (nombre, esperado, obtenido, obtenido = esperado);
end $$;

-- Atajos
\set GG   '''00000000-0000-0000-0000-000000000001'''
\set COM  '''00000000-0000-0000-0000-000000000002'''
\set OPE  '''00000000-0000-0000-0000-000000000003'''
\set RH   '''00000000-0000-0000-0000-000000000004'''
\set BOD  '''00000000-0000-0000-0000-000000000005'''
\set INA  '''00000000-0000-0000-0000-000000000006'''
\set VER  'string_agg(id, '','' order by id) from hilos.docs where coleccion = ''hilos'''

set role hilos_app;

-- 1. La Gerencia General ve los 12 hilos, confidenciales incluidos.
select hilos.probar('GG ve todo', :GG,
  'select count(*)::text from hilos.docs where coleccion=''hilos''', '12');

-- 2. Operaciones ve lo suyo, lo de sus reportes y lo que le pidió RRHH; no lo de Comercial.
select hilos.probar('Operaciones: sus hilos y los de sus reportes', :OPE,
  'select ' || :'VER', 'h-carla-pide,h-decide-com,h-propio-ope,h-reporte-bod,h-sigue-com,h-sub-bodega');

-- 3. Comercial no ve nada de Operaciones salvo donde participa (decisión y seguidor).
select hilos.probar('Comercial: lo suyo, lo que decide y lo que sigue', :COM,
  'select ' || :'VER', 'h-comercial,h-decide-com,h-sigue-com');

-- 4. Un par no ve los hilos del otro.
select hilos.probar('Comercial NO ve la tarea propia de Operaciones', :COM,
  'select count(*)::text from hilos.docs where id=''h-propio-ope''', '0');

-- 5. RRHH ve la tarea de la Gerencia General asociada a su área, completa.
select hilos.probar('RRHH ve la tarea de la GG de su área', :RH,
  'select data->>''titulo'' from hilos.docs where id=''h-gg-rrhh''',
  'Tarea de la GG que toca RRHH');

-- 6. Comercial no ve esa misma tarea de la Gerencia General.
select hilos.probar('Comercial NO ve la tarea de la GG del área de RRHH', :COM,
  'select count(*)::text from hilos.docs where id=''h-gg-rrhh''', '0');

-- 7. Confidencial: lo ve el responsable.
select hilos.probar('RRHH ve su confidencial', :RH,
  'select count(*)::text from hilos.docs where id=''h-conf-rrhh''', '1');

-- 8. Confidencial de un reporte: NO lo ve su jefa. La confidencialidad gana sobre la jerarquía.
select hilos.probar('RRHH NO ve el confidencial de SIG (su reporte)', :RH,
  'select count(*)::text from hilos.docs where id=''h-conf-sig''', '0');

-- 9. Confidencial compartido explícitamente: lo ve quien fue agregado.
select hilos.probar('Operaciones NO ve el confidencial compartido con Contabilidad', :OPE,
  'select count(*)::text from hilos.docs where id=''h-conf-compart''', '0');

-- 10. Quien tiene la subtarea ve la subtarea, no la madre confidencial.
select hilos.probar('Almacén ve su subtarea', :BOD,
  'select count(*)::text from hilos.docs where id=''h-sub-bodega''', '1');
select hilos.probar('Almacén NO ve la tarea madre confidencial', :BOD,
  'select count(*)::text from hilos.docs where id=''h-madre-conf''', '0');
select hilos.probar('Almacén ve el contexto mínimo de la madre, enmascarado', :BOD,
  'select titulo from hilos.contexto_padres() where hijo=''h-sub-bodega''',
  'Hilo confidencial');

-- 11. Borrador: solo de quien lo pidió.
select hilos.probar('RRHH ve su borrador y no el de la GG', :RH,
  'select string_agg(id, '','' order by id) from hilos.docs where coleccion=''borrador''',
  'b-de-rrhh');
select hilos.probar('Comercial no ve ningún borrador ajeno', :COM,
  'select count(*)::text from hilos.docs where coleccion=''borrador''', '0');

-- 12. Publicación del lunes: hoy es solo la marca de que la corrida terminó,
-- sin contenido. La ve cualquier persona activa; nadie puede escribirla salvo la GG.
select hilos.probar('Almacén ve la marca del lunes', :BOD,
  'select count(*)::text from hilos.docs where coleccion=''publicaciones''', '1');
select hilos.probar('Operaciones NO escribe la marca del lunes', :OPE,
  'with u as (update hilos.docs set data = data || ''{"generada":"falsa"}''::jsonb
              where coleccion=''publicaciones'' returning 1) select count(*)::text from u', '0');

-- 13. Catálogos: los lee cualquier persona activa.
select hilos.probar('Almacén lee áreas y proyectos', :BOD,
  'select count(*)::text from hilos.docs where coleccion in (''areas'',''proyectos'')', '2');

-- 14. Registro de correos procesados: solo la Gerencia General.
select hilos.probar('Operaciones NO lee el registro de ingesta', :OPE,
  'select count(*)::text from hilos.docs where coleccion=''ingesta''', '0');

-- 15. Persona inactiva: no ve absolutamente nada.
select hilos.probar('Persona inactiva no ve nada', :INA,
  'select count(*)::text from hilos.docs', '0');

-- 16. Sin sesión: no ve nada.
select hilos.probar('Sin sesión no ve nada', '',
  'select count(*)::text from hilos.docs', '0');

-- ----------------------------------------------------------------- escritura
-- 17. El responsable edita su hilo.
select hilos.probar('Operaciones edita su hilo', :OPE,
  'with u as (update hilos.docs set data = data || ''{"estadoImpl":"en_proceso"}''::jsonb
              where id=''h-propio-ope'' returning 1) select count(*)::text from u', '1');

-- 18. Un par no puede editar el hilo ajeno.
select hilos.probar('Comercial NO edita el hilo de Operaciones', :COM,
  'with u as (update hilos.docs set data = data || ''{"estadoImpl":"descartado"}''::jsonb
              where id=''h-propio-ope'' returning 1) select count(*)::text from u', '0');

-- 19. El solicitante edita lo que pidió, aunque no sea el jefe del responsable.
select hilos.probar('RRHH edita el hilo que ella pidió a Operaciones', :RH,
  'with u as (update hilos.docs set data = data || ''{"fechaCompromiso":"2026-12-15"}''::jsonb
              where id=''h-carla-pide'' returning 1) select count(*)::text from u', '1');

-- 20. La jefa edita el hilo de su reporte.
select hilos.probar('Operaciones edita el hilo de Almacén', :OPE,
  'with u as (update hilos.docs set data = data || ''{"fechaCompromiso":"2026-12-10"}''::jsonb
              where id=''h-reporte-bod'' returning 1) select count(*)::text from u', '1');

-- 21. Nadie fuera de la Gerencia General toca los catálogos.
select hilos.probar('Operaciones NO edita el catálogo de áreas', :OPE,
  'with u as (update hilos.docs set data = data || ''{"nombre":"Otra"}''::jsonb
              where coleccion=''areas'' returning 1) select count(*)::text from u', '0');

-- 22. La bitácora registró las escrituras con su autor.
reset role;
select hilos.probar('La bitácora guardó quién editó el hilo de Almacén',
  :GG,
  'select p.puesto from hilos.bitacora b join hilos.personas p on p.id=b.persona
    where b.doc_id=''h-reporte-bod'' and b.accion=''cambio'' order by b.id desc limit 1',
  'operaciones');

-- ------------------------------------------------------------------ informe
\pset format unaligned
\pset tuples_only on
select E'\n== Pruebas de visibilidad ==';
select case when ok then '  ok   ' else '  FALLA' end || ' · ' || prueba ||
       case when ok then '' else E'\n         esperado: [' || esperado || E']\n         obtenido: [' || obtenido || ']' end
  from resultados;
select E'\n' || count(*) filter (where ok) || ' de ' || count(*) || ' pruebas pasan.' from resultados;
\pset tuples_only off

do $$
declare fallas int;
begin
  select count(*) into fallas from resultados where not ok;
  if fallas > 0 then
    raise exception 'Hay % prueba(s) de permisos en rojo. No se continúa.', fallas;
  end if;
end $$;
