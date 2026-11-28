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
