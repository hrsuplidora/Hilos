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

### A. Artefacto espejo — descartado

La idea era un artefacto por gerencia, con solo las tareas de esa rama, sincronizado desde el suyo por una rutina.

Implicaciones:

- La frontera de seguridad sería a quién se comparte cada página, no una regla de la base. Dentro de cada espejo todos ven todo, así que la confidencialidad del buzón de RRHH no se puede sostener.
- Dos copias de la verdad. Si usted cambia una fecha en el maestro y Carla la cambia en su espejo en la misma noche, la sincronización resuelve por última escritura y alguien pierde su cambio sin enterarse.
- Cada reporte necesitaría un asiento de Claude Teams: USD 25–30 por persona al mes **[S]**, unos USD 100–120 (₡50.700–60.800) por los cuatro.
- Lo deja a usted de administrador de la sincronización. Cada falla nocturna es una llamada a usted.

Con el alcance acordado no es viable. Lo dejo documentado para que no vuelva a aparecer como atajo.

### B. Knack — recomendado

Una aplicación nueva en el Knack de la empresa, con la lógica de HILOS. Las rutinas de Claude siguen leyendo correo y escribiendo, ahora contra Knack por su API.

Qué implica a favor:

- **Permisos reales por registro.** Cada hilo se conecta al conjunto de puestos con derecho a verlo, y Knack filtra por el usuario conectado. Un gerente no puede ver lo que no le toca, ni con herramientas de desarrollador.
- **Cuentas por persona, roles y 2FA**, con la posibilidad de SSO según el plan.
- **No agrega herramienta nueva al equipo.** Ya entran a Knack todos los días para el SGD: no hay contraseña nueva ni curva de aprendizaje de plataforma, solo de pantallas.
- **No agrega proveedor nuevo que facturar, vigilar y heredar.** Para su objetivo de que la empresa opere sin usted, esto pesa más que cualquier ventaja técnica.
- **No requiere construir un servicio propio.** La ingesta sigue siendo una rutina de Claude, como hoy.
- El costo adicional probablemente sea cero o cercano a cero, según el cupo de registros del plan vigente.

Qué implica en contra, dicho sin adorno:

- **Las pantallas de Knack son más rígidas que la página actual.** La página de hoy está muy afinada: edición en la misma fila, colores por estado, subtareas bajo su madre, bitácora del 1:1. Reproducir todo eso en Knack toma trabajo y algunas cosas quedarán menos cómodas. Es el costo real de esta opción y conviene medirlo en el piloto antes de migrar todo.
- **La ingesta sigue corriendo dentro de una sesión de Claude**, con el consumo contra la suscripción. Procesar cinco buzones en vez de uno multiplica ese consumo: con el volumen medido en octubre (~85 correos internos de personas en dos semanas en su buzón **[H]**), cinco buzones pueden rondar 300–500 correos al mes **[S]**. Existe el riesgo de topar con los límites de uso de la suscripción y que la lectura nocturna falle en silencio. Mitigación: aviso al celular cuando una corrida falle, que ya existe, y escalonar la lectura por buzón.
- Depende de la API de Knack y de sus límites de llamadas. Habrá que medirlo con una corrida real.
- Es un paso intermedio. Si en la Fase 3 se abre a toda la organización, probablemente se migre a una aplicación propia.

Plazo estimado **[S]**: 3–5 semanas, más 2 semanas de piloto.

### C. Fase 1 completa — el destino, no el siguiente paso

Next.js + Supabase + Vercel + Entra, como está diseñado en §6 y §7 de la propuesta.

Qué implica a favor:

- Seguridad por fila en la base de datos, con la regla de visibilidad escrita una sola vez y aplicada a todo.
- Identidad con Entra y MFA de la empresa.
- La ingesta corre como servicio propio con credenciales de la empresa, no dentro de la sesión de nadie. Puede usar la Batch API de Claude, 50% más barata, y no consume la suscripción.
- La interfaz se construye a la medida: se conserva todo lo bueno de la página actual.
- Escala a la organización completa sin rediseño.

Qué implica en contra:

- **8–12 semanas** y requiere un desarrollador o un proveedor, porque es más de lo que conviene llevar desde sesiones de Claude Code sin alguien que lo sostenga.
- Infraestructura nueva: USD 45–70 al mes (₡22.800–35.500) **[S]**, más el consumo de la Claude API, estimado en USD 50–150 al mes (₡25.400–76.100) para cinco buzones **[S]**, más el desarrollo.
- Cuatro servicios nuevos que administrar, facturar y heredar: Anthropic API, Supabase, Vercel y el registro de la aplicación en Entra.
- Es tiempo y atención suya en el peor momento: usted está sacando la operación de encima, no metiéndose en un proyecto de software de tres meses.

### Recomendación del eje 1

**B ahora, C como destino declarado.** Knack resuelve el problema de permisos, que es el bloqueante real, sin pedirle a usted tres meses ni cuatro proveedores nuevos. Nada se pierde en el camino: el modelo de datos, la regla de visibilidad y las rutinas de ingesta son los mismos en B y en C. Lo que se migraría después son las pantallas.

Condición para que la recomendación se sostenga: que el piloto de dos semanas confirme que las pantallas de Knack no degradan el uso diario. Si lo degradan, la conversación vuelve a C con información real y no con suposiciones.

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

**Paso 0 — Recuperar el código.** Hecho el 27 de noviembre: la página publicada volvió al repositorio con los cambios de noviembre que no estaban versionados, y se corrigieron las URL del artefacto.

**Paso 1 — Política de uso y criterio legal (en paralelo con todo lo demás, bloquea el paso 6).** RRHH redacta; abogado laboralista revisa; se comunica a los cuatro antes de leer un solo correo suyo.

**Paso 2 — Revisar los permisos del conector en Entra.** Decidir si se recorta `Mail.ReadWrite` y `Mail.Send`. Independiente de esta fase, pero pendiente desde hoy.

**Paso 3 — Depurar datos (3–5 días, con usted).** Llenar `solicitante` en los 196 hilos; revisar uno por uno los confidenciales; resolver "Ejecutivos de Ventas", que hoy agrupa cuatro correos en un puesto sin ocupante **[H]**, y los puestos `info` y `ventas` sin ocupante; confirmar la cadena de mando de los 13 puestos.

**Paso 4 — Construir en Knack (3–4 semanas).** Estructura, roles y permisos por registro; pantallas: Mis tareas, Lo que pedí, Mi equipo, Espera mi decisión, Borrador, y la consolidada para usted. Probar los permisos con cuentas de prueba de cada nivel **antes** de cargar datos reales.

**Paso 5 — Migrar (2 días).** 196 hilos, 15 proyectos, 13 puestos y las áreas. La base del artefacto queda congelada como respaldo dos semanas.

**Paso 6 — Reapuntar las rutinas (3–5 días).** Siguen leyendo su buzón en solo lectura, ahora escribiendo contra Knack. **Todavía sin los buzones de ellos.**

**Paso 7 — Piloto con Operaciones, dos semanas.** Jeffry es el administrador de respaldo de §8 y tiene reportes propios. Criterio de paso: entra solo, no ve nada que no deba ver, llega al 1:1 con su lista actualizada sin que usted se la pida, y las pantallas de Knack no le estorban.

**Paso 8 — Apertura a los cuatro (1 semana).** Capacitación de 30 minutos por persona.

**Paso 9 — Encender la lectura de sus buzones, de uno en uno.** Solo con el paso 1 cerrado. Un buzón por semana, revisando duplicados y falsos positivos antes de encender el siguiente. El de RRHH, de último y con la regla de confidencial por defecto.

**Paso 10 — Aplicación de servicio en Entra y retiro de la delegación.** Con fecha escrita desde el paso 9.

**Paso 11 — Que funcione sin usted.** Administrador de respaldo con acceso pleno, alta y baja de usuarios en manos de RRHH, respaldo semanal exportable, documentación en `docs/operacion.md`. Mientras este paso no cierre, la herramienta sigue dependiendo de usted.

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
