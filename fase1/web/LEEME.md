# HILOS · Fase 1 · La página sobre Supabase

## `hilos-db.js` · capa de traducción

Ofrece los mismos verbos que daba `claude.use("db")` en el artefacto, sobre Supabase. La página de HILOS habla con la base por 42 puntos y todos usan esa forma, así que la interfaz no cambia ni una línea.

```js
const sb = createClient(URL, llavePublicable);
const db = crearDB(sb);
await db.doc("hilos/h-123").update({ estadoImpl: "en_proceso" });
db.collection("borrador").where("estado", "==", "pendiente").onSnapshot(pintar);
```

No filtra nada por puesto, a propósito: eso lo decide la seguridad por fila de la base. Si esta capa se equivoca, lo peor que puede pasar es que alguien vea de menos, nunca de más.

## `probar-capa.mjs` · prueba contra el proyecto real

13 comprobaciones de los verbos que usa la página: leer, listar con tope, filtrar por un campo del JSON, ordenar, el documento ausente que no es error, crear, fusionar, reemplazar, borrar, el aviso al actualizar algo inexistente, y la función de contexto de las tareas madre. Trabaja sobre una colección aparte y la deja limpia.

```bash
npm install @supabase/supabase-js@2.58.0
NODE_USE_ENV_PROXY=1 node probar-capa.mjs
```

`NODE_USE_ENV_PROXY=1` hace falta solo dentro del contenedor de Claude: el `fetch` de Node no usa el proxy del ambiente por omisión. En un navegador no aplica.

## Lo que falta para que la página corra

1. Reemplazar en `fase0/hilos.html` el arranque que llama a `claude.use("db")` por `crearDB(createClient(...))`. Son las líneas 1250-1260; el resto del archivo no se toca.
2. Inicio de sesión con Microsoft 365 (hito 4).
3. Servir la página como sitio estático e instalable en el celular.

## Una limitación de las pruebas, dicha con claridad

Desde el contenedor de Claude **no se puede probar la seguridad por fila contra la API**: el proxy del ambiente inyecta la llave de servicio en todas las llamadas al proyecto y sobrescribe la sesión de cada usuario, así que toda consulta sale con privilegios máximos. Por eso la verificación por puesto se hace suplantando el rol y los claims en la base, que es exactamente lo que hace PostgREST con un JWT. La prueba definitiva por la API ocurre cuando la página corra en un navegador.
