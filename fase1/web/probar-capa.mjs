/* Prueba de la capa de traducción contra el proyecto real.
 *
 * Verifica que los verbos que usa la página —get, set, update, delete, where,
 * orderBy, limit— hablen correctamente con la API. Trabaja sobre una colección
 * aparte, "pruebas", y la deja limpia al terminar: no toca hilos ni borrador.
 *
 * Uso:  node fase1/web/probar-capa.mjs
 * La llave la inyecta el proxy del ambiente; aquí no se escribe ninguna.
 */
import { createClient } from "@supabase/supabase-js";
import { crearDB } from "./hilos-db.js";

const URL = "https://whnssmszdajstyfnnigc.supabase.co";
const sb = createClient(URL, "no-usada-el-proxy-inyecta-la-llave", {
  auth: { persistSession: false, autoRefreshToken: false },
});
const db = crearDB(sb);

let fallas = 0;
const comprobar = (nombre, ok, detalle = "") => {
  console.log(`${ok ? "ok    " : "FALLA "} · ${nombre}${ok ? "" : "  → " + detalle}`);
  if (!ok) fallas++;
};

const id = "p-" + Date.now().toString(36);

try {
  // Lectura de datos que ya existen.
  const ingesta = await db.doc("estado/ingesta").get();
  comprobar("lee un documento existente", ingesta.exists && !!ingesta.data().ultimaCorrida);

  const hilos = await db.collection("hilos").limit(5).get();
  comprobar("lista una colección con tope", hilos.size === 5, `devolvió ${hilos.size}`);

  const pend = await db.collection("borrador").where("estado", "==", "pendiente").limit(3).get();
  comprobar("filtra por un campo del JSON",
    pend.docs.every((d) => d.data().estado === "pendiente"));

  const pub = await db.collection("publicaciones").orderBy("fecha", "desc").limit(1).get();
  comprobar("ordena y toma el más reciente", pub.docs[0]?.data().fecha === "2026-11-23",
    pub.docs[0]?.data().fecha);

  const noExiste = await db.doc("hilos/no-existe-jamas").get();
  comprobar("un documento ausente no es un error", !noExiste.exists);

  // Escritura, sobre una colección de prueba.
  await db.doc(`pruebas/${id}`).set({ titulo: "uno", n: 1 });
  const uno = await db.doc(`pruebas/${id}`).get();
  comprobar("set crea el documento", uno.exists && uno.data().titulo === "uno");
  comprobar("la versión arranca en 1", uno.version === 1, String(uno.version));

  await db.doc(`pruebas/${id}`).update({ n: 2 });
  const dos = await db.doc(`pruebas/${id}`).get();
  comprobar("update fusiona y conserva lo demás",
    dos.data().n === 2 && dos.data().titulo === "uno", JSON.stringify(dos.data()));
  comprobar("la versión sube sola", dos.version === 2, String(dos.version));

  await db.doc(`pruebas/${id}`).set({ titulo: "dos" });
  const tres = await db.doc(`pruebas/${id}`).get();
  comprobar("set reemplaza el documento entero", tres.data().n === undefined);

  let falló = false;
  try { await db.doc("pruebas/no-existe").update({ x: 1 }); } catch { falló = true; }
  comprobar("update de algo inexistente avisa", falló);

  await db.doc(`pruebas/${id}`).delete();
  comprobar("delete borra", !(await db.doc(`pruebas/${id}`).get()).exists);

  const ctx = await db.contextoPadres();
  comprobar("la función de contexto de las madres responde", Array.isArray(ctx));
} finally {
  await db.doc(`pruebas/${id}`).delete().catch(() => {});
}

console.log(`\n${fallas ? fallas + " prueba(s) en rojo" : "todas las pruebas pasan"}`);
process.exit(fallas ? 1 : 0);
