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
-- Datos de prueba. Organigrama real de HR Suplidora (estructura, no personas):
-- los nombres de persona son inventados y los hilos también.
insert into hilos.puestos (id, nombre, area, superior, reporta_gg, orden) values
  ('gg',          'Gerencia General',           'Gerencia',     null,          false, 0),
  ('comercial',   'Gerencia Comercial',         'Comercial',    'gg',          true,  1),
  ('operaciones', 'Gerencia de Operaciones',    'Operaciones',  'gg',          true,  2),
  ('rrhh',        'Recursos Humanos',           'RRHH',         'gg',          true,  3),
  ('contable',    'Asistente Contable',         'Contabilidad', 'gg',          true,  4),
  ('bodega',      'Encargado de Almacén',       'Operaciones',  'operaciones', false, 20),
  ('produccion',  'Coordinador de Manufactura', 'Operaciones',  'operaciones', false, 21),
  ('sig',         'Sistema Integrado de Gestión','RRHH',        'rrhh',        false, 30),
  ('diseno',      'Diseñador Gráfico',          'Comercial',    'comercial',   false, 11);

insert into hilos.personas (id, correo, nombre, puesto, activo) values
  ('00000000-0000-0000-0000-000000000001'::uuid, 'gg@ejemplo.test',   'Persona GG',          'gg',          true),
  ('00000000-0000-0000-0000-000000000002'::uuid, 'com@ejemplo.test',  'Persona Comercial',   'comercial',   true),
  ('00000000-0000-0000-0000-000000000003'::uuid, 'ope@ejemplo.test',  'Persona Operaciones', 'operaciones', true),
  ('00000000-0000-0000-0000-000000000004'::uuid, 'rh@ejemplo.test',   'Persona RRHH',        'rrhh',        true),
  ('00000000-0000-0000-0000-000000000005'::uuid, 'bod@ejemplo.test',  'Persona Bodega',      'bodega',      true),
  ('00000000-0000-0000-0000-000000000006'::uuid, 'ex@ejemplo.test',   'Persona Inactiva',    'diseno',      false);

-- Documentos de prueba, escritos como superusuario (las políticas no aplican aquí).
insert into hilos.docs (coleccion, id, data) values
 ('hilos','h-propio-ope',   '{"num":1,"titulo":"Tarea propia de Operaciones","puesto":"operaciones","solicitante":"gg","area":"Operaciones","confidencial":false}'),
 ('hilos','h-reporte-bod',  '{"num":2,"titulo":"Tarea del Encargado de Almacén","puesto":"bodega","solicitante":"operaciones","area":"Operaciones","confidencial":false}'),
 ('hilos','h-carla-pide',   '{"num":3,"titulo":"Carla le pide algo a Jeffry","puesto":"operaciones","solicitante":"rrhh","area":"RRHH","confidencial":false}'),
 ('hilos','h-comercial',    '{"num":4,"titulo":"Tarea de Comercial","puesto":"comercial","solicitante":"gg","area":"Comercial","confidencial":false}'),
 ('hilos','h-gg-rrhh',      '{"num":5,"titulo":"Tarea de la GG que toca RRHH","puesto":"gg","solicitante":"gg","area":"RRHH","confidencial":false}'),
 ('hilos','h-conf-rrhh',    '{"num":6,"titulo":"Incapacidad de una colaboradora","puesto":"rrhh","solicitante":"gg","area":"RRHH","confidencial":true}'),
 ('hilos','h-conf-sig',     '{"num":7,"titulo":"Confidencial a cargo de SIG","puesto":"sig","solicitante":"gg","area":"RRHH","confidencial":true}'),
 ('hilos','h-conf-compart', '{"num":8,"titulo":"Confidencial compartido con Contabilidad","puesto":"rrhh","solicitante":"gg","area":"RRHH","confidencial":true,"confidencialVisiblePara":["contable"]}'),
 ('hilos','h-decide-com',   '{"num":9,"titulo":"Espera decisión de Comercial","puesto":"produccion","solicitante":"gg","decisionDe":"comercial","area":"Operaciones","confidencial":false}'),
 ('hilos','h-sigue-com',    '{"num":10,"titulo":"Comercial es seguidor","puesto":"bodega","solicitante":"operaciones","area":"Operaciones","seguidores":["comercial"],"confidencial":false}'),
 ('hilos','h-madre-conf',   '{"num":11,"titulo":"Madre confidencial de RRHH","puesto":"rrhh","solicitante":"gg","area":"RRHH","confidencial":true}'),
 -- Confidencial entre dos puestos, sin la Gerencia General de por medio.
 ('hilos','h-conf-ajeno',   '{"num":13,"titulo":"Confidencial entre RRHH y Operaciones","puesto":"operaciones","solicitante":"rrhh","area":"RRHH","confidencial":true}'),
 ('hilos','h-sub-bodega',   '{"num":12,"titulo":"Subtarea en Almacén","puesto":"bodega","solicitante":"rrhh","area":"RRHH","padre":"h-madre-conf","confidencial":false}'),
 ('borrador','b-de-gg',     '{"estado":"pendiente","propuesta":{"titulo":"Tema detectado en el buzón de la GG","puesto":"comercial","solicitante":"gg","area":"Comercial"}}'),
 ('borrador','b-de-rrhh',   '{"estado":"pendiente","propuesta":{"titulo":"Tema detectado en el buzón de RRHH","puesto":"bodega","solicitante":"rrhh","area":"RRHH"}}'),
 -- La publicación del lunes es solo la marca de que la corrida terminó.
 ('publicaciones','2026-11-23',      '{"fecha":"2026-11-23","generada":"2026-11-23T11:50:26Z"}'),
 ('areas','ar-rrhh',        '{"nombre":"RRHH","estado":"activa","orden":3}'),
 ('proyectos','pr-okr',     '{"nombre":"OKR 2027","estado":"abierto"}'),
 ('config','general',       '{"excluirRemitentes":["sgd@hrsuplidora.com"]}'),
 ('estado','ingesta',       '{"ultimaCorrida":"2026-11-27T00:50:00Z","error":null}'),
 ('ingesta','2026-11',      '{"procesados":["<id1>","<id2>"]}');
set role authenticated;

select hilos.probar('GG ve los 13 hilos menos el confidencial ajeno', '00000000-0000-0000-0000-000000000001',
  'select count(*)::text from hilos.docs where coleccion=''hilos''', '12');

select hilos.probar('Operaciones: sus hilos y los de sus reportes', '00000000-0000-0000-0000-000000000003',
  'select string_agg(id, '','' order by id) from hilos.docs where coleccion=''hilos''', 'h-carla-pide,h-conf-ajeno,h-decide-com,h-propio-ope,h-reporte-bod,h-sigue-com,h-sub-bodega');

select hilos.probar('Comercial: lo suyo, lo que decide y lo que sigue', '00000000-0000-0000-0000-000000000002',
  'select string_agg(id, '','' order by id) from hilos.docs where coleccion=''hilos''', 'h-comercial,h-decide-com,h-sigue-com');

select hilos.probar('Comercial NO ve la tarea propia de Operaciones', '00000000-0000-0000-0000-000000000002',
  'select count(*)::text from hilos.docs where id=''h-propio-ope''', '0');

select hilos.probar('RRHH ve la tarea de la GG de su área', '00000000-0000-0000-0000-000000000004',
  'select data->>''titulo'' from hilos.docs where id=''h-gg-rrhh''', 'Tarea de la GG que toca RRHH');

select hilos.probar('Comercial NO ve la tarea de la GG del área de RRHH', '00000000-0000-0000-0000-000000000002',
  'select count(*)::text from hilos.docs where id=''h-gg-rrhh''', '0');

select hilos.probar('RRHH ve su confidencial', '00000000-0000-0000-0000-000000000004',
  'select count(*)::text from hilos.docs where id=''h-conf-rrhh''', '1');

select hilos.probar('El confidencial entre RRHH y Operaciones lo ve quien lo pidió', '00000000-0000-0000-0000-000000000004',
  'select count(*)::text from hilos.docs where id=''h-conf-ajeno''', '1');

select hilos.probar('Y lo ve quien lo ejecuta', '00000000-0000-0000-0000-000000000003',
  'select count(*)::text from hilos.docs where id=''h-conf-ajeno''', '1');

select hilos.probar('La Gerencia General NO ve un confidencial ajeno', '00000000-0000-0000-0000-000000000001',
  'select count(*)::text from hilos.docs where id=''h-conf-ajeno''', '0');

select hilos.probar('Comercial tampoco ve ese confidencial', '00000000-0000-0000-0000-000000000002',
  'select count(*)::text from hilos.docs where id=''h-conf-ajeno''', '0');

select hilos.probar('Quien lo pidió también puede editarlo', '00000000-0000-0000-0000-000000000004',
  'with u as (update hilos.docs set data = data || ''{"estadoImpl":"en_proceso"}''::jsonb
              where id=''h-conf-ajeno'' returning 1) select count(*)::text from u', '1');

select hilos.probar('RRHH NO ve el confidencial de SIG (su reporte)', '00000000-0000-0000-0000-000000000004',
  'select count(*)::text from hilos.docs where id=''h-conf-sig''', '0');

select hilos.probar('Operaciones NO ve el confidencial compartido con Contabilidad', '00000000-0000-0000-0000-000000000003',
  'select count(*)::text from hilos.docs where id=''h-conf-compart''', '0');

select hilos.probar('Almacén ve su subtarea', '00000000-0000-0000-0000-000000000005',
  'select count(*)::text from hilos.docs where id=''h-sub-bodega''', '1');

select hilos.probar('Almacén NO ve la tarea madre confidencial', '00000000-0000-0000-0000-000000000005',
  'select count(*)::text from hilos.docs where id=''h-madre-conf''', '0');

select hilos.probar('Almacén ve el contexto mínimo de la madre, enmascarado', '00000000-0000-0000-0000-000000000005',
  'select titulo from hilos.contexto_padres() where hijo=''h-sub-bodega''', 'Hilo confidencial');

select hilos.probar('RRHH ve su borrador y no el de la GG', '00000000-0000-0000-0000-000000000004',
  'select string_agg(id, '','' order by id) from hilos.docs where coleccion=''borrador''', 'b-de-rrhh');

select hilos.probar('Comercial no ve ningún borrador ajeno', '00000000-0000-0000-0000-000000000002',
  'select count(*)::text from hilos.docs where coleccion=''borrador''', '0');

select hilos.probar('Almacén ve la marca del lunes', '00000000-0000-0000-0000-000000000005',
  'select count(*)::text from hilos.docs where coleccion=''publicaciones''', '1');

select hilos.probar('Operaciones NO escribe la marca del lunes', '00000000-0000-0000-0000-000000000003',
  'with u as (update hilos.docs set data = data || ''{"generada":"falsa"}''::jsonb
              where coleccion=''publicaciones'' returning 1) select count(*)::text from u', '0');

select hilos.probar('Almacén lee áreas y proyectos', '00000000-0000-0000-0000-000000000005',
  'select count(*)::text from hilos.docs where coleccion in (''areas'',''proyectos'')', '2');

select hilos.probar('Operaciones NO lee el registro de ingesta', '00000000-0000-0000-0000-000000000003',
  'select count(*)::text from hilos.docs where coleccion=''ingesta''', '0');

select hilos.probar('Persona inactiva no ve nada', '00000000-0000-0000-0000-000000000006',
  'select count(*)::text from hilos.docs', '0');

select hilos.probar('Sin sesión no ve nada', '',
  'select count(*)::text from hilos.docs', '0');

select hilos.probar('Operaciones edita su hilo', '00000000-0000-0000-0000-000000000003',
  'with u as (update hilos.docs set data = data || ''{"estadoImpl":"en_proceso"}''::jsonb
              where id=''h-propio-ope'' returning 1) select count(*)::text from u', '1');

select hilos.probar('Comercial NO edita el hilo de Operaciones', '00000000-0000-0000-0000-000000000002',
  'with u as (update hilos.docs set data = data || ''{"estadoImpl":"descartado"}''::jsonb
              where id=''h-propio-ope'' returning 1) select count(*)::text from u', '0');

select hilos.probar('RRHH edita el hilo que ella pidió a Operaciones', '00000000-0000-0000-0000-000000000004',
  'with u as (update hilos.docs set data = data || ''{"fechaCompromiso":"2026-12-15"}''::jsonb
              where id=''h-carla-pide'' returning 1) select count(*)::text from u', '1');

select hilos.probar('Operaciones edita el hilo de Almacén', '00000000-0000-0000-0000-000000000003',
  'with u as (update hilos.docs set data = data || ''{"fechaCompromiso":"2026-12-10"}''::jsonb
              where id=''h-reporte-bod'' returning 1) select count(*)::text from u', '1');

select hilos.probar('Operaciones NO edita el catálogo de áreas', '00000000-0000-0000-0000-000000000003',
  'with u as (update hilos.docs set data = data || ''{"nombre":"Otra"}''::jsonb
              where coleccion=''areas'' returning 1) select count(*)::text from u', '0');

select hilos.probar('La bitácora guardó quién editó el hilo de Almacén', '00000000-0000-0000-0000-000000000001',
  'select p.puesto from hilos.bitacora b join hilos.personas p on p.id=b.persona
     where b.doc_id=''h-reporte-bod'' and b.accion=''cambio'' order by b.id desc limit 1', 'operaciones');

reset role;

-- ------------------------------------------------------------------ informe
select case when ok then 'ok    ' else 'FALLA ' end || ' · ' || prueba as prueba,
       case when ok then '' else 'esperaba [' || esperado || '] y obtuvo [' || obtenido || ']' end as detalle
  from resultados order by n;

select count(*) filter (where ok) || ' de ' || count(*) || ' pruebas pasan' as resumen from resultados;

-- ------------------------------------------------------------------ limpieza
-- La base queda vacía y lista para la migración de datos reales.
-- El orden importa: borrar documentos deja su propia huella en la bitácora.
delete from hilos.docs;
delete from hilos.bitacora;
delete from hilos.personas;
delete from hilos.puestos;

do $$
declare fallas int;
begin
  select count(*) into fallas from resultados where not ok;
  if fallas > 0 then
    raise exception 'Hay % prueba(s) de permisos en rojo. No se continúa.', fallas;
  end if;
  raise notice 'Verificación completa: todas las pruebas pasan y la base quedó vacía.';
end $$;
