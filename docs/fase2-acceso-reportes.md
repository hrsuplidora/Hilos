# HILOS · Fase 2 · Acceso de los reportes directos

Documento de decisión para la Gerencia General. 27 de noviembre de 2026, ampliado el mismo día con las respuestas de la Gerencia General.

Marcas: **[H]** hecho verificado en esta sesión · **[S]** supuesto o dato por verificar · **[D]** decisión tomada.

## 1. Alcance acordado **[D]**

1. Cada reporte directo ve y gestiona las tareas bajo su responsabilidad, y anota avances antes del 1:1.
2. Cada reporte directo ve y gestiona las tareas de sus reportes.
3. **HILOS también lee los correos de los cuatro reportes directos**, para darles el mismo recurso de seguimiento que hoy tiene la Gerencia General. Cinco buzones en total.
4. Por ahora solo entran los cuatro reportes directos. El nivel 3 (Almacén, Manufactura, SIG, Mercadeo, Diseño, Ventas) queda para después.
5. Los reportes ven **completas** las tareas cuyo responsable es la Gerencia General y que tocan su área: si la Gerencia les debe algo, también les rinde cuentas.
6. Credenciales de acceso seguras.

El punto 3 es el que más cambia el diseño, y por eso esta decisión tiene **dos ejes independientes**, no uno:

- **Eje 1 — dónde viven los datos y los permisos:** artefacto de Claude, Knack o aplicación propia.
- **Eje 2 — quién tiene la llave de los buzones:** delegación a la cuenta de la Gerencia General, la cuenta de cada persona, o una aplicación de servicio registrada en Entra.

Se pueden combinar casi en cualquier orden. Confundirlos es lo que hace que la decisión parezca más grande de lo que es.

## 2. Hallazgos verificados

### 2.1 La base de datos del artefacto no admite permisos por fila **[H]**

Verifiqué el contrato de la base de datos de los artefactos de Claude (runtime 0.2.99). Los permisos se declaran por ruta y por nivel de uso compartido: `view`, `interact`, `admin`, `owner`, más el subárbol privado de cada persona. **No hay permiso por fila, por persona ni por jerarquía.**

Compartir la página actual con los cuatro reportes, con el nivel mínimo que les permite escribir, les da acceso de lectura a los 196 hilos completos, confidenciales incluidos. Hoy hay hilos con el nombre de una colaboradora y su incapacidad (#194). Filtrar en pantalla no protege: el dato viaja al navegador.

Con el punto 3 del alcance esto empeora de golpe. Si HILOS lee el buzón `recursoshumanos@`, cada incapacidad, cada tema disciplinario y cada conversación de salarios entra a la base como hilo. En una base sin permisos por fila, eso queda a la vista de los otros tres gerentes.

**Conclusión: el camino del artefacto queda descartado.** No por comodidad, sino porque no hay forma de cumplir la regla de confidencialidad.

### 2.2 El conector de Microsoft 365 sí puede leer otros buzones **[H]**

La búsqueda de correo del conector acepta el parámetro `mailboxOwnerEmail`, y el permiso `Mail.Read.Shared` está concedido hoy a la cuenta de la Gerencia General. Es decir: si a `jmunoz@` se le da acceso delegado sobre los buzones de los cuatro reportes, **las rutinas actuales de Claude podrían leer los cinco buzones sin construir nada nuevo**.

Eso es técnicamente posible. Si es conveniente, es otra discusión: §4.

### 2.3 El conector tiene hoy permisos de escritura sobre el correo **[H]**

Los permisos concedidos hoy incluyen `Mail.ReadWrite` y `Mail.Send`, además de `Mail.Read`. La propuesta y `fase0/RUTINA.md` dicen que el conector quedó en solo lectura y que no se aprobó `Mail.ReadWrite`; eso ya no es cierto, o nunca lo fue del todo.

En la práctica el buzón no se ha tocado porque las rutinas tienen prohibido escribir, pero **la barrera es procedimental, no técnica**: hoy una sesión de Claude con ese conector puede enviar correo desde su cuenta. Conviene revisarlo en Entra y decidir si se recorta. Es un pendiente de seguridad independiente de esta fase.

## 3. Eje 1 · Dónde viven los datos y los permisos

### Hallazgo que reordena las opciones **[H]**

Revisé cómo está escrita la página actual (1.263 líneas). Toda su conversación con la base de datos pasa por **42 puntos**, todos de la misma forma: `db.doc(ruta).set/update/delete` y seis suscripciones `onSnapshot` en el arranque. Las otras ~1.200 líneas son interfaz y lógica de presentación que no saben ni les importa de dónde vienen los datos.

Eso significa que **la página actual es portable casi tal cual a otra base de datos**. Basta escribir una capa de traducción de unas cien líneas que implemente esos mismos verbos contra la base nueva. No hay que reescribir el front end: la edición en la fila, los colores por estado, las subtareas bajo su madre, la bitácora del 1:1 y la vista de Publicación se conservan como están.

Esto invalida el estimado de 8–12 semanas que di antes para la Fase 1. Ese número suponía reescribir la interfaz en Next.js. No hace falta.

### A. Artefacto espejo — descartado

Un artefacto por gerencia, sincronizado desde el suyo. Descartado porque la base de los artefactos no admite permisos por fila (§2.1), y con la lectura del buzón de RRHH eso expone datos de salud y disciplinarios a los otros tres gerentes. Además deja dos copias de la verdad, cuesta un asiento de Claude por persona (USD 100–120 al mes, ₡50.700–60.800) **[S]** y lo deja a usted administrando la sincronización.

### B. Knack — descartado por la Gerencia General **[D]**

Resuelve los permisos por registro y no agrega proveedor nuevo, pero su constructor de pantallas es rígido comparado con la página actual, que está muy afinada. La Gerencia General descartó la opción el 27 de noviembre por esa razón. Queda documentada con su argumento: era el camino más barato en administración, no en experiencia de uso.

El mismo argumento descarta a sus parientes: Power Apps (su base, Dataverse, sí tiene seguridad jerárquica nativa, pero el constructor es más rígido que Knack), Retool y Airtable con Softr. Airtable además no ofrece permisos por fila fuera de su plan Enterprise **[S]**.

### C. Supabase con la página actual — recomendada

La página que ya existe, servida como sitio estático, hablando con Supabase en lugar de con la base de los artefactos.

Cómo queda cada pieza:

| Pieza | Hoy | Propuesto |
|---|---|---|
| Interfaz | Página de 1.263 líneas en el artefacto | **La misma página**, servida como sitio estático e instalable en el celular (PWA) |
| Capa de datos | `claude.use("db")` | Capa de traducción de ~100 líneas sobre `supabase-js`, con los mismos verbos |
| Base | Base del artefacto, sin permisos por fila | PostgreSQL con seguridad por fila |
| Identidad | Dueño del artefacto | Inicio de sesión con la cuenta Microsoft 365 de la empresa (Entra), MFA de Entra |
| Tiempo real | `onSnapshot` | Realtime de Supabase, mismo comportamiento |
| Ingesta | Rutinas de Claude leyendo su buzón | Igual al inicio; después, función programada con la aplicación de servicio (§4) |

La estructura de datos puede conservar la forma actual: una tabla de documentos con `coleccion`, `id` y el contenido en JSON, más columnas derivadas para los campos que gobiernan los permisos (`puesto`, `solicitante`, `confidencial`, `visible_para`). Así la capa de traducción queda trivial y la regla de visibilidad de §6 se escribe **una sola vez**, como política de la base, y se aplica a todo: a la página, a las rutinas y a cualquier cosa que se conecte después. Eso es exactamente lo que la base del artefacto no puede hacer.

A favor:

- Se conserva el front end que ya funciona y que el equipo de la Gerencia General conoce.
- Permisos por fila de verdad, escritos una vez.
- SSO con Microsoft 365: sin contraseña nueva, y la baja en Entra corta el acceso el mismo día.
- La ingesta puede salir de la suscripción de Claude y pasar a la Claude API en lote, 50% más barata, sin topar límites de uso.
- Escala al nivel 3 y a la organización completa sin rediseño. Es la Fase 1 de la propuesta, no un paso intermedio.
- Costo bajo: Supabase Pro USD 25 al mes (₡12.700) **[S]**; alojamiento estático en Cloudflare Pages, sin costo. Más el consumo de IA.

En contra, dicho sin adorno:

- Son dos servicios nuevos a nombre de la empresa (Supabase y el alojamiento) más la cuenta de Claude API, con sus accesos de respaldo y su facturación. Administración que hoy no existe.
- La capa de traducción es código nuevo: si se equivoca, los síntomas son datos que no se guardan. Hay que probarla antes de migrar.
- Las políticas de seguridad por fila hay que probarlas con cuentas de prueba de cada nivel. Un error ahí es una fuga, no una molestia.
- Supabase y Cloudflare son proveedores fuera de Costa Rica, con los datos personales que eso implica. Conviene mencionarlo en la política de tratamiento de datos.

Plazo estimado **[S]**: 2–3 semanas para tener la página corriendo sobre Supabase con los cuatro usuarios y los permisos aplicados. El detalle por etapas, en §9.

### Recomendación del eje 1

**C.** Con el hallazgo de la portabilidad, es a la vez la opción más robusta y una de las más rápidas. Deja de ser "el destino a dos o tres meses" para ser el siguiente paso.

## 4. Eje 2 · Quién tiene la llave de los buzones

Esta es la decisión que su punto 3 abre, y pesa más que la del eje 1, porque es la que tiene consecuencias laborales.

### i. Delegación a la cuenta de la Gerencia General

A `jmunoz@` se le da acceso delegado sobre los cuatro buzones y las rutinas actuales los leen con `mailboxOwnerEmail`. **[H]** Técnicamente funciona hoy, sin construir nada.

Implicaciones:

- Usted queda con acceso de lectura **a todo** el correo de sus cuatro reportes, no solo a lo que HILOS procesa: lo personal, los temas que RRHH maneja sobre usted mismo, una queja contra usted, una consulta legal de un colaborador. No es lo que usted quiere, pero es lo que la delegación concede.
- Frente a un reclamo laboral, la pregunta no será qué leyó HILOS sino qué podía leer usted. La respuesta sería "todo".
- Lo vuelve a usted el punto único de acceso: si su cuenta se desactiva, la ingesta de los cinco buzones se cae.
- Es la opción más rápida y la de menor costo.

### ii. Cada persona lee su propio buzón

Cada reporte tiene su asiento de Claude, conecta su propio Microsoft 365 y una rutina en su sesión lee **su** correo y escribe en la base común.

Implicaciones:

- Nadie lee el correo de nadie. Es la opción más limpia en lo laboral.
- Costo de asientos: USD 100–120 al mes (₡50.700–60.800) **[S]**.
- **Rompe la barrera anti-duplicados.** El diseño de §4bis depende de que una sola tarea lea todos los buzones en orden contra un registro único. Con cinco sesiones leyendo en paralelo, el mismo correo interno entra dos veces (el enviado de uno es el recibido de otro) y se crean hilos duplicados. Hay arreglo, pero es trabajo adicional y frágil.
- Cinco puntos de falla: basta que alguien desconecte su conector para que su seguimiento deje de alimentarse, probablemente sin que nadie lo note.

### iii. Aplicación de servicio registrada en Entra

Una aplicación de HR Suplidora con permiso de solo lectura, limitada por RBAC a los cinco buzones autorizados, con autenticación por certificado. Es lo que dice §6 de la propuesta.

Implicaciones:

- **Ninguna persona tiene la llave.** La tiene la empresa, el acceso está limitado a los buzones autorizados y queda registrado. Es la respuesta correcta a un reclamo laboral y a una auditoría.
- Sobrevive a cualquier salida, la suya incluida.
- Requiere un servicio que la use, porque el conector de Claude no puede autenticarse así. Eso significa el camino C, o un pequeño proceso programado aparte si se queda en Knack.
- Administración de certificados y rotación. Es trabajo de infraestructura real, no de configuración.

### Recomendación del eje 2

**Empezar en (i) con límite de tiempo y pasar a (iii).** Concretamente: la delegación se habilita solo para el piloto y la apertura inicial, con fecha de corte escrita, y la aplicación de servicio se registra en paralelo. Si la empresa va a leer el correo de su gente de forma permanente, la llave no puede ser de una persona.

Y antes de leer un solo correo de ellos, lo que sigue en §5.

## 5. Lo laboral, que no es un trámite

Leer el correo corporativo de los colaboradores con una herramienta automática es monitoreo. En Costa Rica eso exige, como mínimo:

- Que esté previsto en el reglamento interno de trabajo o en una política escrita de uso de medios electrónicos.
- **Comunicación previa, clara y comprobable** a cada persona: qué se lee, con qué finalidad, qué se guarda, quién lo ve y por cuánto tiempo. Previa, no el mismo día.
- Finalidad limitada al seguimiento de compromisos de trabajo, no a evaluar conducta ni a fiscalizar.
- Trato de datos personales conforme a la Ley 8968, porque los hilos de RRHH contienen datos sensibles (salud, incapacidades).

Esto **requiere criterio de un abogado laboralista** antes del arranque, y la redacción debe hacerla RRHH. No lo sustituyo yo, y no es un paso que se pueda hacer después para regularizar.

Regla técnica que conviene fijar de una vez: **todo hilo originado en el buzón `recursoshumanos@` nace confidencial por defecto**, y es RRHH quien lo desmarca. Es más barato desmarcar de más que filtrar de menos.

## 6. Regla de visibilidad (vale para cualquier plataforma)

Una persona que ocupa el puesto P ve el hilo H si se cumple al menos una:

1. `H.puesto` es P, o es un puesto que cuelga de P en la cadena de mando.
2. `H.solicitante` es P. Cubre el caso de Carla pidiéndole algo a Jeffry: Carla lo ve aunque Jeffry no le reporte.
3. `H.decisionDe` es P.
4. P está en `H.seguidores`.
5. H es subtarea de un hilo que P ve: ve la subtarea completa y del padre solo número, título, puesto, estado y fecha.
6. `H.puesto` es `gg` y `H.area` es el área de P. **[D]** Las ve completas.

Y no la ve si `H.confidencial` es verdadero, salvo que sea la Gerencia General, el puesto responsable, o un puesto agregado en `H.confidencialVisiblePara`. La confidencialidad gana sobre todo lo anterior, incluida la jerarquía.

Editar: el responsable, el solicitante y la cadena hacia arriba.

## 7. Cambios al modelo de datos

| Cambio | Por qué |
|---|---|
| `solicitante` en cada hilo | Hoy no existe: todo se asume pedido por la Gerencia General. Sin él, la regla 2 no se evalúa y Carla no ve lo que ella pidió. Hay que llenarlo en los 196 hilos: por omisión `gg`, corrigiendo a mano los que no lo sean |
| `seguidores` y `confidencialVisiblePara` | Regla 4 y la excepción de confidencialidad |
| `visiblePara`, calculado | Lista de puestos con derecho a ver el hilo, recalculada cuando cambia el responsable, el solicitante o la cadena de mando. Es lo que permite el filtro por registro en Knack |
| Tabla de personas, separada de puestos | Los hilos son del puesto; el login y la evaluación son de la persona |
| `buzonOrigen` en cada hilo | De cuál de los cinco buzones salió. Necesario para la regla de confidencialidad por defecto de RRHH y para auditar |
| Bitácora de cambios con autor | Hoy `historial` es texto libre sin autor. Con cinco usuarios hay que registrar quién cambió qué. Es lo que sostiene la evaluación si alguna vez se cuestiona |
| Registro único de correos procesados | Ya existe (`ingesta/{mes}`). Con cinco buzones es la pieza que evita duplicados y no puede partirse por buzón |
| Decidir qué pasa con `sesiones` | La bitácora del 1:1 que usted escribe puede tener apreciaciones suyas no pensadas para que el reporte las lea **[D pendiente]** |

## 8. Identidad y credenciales

Inicio de sesión con la cuenta de Microsoft 365 vía SSO, no usuario y clave propios: no hay contraseña nueva, y el día que alguien sale se desactiva en Entra y pierde HILOS en el mismo acto.

Por verificar **[S]**: que el plan de Knack incluya SSO y que las licencias de Microsoft 365 permitan registrar una aplicación SAML/OAuth2 propia.

Si no está disponible: cuenta en Knack con correo corporativo, contraseña propia, 2FA obligatoria para toda la aplicación y procedimiento escrito de baja el mismo día de la salida, a cargo de RRHH.

Nadie comparte cuenta. Las cuentas de rol (`bodega@`, `produccion@`, `ventas1-4@`) sirven para asociar correos a puestos, no para iniciar sesión.

## 9. Pasos

Tres etapas, con valor entregado al final de cada una.

### Etapa 1 · La herramienta sobre Supabase, solo para usted (2–3 semanas)

0. **Recuperar el código.** Hecho el 27 de noviembre.
1. **Crear las cuentas a nombre de HR Suplidora:** Supabase, Cloudflare Pages y Claude API, con los responsables de §8 de la propuesta (titular y respaldo). Sin esto no arranca nada.
2. **Depurar datos (3–5 días, con usted):** llenar `solicitante` en los 196 hilos; revisar uno por uno los confidenciales; resolver "Ejecutivos de Ventas", que hoy agrupa cuatro correos en un puesto sin ocupante **[H]**, y los puestos `info` y `ventas` sin ocupante; confirmar la cadena de mando.
3. **Montar la base:** estructura, columnas derivadas y políticas de seguridad por fila con la regla de §6.
4. **Capa de traducción y SSO:** la página actual, sin cambios de interfaz, hablando con Supabase y con inicio de sesión de Microsoft 365.
5. **Migrar** los 196 hilos, 15 proyectos, 13 puestos y las áreas. El artefacto queda congelado como respaldo dos semanas.
6. **Reapuntar las rutinas de Claude.** Siguen leyendo su buzón en solo lectura y escriben ahora contra Supabase. La llave de escritura va como variable de entorno de la sesión, **nunca en el texto de la rutina**, que queda guardado y a la vista.
7. **Probar los permisos con cuentas de prueba** de cada nivel, antes de que entre nadie.

Al cerrar la etapa 1 usted tiene la misma herramienta de hoy, con la base lista para abrirse.

### Etapa 2 · Apertura a los cuatro (2 semanas)

8. **Política de uso y criterio legal.** RRHH redacta, abogado laboralista revisa, se comunica a los cuatro. Bloquea la etapa 3, conviene arrancarla desde la etapa 1.
9. **Piloto con Operaciones, dos semanas.** Jeffry es el administrador de respaldo y tiene reportes propios, así que prueba los dos niveles. Criterio de paso: entra solo, no ve nada que no deba ver, y llega al 1:1 con su lista al día sin que usted se la pida.
10. **Apertura a los cuatro.** Capacitación de 30 minutos por persona.

### Etapa 3 · La lectura de sus buzones (2–3 semanas)

11. **Registrar la aplicación de servicio en Entra**, solo lectura, limitada por RBAC a los cinco buzones, con autenticación por certificado.
12. **Mover la ingesta a una función programada** que use esa aplicación y la Claude API en lote. El procedimiento ya está escrito en `fase0/RUTINA.md`: pasa de ser instrucción de una rutina a ser el prompt de la función.
13. **Encender los buzones de uno en uno**, una semana cada uno, revisando duplicados y falsos positivos. El de RRHH de último, con la regla de confidencial por defecto.
14. **Retirar la delegación** sobre los buzones y revisar los permisos del conector en Entra (§2.3).

### Después

15. **Que funcione sin usted:** administrador de respaldo con acceso pleno, alta y baja de usuarios en manos de RRHH, respaldo semanal exportable, documentación en `docs/operacion.md`. Mientras este paso no cierre, la herramienta depende de usted.
16. **Nivel 3**, cuando los cuatro lleven cuatro semanas usándola.

### Costo mensual al cerrar la etapa 3 **[S]**

| Rubro | USD | CRC |
|---|---|---|
| Supabase Pro | 25 | ₡12.700 |
| Alojamiento estático (Cloudflare Pages) | 0 | ₡0 |
| Claude API, cinco buzones en lote | 50–150 | ₡25.400–76.100 |
| **Total** | **75–175** | **₡38.000–88.800** |

Tipo de cambio de referencia ₡507 por USD, el de la propuesta de octubre **[S]**; hay que actualizarlo. Una variación de ₡20 mueve el total entre ₡1.500 y ₡3.500 al mes. Es gasto en dólares contra ingresos en colones: si el colón se deprecia, sube sin que nadie decida nada.

Comparación: el camino del artefacto espejo costaba USD 100–120 al mes solo en asientos de Claude, sin resolver los permisos.

## 10. Riesgos

| Riesgo | Mitigación |
|---|---|
| Un error de permisos expone un hilo confidencial | Probar con cuentas de prueba antes de migrar; confidencial por defecto en lo que venga de RRHH; registrar accesos |
| El monitoreo de correo se cuestiona legalmente | Paso 1 cerrado antes del paso 9. Criterio de abogado laboralista |
| La ingesta de cinco buzones topa con los límites de la suscripción y falla en silencio | Aviso al celular en cada fallo, que ya existe; escalonar por buzón; si se repite, mover la ingesta a la Claude API |
| Duplicados al leer cinco buzones | Registro único de correos procesados, una sola rutina en orden. No partir el registro por buzón |
| Las pantallas de Knack resultan incómodas y baja la adopción | El piloto de dos semanas existe para abortar a tiempo y pasar al camino C |
| La herramienta se percibe como vigilancia | Criterios y finalidad comunicados antes, iguales para todos. Que la primera semana la use usted para rendir cuentas de **sus** tareas, no para cobrar las de ellos |
| Usted deja de revisar y la base se desactualiza | La rendición de cuentas en el 1:1 es el control |

## 11. Preguntas abiertas

Respondidas el 27 de noviembre: plataforma pendiente de su visto bueno; plan de Knack se revisa después; alcance incluye los cinco buzones; solo reportes directos; tareas de la Gerencia General visibles completas.

Pendientes:

1. ¿Confirma el camino B (Knack) y el eje 2 empezando por delegación con fecha de corte?
2. ¿Quién puede marcar un hilo como confidencial: solo usted, también RRHH, cada gerente en su área?
3. La bitácora de sesiones del 1:1 que usted escribe, ¿la ve el reporte o queda privada suya?
4. ¿La persona evaluada ve su propia evaluación de entrega y ejecución? ¿Los gerentes evalúan a sus reportes dentro de HILOS en esta fase?
5. ¿Los reportes pueden crear hilos y asignárselos a sus reportes, o solo gestionar lo existente?
6. ¿Pueden cambiar la fecha comprometida de un hilo que usted les asignó, o requiere su visto bueno? ¿Pueden descartar un hilo?
7. ¿Cada reporte recibe su propia publicación del lunes y su propio borrador de temas detectados? Con sus buzones leídos, lo natural es que sí.
8. ¿Se mantiene el correo "Seguimiento HILOS" de copiar y pegar, o se retira cuando ellos tengan acceso?
9. ¿Quién es el administrador de respaldo con acceso pleno? La propuesta dice Gerencia de Operaciones.
10. ¿Techo de gasto mensual adicional?
11. "Ejecutivos de Ventas" es hoy un puesto con cuatro correos y sin ocupante. ¿Se separa en cuatro, o son cuatro personas en un puesto? No bloquea esta fase, pero sí el nivel 3.
