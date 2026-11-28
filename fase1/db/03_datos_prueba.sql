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
