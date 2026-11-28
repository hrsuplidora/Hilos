/* HILOS · Fase 1 · Capa de traducción
 *
 * La página de HILOS habla con la base por 42 puntos, todos de la misma forma:
 *   db.doc("hilos/h-123").get() / .set(d) / .update(p) / .delete() / .onSnapshot(fn)
 *   db.collection("hilos").where(c,op,v).orderBy(c,dir).limit(n).onSnapshot(fn)
 * Eso es lo que ofrecía claude.use("db"). Este archivo ofrece exactamente lo mismo
 * sobre Supabase, para que la página no cambie ni una línea de su interfaz.
 *
 * Los documentos viven en la tabla hilos.docs (coleccion, id, data jsonb). La
 * seguridad por fila de la base decide qué devuelve cada consulta: aquí no se
 * filtra nada por puesto, a propósito. Si esta capa se equivoca, lo peor que
 * puede pasar es que alguien vea de menos, nunca de más.
 *
 * Uso:
 *   const db = crearDB(supabase);          // supabase = createClient(url, anonKey)
 *   const d  = await db.doc("estado/ingesta").get();
 */

const ESQUEMA = "hilos";
const TABLA = "docs";

/* Las rutas de la página son "coleccion" o "coleccion/id". Nada más profundo. */
function partir(ruta) {
  const p = String(ruta).split("/").filter(Boolean);
  if (p.length === 1) return { coleccion: p[0], id: null };
  if (p.length === 2) return { coleccion: p[0], id: p[1] };
  throw new TypeError(`Ruta no soportada: "${ruta}". Se esperaba "coleccion" o "coleccion/id".`);
}

/* Misma forma de respuesta que daba claude.use("db"). */
function aDoc(fila, id) {
  const existe = !!fila;
  return {
    id: fila ? fila.id : id,
    exists: existe,
    data: () => (existe ? fila.data : undefined),
    version: existe ? fila.version : 0,
    metadata: { fromCache: false, hasPendingWrites: false },
  };
}

const OPS = { "==": "eq", "!=": "neq", "<": "lt", "<=": "lte", ">": "gt", ">=": "gte" };

/* Un campo del JSON se consulta como data->>campo; los derivados tienen columna propia. */
const COLUMNA = { estado: "data->>estado", fecha: "data->>fecha" };
function col(campo) {
  return COLUMNA[campo] || `data->>${campo}`;
}

export function crearDB(sb, opciones = {}) {
  const esquema = opciones.esquema || ESQUEMA;
  const tabla = opciones.tabla || TABLA;
  const base = () => sb.schema(esquema).from(tabla);
  /* Cuántos milisegundos esperar antes de avisar que la base no responde. */
  const limiteCarga = opciones.limiteCarga ?? 10000;

  function consulta(coleccion, filtros = [], orden = null, tope = null) {
    const query = {
      where(campo, op, valor) {
        if (!OPS[op]) throw new TypeError(`Operador no soportado: ${op}`);
        return consulta(coleccion, [...filtros, [campo, op, valor]], orden, tope);
      },
      orderBy(campo, dir = "asc") {
        return consulta(coleccion, filtros, [campo, dir], tope);
      },
      limit(n) {
        return consulta(coleccion, filtros, orden, n);
      },
      armar() {
        let q = base().select("id,data,version").eq("coleccion", coleccion);
        for (const [campo, op, valor] of filtros) q = q[OPS[op]](col(campo), valor);
        if (orden) q = q.order(col(orden[0]), { ascending: orden[1] !== "desc" });
        if (tope) q = q.limit(tope);
        return q;
      },
      async get() {
        const { data, error } = await query.armar();
        if (error) throw error;
        const docs = data.map((f) => aDoc(f, f.id));
        return { docs, size: docs.length, empty: !docs.length, docChanges: () => [],
                 metadata: { fromCache: false, hasPendingWrites: false } };
      },
      /* Una sola suscripción por consulta: primero el estado actual, después cada
         cambio. El servidor solo manda las filas que esta persona puede leer. */
      onSnapshot(siguiente, alFallar) {
        let vivo = true;
        const avisar = setTimeout(() => {
          if (vivo && alFallar) alFallar({ code: "unavailable", message: "La base no responde todavía." });
        }, limiteCarga);
        const entregar = async () => {
          try {
            const snap = await query.get();
            if (!vivo) return;
            clearTimeout(avisar);
            siguiente(snap);
          } catch (e) {
            if (vivo && alFallar) alFallar(e);
          }
        };
        entregar();
        const canal = sb
          .channel(`docs:${coleccion}:${Math.random().toString(36).slice(2)}`)
          .on("postgres_changes",
              { event: "*", schema: esquema, table: tabla, filter: `coleccion=eq.${coleccion}` },
              entregar)
          .subscribe();
        return () => { vivo = false; clearTimeout(avisar); sb.removeChannel(canal); };
      },
    };
    return query;
  }

  function documento(coleccion, id) {
    return {
      id,
      path: `${coleccion}/${id}`,
      async get() {
        const { data, error } = await base()
          .select("id,data,version").eq("coleccion", coleccion).eq("id", id).maybeSingle();
        if (error) throw error;
        return aDoc(data, id);
      },
      /* Reemplaza el documento entero, como el set del artefacto. */
      async set(datos) {
        const { error } = await base()
          .upsert({ coleccion, id, data: datos }, { onConflict: "coleccion,id" });
        if (error) throw error;
      },
      /* Fusiona campos. Va por función de la base porque PostgREST no sabe
         hacer `data || patch` en un update. */
      async update(parche) {
        const { data, error } = await sb.schema(esquema)
          .rpc("fusionar", { p_coleccion: coleccion, p_id: id, p_patch: parche });
        if (error) throw error;
        if (!data || !data.length) {
          /* Ni existe, ni esta persona puede cambiarlo: la base no distingue, a propósito. */
          const e = new Error(`No se pudo actualizar ${coleccion}/${id}.`);
          e.code = "invalid_argument";
          throw e;
        }
      },
      async delete() {
        const { error } = await base().delete().eq("coleccion", coleccion).eq("id", id);
        if (error) throw error;
      },
      onSnapshot(siguiente, alFallar) {
        let vivo = true;
        const entregar = async () => {
          try { const d = await documento(coleccion, id).get(); if (vivo) siguiente(d); }
          catch (e) { if (vivo && alFallar) alFallar(e); }
        };
        entregar();
        const canal = sb
          .channel(`doc:${coleccion}:${id}:${Math.random().toString(36).slice(2)}`)
          .on("postgres_changes",
              { event: "*", schema: esquema, table: tabla, filter: `id=eq.${id}` },
              entregar)
          .subscribe();
        return () => { vivo = false; sb.removeChannel(canal); };
      },
    };
  }

  return {
    doc(ruta) {
      const { coleccion, id } = partir(ruta);
      if (!id) throw new TypeError(`"${ruta}" es una colección, no un documento.`);
      return documento(coleccion, id);
    },
    collection(ruta) {
      const { coleccion, id } = partir(ruta);
      if (id) throw new TypeError(`"${ruta}" es un documento, no una colección.`);
      const q = consulta(coleccion);
      q.doc = (docId) => documento(coleccion, docId);
      return q;
    },
    /* Las funciones propias de la base que la página necesita. */
    async contextoPadres() {
      const { data, error } = await sb.schema(esquema).rpc("contexto_padres");
      if (error) throw error;
      return data;
    },
  };
}
