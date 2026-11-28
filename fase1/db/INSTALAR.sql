-- HILOS · Fase 1 · Esquema
-- Compatible con Supabase (PostgreSQL). Se ejecuta en orden: 01, 02.
-- La página actual guarda documentos JSON; aquí se conserva esa forma para que la
-- capa de traducción sea trivial, y se derivan columnas para los campos que
-- gobiernan los permisos. Así la regla de visibilidad vive en la base y no en la pantalla.

create schema if not exists hilos;

-- ---------------------------------------------------------------- utilidades
-- Convierte un arreglo JSON de textos en text[]. Inmutable, para poder usarla
-- en columnas generadas.
create or replace function hilos.txt_arr(j jsonb)
returns text[] language sql immutable set search_path = '' as $$
  select case
    when j is null or jsonb_typeof(j) <> 'array' then '{}'::text[]
    else array(select jsonb_array_elements_text(j))
  end;
$$;

-- ------------------------------------------------------------------- puestos
-- El organigrama. Los hilos son del puesto, no de la persona (propuesta §2.2).
create table if not exists hilos.puestos (
  id          text primary key,
  nombre      text not null,
  area        text,
  superior    text references hilos.puestos(id) on delete set null,
  correos     text[] not null default '{}',
  reporta_gg  boolean not null default false,
  orden       int not null default 100,
  ocupante    text
);

-- ------------------------------------------------------------------ personas
-- Quién inicia sesión. Una persona ocupa un puesto; la evaluación es de la
-- persona, el hilo es del puesto.
create table if not exists hilos.personas (
  id       uuid primary key,           -- el mismo id de auth.users en Supabase
  correo   text not null unique,
  nombre   text not null,
  puesto   text not null references hilos.puestos(id),
  activo   boolean not null default true
);

-- --------------------------------------------------------------- documentos
-- Una fila por documento, con la colección y el id que ya usa la página.
create table if not exists hilos.docs (
  coleccion   text not null,
  id          text not null,
  data        jsonb not null default '{}'::jsonb,
  version     bigint not null default 1,
  actualizado timestamptz not null default now(),
  actualizado_por uuid references hilos.personas(id),

  -- columnas derivadas: solo las que gobiernan permisos o se consultan mucho
  -- En los hilos los campos van en la raíz; en el borrador, dentro de "propuesta".
  -- Se leen de los dos lados para que una sola regla sirva a ambos.
  puesto       text    generated always as (coalesce(data->>'puesto', data->'propuesta'->>'puesto')) stored,
  solicitante  text    generated always as (coalesce(data->>'solicitante', data->'propuesta'->>'solicitante', 'gg')) stored,
  decision_de  text    generated always as (coalesce(data->>'decisionDe', data->'propuesta'->>'decisionDe')) stored,
  area         text    generated always as (coalesce(data->>'area', data->'propuesta'->>'area')) stored,
  padre        text    generated always as (data->>'padre') stored,
  confidencial boolean generated always as (coalesce((data->>'confidencial')::boolean, (data->'propuesta'->>'confidencial')::boolean, false)) stored,
  seguidores   text[]  generated always as (hilos.txt_arr(data->'seguidores')) stored,
  conf_visible text[]  generated always as (hilos.txt_arr(data->'confidencialVisiblePara')) stored,

  primary key (coleccion, id)
);

create index if not exists docs_coleccion_idx    on hilos.docs (coleccion);
create index if not exists docs_puesto_idx       on hilos.docs (coleccion, puesto);
create index if not exists docs_solicitante_idx  on hilos.docs (coleccion, solicitante);

-- Cada escritura sube la versión y deja autor y fecha. Reemplaza al if_version
-- del artefacto y sostiene la bitácora.
create or replace function hilos.marcar_escritura() returns trigger
language plpgsql set search_path = '' as $$
begin
  new.version := coalesce(old.version, 0) + 1;
  new.actualizado := now();
  new.actualizado_por := hilos.persona_actual();
  return new;
end;
$$;

-- ------------------------------------------------------------------ bitácora
create table if not exists hilos.bitacora (
  id          bigserial primary key,
  momento     timestamptz not null default now(),
  persona     uuid references hilos.personas(id),
  coleccion   text not null,
  doc_id      text not null,
  accion      text not null,            -- alta | cambio | baja
  antes       jsonb,
  despues     jsonb
);

create or replace function hilos.anotar_bitacora() returns trigger
language plpgsql security definer set search_path = hilos, public as $$
begin
  insert into hilos.bitacora(persona, coleccion, doc_id, accion, antes, despues)
  values (
    hilos.persona_actual(),
    coalesce(new.coleccion, old.coleccion),
    coalesce(new.id, old.id),
    case tg_op when 'INSERT' then 'alta' when 'UPDATE' then 'cambio' else 'baja' end,
    case when tg_op = 'INSERT' then null else old.data end,
    case when tg_op = 'DELETE' then null else new.data end
  );
  return null;
end;
$$;
-- HILOS · Fase 1 · Identidad y seguridad por fila
-- La regla de visibilidad de docs/fase2-acceso-reportes.md §6, escrita una sola vez.
-- Se aplica a la página, a las rutinas y a cualquier cosa que se conecte después.

-- ------------------------------------------------------------- quién soy yo
-- En Supabase auth.uid() devuelve el id de la persona autenticada.
-- search_path fijo: estas dos se evalúan dentro de las políticas, así que no
-- pueden depender de un search_path que alguien pueda manipular.
create or replace function hilos.persona_actual() returns uuid
language sql stable set search_path = '' as $$ select auth.uid() $$;

create or replace function hilos.mi_puesto() returns text
language sql stable security definer set search_path = hilos, public as $$
  select p.puesto from hilos.personas p
  where p.id = hilos.persona_actual() and p.activo
$$;

create or replace function hilos.mi_area() returns text
language sql stable security definer set search_path = hilos, public as $$
  select pu.area from hilos.personas p
  join hilos.puestos pu on pu.id = p.puesto
  where p.id = hilos.persona_actual() and p.activo
$$;

create or replace function hilos.es_gg() returns boolean
language sql stable set search_path = '' as $$ select hilos.mi_puesto() = 'gg' $$;

-- Los puestos por encima de uno dado, subiendo hasta la Gerencia General.
-- No incluye al puesto mismo.
create or replace function hilos.ancestros(p text) returns text[]
language sql stable security definer set search_path = hilos, public as $$
  with recursive arriba(id, superior, nivel) as (
    select pu.id, pu.superior, 0 from hilos.puestos pu where pu.id = p
    union all
    select pu.id, pu.superior, a.nivel + 1
      from hilos.puestos pu join arriba a on pu.id = a.superior
     where a.nivel < 20
  )
  select coalesce(array_agg(id) filter (where nivel > 0), '{}')::text[] from arriba
$$;

-- ------------------------------------------------- la regla, en un solo lugar
-- Verdadero si el puesto `yo` puede ver el documento descrito por los argumentos.
create or replace function hilos.puede_ver(
  yo text, mi_area text,
  v_puesto text, v_solicitante text, v_decision_de text, v_area text,
  v_confidencial boolean, v_seguidores text[], v_conf_visible text[]
) returns boolean
language sql stable security definer set search_path = hilos, public as $$
  select case
    when yo is null then false
    -- Un hilo confidencial lo ven solo las dos partes directas: quien lo pidió y
    -- quien lo ejecuta, más quien se agregue explícitamente. Gana sobre todo lo
    -- demás, incluida la jerarquía y la propia Gerencia General (decisión del
    -- 28 de noviembre de 2026). Para que la Gerencia General vuelva a verlos
    -- todos, basta mover esta rama debajo de la siguiente.
    when v_confidencial then
         v_puesto = yo or v_solicitante = yo or yo = any(v_conf_visible)
    when yo = 'gg' then true                    -- fuera de lo confidencial, ve todo
    else
         v_puesto = yo                                        -- 1. es mío
      or yo = any(hilos.ancestros(v_puesto))                  -- 1. cuelga de mí
      or v_solicitante = yo                                   -- 2. yo lo pedí
      or v_decision_de = yo                                   -- 3. espera mi decisión
      or yo = any(v_seguidores)                               -- 4. me sigue el tema
      or (v_puesto = 'gg' and v_area is not distinct from mi_area)  -- 6. tarea de la GG en mi área
  end
$$;

-- Quién puede editar: el responsable, el solicitante y la cadena hacia arriba.
create or replace function hilos.puede_editar(
  yo text, v_puesto text, v_solicitante text,
  v_confidencial boolean, v_conf_visible text[]
) returns boolean
language sql stable security definer set search_path = hilos, public as $$
  select case
    when yo is null then false
    when v_confidencial then
         v_puesto = yo or v_solicitante = yo or yo = any(v_conf_visible)
    when yo = 'gg' then true
    else v_puesto = yo
      or v_solicitante = yo
      or yo = any(hilos.ancestros(v_puesto))
  end
$$;

-- ------------------------------------------------------------------ políticas
alter table hilos.docs     enable row level security;
alter table hilos.puestos  enable row level security;
alter table hilos.personas enable row level security;
alter table hilos.bitacora enable row level security;

-- Catálogo del organigrama: lo lee cualquier persona activa; lo cambia la Gerencia General.
drop policy if exists puestos_lectura on hilos.puestos;
create policy puestos_lectura on hilos.puestos for select
  using (hilos.mi_puesto() is not null);
drop policy if exists puestos_escritura on hilos.puestos;
create policy puestos_escritura on hilos.puestos for all
  using (hilos.es_gg()) with check (hilos.es_gg());

-- Personas: cada quien se ve a sí misma; la Gerencia General las ve todas.
drop policy if exists personas_lectura on hilos.personas;
create policy personas_lectura on hilos.personas for select
  using (id = hilos.persona_actual() or hilos.es_gg());
drop policy if exists personas_escritura on hilos.personas;
create policy personas_escritura on hilos.personas for all
  using (hilos.es_gg()) with check (hilos.es_gg());

-- Bitácora: solo se lee, y solo la Gerencia General. Se escribe por disparador.
drop policy if exists bitacora_lectura on hilos.bitacora;
create policy bitacora_lectura on hilos.bitacora for select using (hilos.es_gg());

-- Documentos.
drop policy if exists docs_lectura on hilos.docs;
create policy docs_lectura on hilos.docs for select using (
  case coleccion
    when 'hilos' then hilos.puede_ver(
      hilos.mi_puesto(), hilos.mi_area(),
      puesto, solicitante, decision_de, area, confidencial, seguidores, conf_visible)
    -- El borrador es propuesta sin confirmar: solo lo ve quien lo pidió.
    when 'borrador' then hilos.mi_puesto() is not null
                     and (hilos.es_gg() or solicitante = hilos.mi_puesto())
    -- Publicación del lunes: hoy es solo la marca de que la corrida terminó
    -- ({fecha, generada}), sin resúmenes ni preguntas. No hay nada que proteger
    -- y la cabecera de la página la necesita, así que la lee cualquier persona activa.
    when 'publicaciones' then hilos.mi_puesto() is not null
    -- Registro de correos ya procesados: operativo, nadie más lo necesita.
    when 'ingesta' then hilos.es_gg()
    -- Catálogos y estado: los lee cualquier persona activa.
    else hilos.mi_puesto() is not null
  end
);

drop policy if exists docs_alta on hilos.docs;
create policy docs_alta on hilos.docs for insert with check (
  case coleccion
    when 'hilos'    then hilos.es_gg() or solicitante = hilos.mi_puesto() or puesto = hilos.mi_puesto()
    when 'borrador' then hilos.es_gg() or solicitante = hilos.mi_puesto()
    else hilos.es_gg()
  end
);

drop policy if exists docs_cambio on hilos.docs;
create policy docs_cambio on hilos.docs for update
  using (
    case coleccion
      when 'hilos' then hilos.puede_editar(hilos.mi_puesto(), puesto, solicitante, confidencial, conf_visible)
      when 'borrador' then hilos.es_gg() or solicitante = hilos.mi_puesto()
      else hilos.es_gg()
    end
  )
  with check (
    case coleccion
      when 'hilos' then hilos.puede_editar(hilos.mi_puesto(), puesto, solicitante, confidencial, conf_visible)
      when 'borrador' then hilos.es_gg() or solicitante = hilos.mi_puesto()
      else hilos.es_gg()
    end
  );

drop policy if exists docs_baja on hilos.docs;
create policy docs_baja on hilos.docs for delete using (
  case coleccion
    when 'borrador' then hilos.es_gg() or solicitante = hilos.mi_puesto()
    else hilos.es_gg()
  end
);

-- ------------------------------------------------- contexto mínimo del padre
-- Regla 5: quien tiene una subtarea ve de la tarea madre solo número, título,
-- puesto, estado y fecha. Si la madre es confidencial y no le corresponde,
-- ve "Hilo confidencial" en lugar del título. Nunca ve el detalle ni las
-- otras subtareas.
create or replace function hilos.contexto_padres()
returns table (hijo text, padre text, num int, titulo text, puesto text,
               estado_impl text, fecha_compromiso text)
language sql stable security definer set search_path = hilos, public as $$
  with yo as (select hilos.mi_puesto() as p, hilos.mi_area() as a),
  visibles as (
    select d.id, d.padre from hilos.docs d, yo
    where d.coleccion = 'hilos' and d.padre is not null
      and hilos.puede_ver(yo.p, yo.a, d.puesto, d.solicitante, d.decision_de,
                          d.area, d.confidencial, d.seguidores, d.conf_visible)
  )
  select v.id, p.id,
         (p.data->>'num')::int,
         case when p.confidencial
                and not hilos.puede_ver((select p from yo), (select a from yo), p.puesto,
                      p.solicitante, p.decision_de, p.area, p.confidencial,
                      p.seguidores, p.conf_visible)
              then 'Hilo confidencial' else p.data->>'titulo' end,
         p.puesto, p.data->>'estadoImpl', p.data->>'fechaCompromiso'
    from visibles v join hilos.docs p on p.coleccion = 'hilos' and p.id = v.padre
$$;

-- --------------------------------------------------------------- disparadores
drop trigger if exists docs_escritura on hilos.docs;
create trigger docs_escritura before insert or update on hilos.docs
  for each row execute function hilos.marcar_escritura();

drop trigger if exists docs_bitacora on hilos.docs;
create trigger docs_bitacora after insert or update or delete on hilos.docs
  for each row execute function hilos.anotar_bitacora();

-- ------------------------------------------------------------------ permisos
-- El rol `authenticated` es el que usa toda persona con sesión iniciada. No
-- recibe privilegios especiales: las políticas de arriba son las que mandan.
grant usage on schema hilos to authenticated;
grant select, insert, update, delete on hilos.docs, hilos.puestos, hilos.personas to authenticated;
grant select on hilos.bitacora to authenticated;
grant usage, select on all sequences in schema hilos to authenticated;
grant execute on all functions in schema hilos to authenticated;
