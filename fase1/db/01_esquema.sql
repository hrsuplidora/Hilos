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
