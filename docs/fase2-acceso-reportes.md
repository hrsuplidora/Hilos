# HILOS · Fase 2 · Acceso de los reportes directos

Documento de decisión para la Gerencia General. 27 de noviembre de 2026.

Marcas: **[H]** hecho verificado en esta sesión · **[S]** supuesto o dato por verificar · **[D]** decisión pendiente suya.

## 1. Qué se pide

1. Que cada reporte directo vea y gestione las tareas bajo su responsabilidad, y anote avances antes del 1:1, para llegar a rendir cuentas y no a que le pregunten.
2. Que cada reporte directo vea y gestione las tareas de **sus** reportes, igual que usted hoy ve las de ellos.
3. Que cada quien vea **solo** lo que le toca dar seguimiento, incluidas las tareas que le pide alguien que no es su jefe (Carla le pide algo a Jeffry).
4. Credenciales de acceso seguras.

## 2. Hallazgo bloqueante: la plataforma actual no puede hacerlo **[H]**

HILOS vive hoy como una página publicada de Claude (`https://claude.ai/artifact/K4cYmF4AvWYcJeHApZtVcF`) con la base de datos de artefactos. Verifiqué el contrato de esa base de datos en esta sesión (runtime 0.2.99).

Los permisos de esa base se declaran **por ruta y por nivel de uso compartido**: `view`, `interact`, `admin`, `owner`, más el subárbol privado de cada persona (`data/users/<id>/`). No existe permiso por fila, ni por persona, ni por jerarquía.

Consecuencia concreta: si comparto la página con Allison, Jeffry, Carla y Pamela con nivel Contributor —el mínimo que les permite escribir—, **las cuatro personas pueden leer los 196 hilos completos**, incluidos los marcados como confidenciales. Hoy hay hilos con el nombre de una colaboradora y su incapacidad médica (#194), y la base guarda cifras de planilla y costos. Filtrar en pantalla no protege nada: el dato viaja al navegador y cualquiera lo lee con las herramientas de desarrollador del propio navegador.

Dicho de otra forma: la regla de §4.10 de la propuesta —"los permisos se aplican en la base de datos, no solo en pantalla"— **no es implementable en la plataforma actual**. Compartir la página tal como está sería una fuga de datos personales sensibles, no un avance de fase.

Hallazgo secundario **[H]**: el repositorio está desactualizado respecto de la página en vivo. La página publicada tiene la bitácora de sesiones del 1:1 (campo `sesiones`) y otros cambios de noviembre que no están en `fase0/hilos.html`. Antes de cualquier reconstrucción hay que devolver ese código al repositorio, o se pierde.

## 3. Tres caminos

| | A. Artefactos espejo | B. Knack | C. Fase 1 completa |
|---|---|---|---|
| **Cómo funciona** | Un artefacto por gerencia, con solo las tareas de esa rama, sincronizado desde el suyo por una rutina | Una app nueva en el Knack de la empresa, con roles, login y filtros por usuario conectado | Next.js + Supabase + Entra, como está diseñado en §6 y §7 de la propuesta |
| **Seguridad real** | La frontera es a quién se comparte cada página. Dentro de un espejo, todos ven todo | Permiso por registro con campo de conexión al usuario; roles y 2FA | Seguridad por fila en la base (RLS), MFA de Entra |
| **Quién administra** | Usted o quien tenga la cuenta Claude | RRHH/SIG ya administran Knack | Requiere desarrollador o proveedor |
| **Costo mensual adicional [S]** | Asiento Claude Teams por persona (USD 25–30 c/u ≈ ₡12.700–15.200) → 4 reportes: USD 100–120 ≈ ₡50.700–60.800 | Depende del plan Knack vigente; posiblemente cero si hay cupo de registros | USD 45–70 ≈ ₡22.800–35.500 de infraestructura, más el desarrollo |
| **Tiempo [S]** | 2–3 semanas | 3–5 semanas | 8–12 semanas |
| **Riesgo principal** | Dos copias de la verdad: la sincronización se rompe en silencio y un error del filtro expone un confidencial | Construir pantallas en Knack es más lento y rígido que la página actual; se pierde parte de la comodidad de uso | Plazo, costo y dependencia de un tercero |
| **¿Sobrevive sin usted?** | No. Usted queda de administrador de la sincronización | Sí. Es la herramienta que el equipo ya administra | Sí, con el respaldo de §8 |

Tipo de cambio de referencia: ₡507 por USD, el mismo de la propuesta de octubre **[S]**. Hay que actualizarlo; una variación de ₡20 mueve el costo del camino A en unos ₡2.000–2.400 al mes.

## 4. Recomendación

**Camino B: reconstruir HILOS como app en Knack**, conservando las rutinas de Claude para la lectura del correo y la redacción de la publicación del lunes.

Razones, en orden de peso:

1. **Es lo único que cumple el requisito de seguridad sin construir infraestructura nueva.** Knack tiene cuentas por persona, roles y permisos por registro.
2. **No le agrega administración a usted.** El equipo ya entra a Knack todos los días para el SGD; no hay herramienta nueva que aprender, ni contraseña nueva, ni proveedor nuevo que facturar y vigilar. Esto es lo que más pesa frente a su proceso de delegación: una herramienta que depende de su cuenta personal de Claude para que los demás la vean es exactamente lo contrario de lo que usted necesita.
3. **No compromete capital ni energía gerencial** más allá de la construcción inicial.
4. La Fase 1 completa (camino C) sigue siendo el destino si Knack se queda corto, y nada de lo que se haga en B se pierde: el modelo de datos y las rutinas son los mismos.

Contra: las pantallas de Knack son menos cómodas que la página actual, que está muy afinada. Eso es un costo real de usabilidad y hay que decirlo antes, no después. Por eso el piloto del paso 6.

Lo que **no** recomiendo es el camino A. Resuelve la demostración pero no el problema: deja dos copias de la verdad, le deja a usted la sincronización encima y, el día que el filtro falle, el dato que se expone es una incapacidad o un salario.

## 5. Regla de visibilidad (vale para cualquier plataforma)

Una persona que ocupa el puesto P ve el hilo H si se cumple **al menos una**:

1. `H.puesto` es P, o es un puesto que cuelga de P en la cadena de mando (sus reportes, y los reportes de ellos hasta el nivel que se defina).
2. `H.solicitante` es P. Esto cubre el caso de Carla pidiéndole algo a Jeffry: Carla lo ve aunque Jeffry no le reporte.
3. `H.decisionDe` es P.
4. P está en `H.seguidores`.
5. H es subtarea de un hilo que P ve: ve la subtarea completa y del padre solo número, título, puesto, estado y fecha.

Y **no** la ve si `H.confidencial` es verdadero, salvo que sea la Gerencia General, el puesto responsable, o un puesto agregado explícitamente en `H.confidencialVisiblePara`. La confidencialidad gana sobre todo lo anterior, incluida la jerarquía.

Editar: el responsable, el solicitante y la cadena hacia arriba. Marcar o quitar confidencial: solo la Gerencia General y RRHH **[D]**.

## 6. Cambios al modelo de datos que hacen falta

Independientes de la plataforma; conviene hacerlos **antes** de migrar.

| Cambio | Por qué |
|---|---|
| Agregar `solicitante` a cada hilo | Hoy no existe: todo se asume pedido por la Gerencia General. Sin este campo la regla 2 no se puede evaluar y Carla no vería lo que ella misma pidió. Hay que llenarlo en los 196 hilos existentes: por omisión `gg`, y corregir a mano los que no lo sean |
| Agregar `seguidores` y `confidencialVisiblePara` | Reglas 4 y la excepción de confidencialidad |
| Agregar `visiblePara`, calculado | Lista de puestos con derecho a ver el hilo, recalculada cada vez que cambia el responsable, el solicitante o la cadena de mando. Es lo que permite filtrar por registro en Knack sin recorrer el organigrama en cada consulta |
| Separar **persona** de **puesto** | Los hilos son del puesto; el login y la evaluación son de la persona. Hace falta una tabla de personas con correo, puesto, estado y fecha de salida |
| Bitácora de cambios con autor | Hoy `historial` es texto libre sin autor. Con varios usuarios hay que registrar quién cambió qué y cuándo. No es opcional: es lo que sostiene la evaluación de desempeño si alguna vez se cuestiona |
| Decidir qué pasa con `sesiones` | La bitácora del 1:1 que usted escribe. Puede tener apreciaciones suyas que no estaban pensadas para que el reporte las lea **[D]** |

## 7. Identidad y credenciales

Recomendación: **inicio de sesión con la cuenta de Microsoft 365 de la empresa (SSO con Entra ID)**, no usuario y clave propios de la herramienta.

- No hay contraseña nueva que la gente apunte en un papel.
- El día que alguien sale, se desactiva la cuenta de Microsoft y pierde el acceso a HILOS en el mismo acto. Con clave propia, el acceso queda vivo hasta que alguien se acuerde de quitarlo.
- La MFA ya es la de Entra.

Por verificar antes de comprometerlo **[S]**: que el plan vigente de Knack incluya SSO (suele ser una función de los planes superiores) y que las licencias de Microsoft 365 de la empresa permitan registrar una aplicación SAML/OAuth2 propia.

Si el SSO no está disponible: cuenta en Knack con correo corporativo, contraseña propia y **2FA obligatoria para toda la aplicación**, más un procedimiento escrito de baja el mismo día de la salida, a cargo de RRHH.

En cualquier caso, nadie comparte cuenta. Las cuentas de rol (`bodega@`, `produccion@`, `ventas1-4@`) sirven para asociar correos a puestos, no para iniciar sesión.

## 8. Pasos

**Paso 0 — Recuperar el código (1 día).** Traer la página publicada al repositorio y hacer commit. Hoy el repositorio no tiene los cambios de noviembre.

**Paso 1 — Decidir plataforma y alcance.** Es lo único que bloquea todo lo demás. Ver las preguntas de §10.

**Paso 2 — Depurar datos (3–5 días, con usted).** Llenar `solicitante` en los 196 hilos; revisar uno por uno los marcados confidenciales y decidir quién los ve; resolver los puestos sin ocupante (`info`, `ventas`) y el puesto "Ejecutivos de Ventas", que hoy agrupa cuatro correos en un solo puesto sin ocupante **[H]**; confirmar la cadena de mando de los 13 puestos.

**Paso 3 — Construir (3–4 semanas).** Estructura de datos, roles y permisos por registro; pantallas: Mis tareas, Lo que pedí, Mi equipo, Espera mi decisión, Borrador, y la vista consolidada para usted. Probar los permisos con cuentas de prueba de cada nivel **antes** de cargar datos reales.

**Paso 4 — Migrar (2 días).** Los 196 hilos, 15 proyectos, 13 puestos y las áreas. La base actual queda congelada como respaldo dos semanas.

**Paso 5 — Reapuntar las rutinas de Claude (2–3 días).** Las tres rutinas siguen leyendo su correo en solo lectura y escribiendo contra la base nueva. Es un cambio de destino de escritura, no un rediseño. La publicación del lunes pasa a generar una por puesto.

**Paso 6 — Piloto con un reporte, dos semanas.** Sugiero Operaciones: Jeffry es el administrador de respaldo de §8 y tiene reportes propios, así que prueba los dos niveles a la vez. Criterio de paso: entra solo, no ve nada que no deba ver, y llega al 1:1 con la lista actualizada sin que usted se la pida.

**Paso 7 — Apertura a los cuatro (1 semana).** Capacitación de 30 minutos por persona. Política de uso redactada por RRHH y comunicada **antes** del arranque, no después: qué se registra, quién lo ve, para qué se usa la evaluación. Esto no es formalismo; es lo que evita que la herramienta se lea como vigilancia.

**Paso 8 — Nivel 3, después.** Los reportes de sus reportes entran cuando los cuatro gerentes lleven cuatro semanas usándola. Sin excepción: abrir a once personas una herramienta que los gerentes todavía no dominan es repetir lo de Planner.

**Paso 9 — Que funcione sin usted.** Administrador de respaldo con acceso pleno, procedimiento de alta y baja de usuarios en manos de RRHH, respaldo semanal exportable y documentación en `docs/operacion.md`. Mientras ese paso no esté cerrado, la herramienta sigue dependiendo de usted, que es justo lo que se quiere eliminar.

## 9. Riesgos nuevos que abre esta fase

| Riesgo | Mitigación |
|---|---|
| Un error de permisos expone un hilo confidencial (incapacidades, salarios, disciplinarios) | Probar permisos con cuentas de prueba antes de migrar; revisar uno por uno los confidenciales actuales; registrar accesos |
| Datos personales de colaboradores accesibles a más gente | Ley 8968 y el deber de confidencialidad laboral aplican. Definir roles, finalidad y retención por escrito. Conviene criterio de un abogado laboralista antes de abrir la evaluación de desempeño **[S]** |
| La herramienta se percibe como vigilancia y baja la adopción | Criterios conocidos de antemano, iguales para todos los puestos, comunicados por RRHH |
| Usted deja de revisar y la base se desactualiza | La rendición de cuentas en el 1:1 es el control. Si en dos semanas un reporte no anotó nada, el problema es de gestión, no de herramienta |
| Se construye en Knack y resulta incómodo | El piloto de dos semanas existe para abortar a tiempo y pasar al camino C |

## 10. Preguntas

### Bloqueantes

1. **Plataforma.** ¿Knack, artefactos espejo o acelerar la Fase 1 completa?
2. **Plan de Knack.** ¿Cuál es el plan vigente, cuántos registros quedan disponibles y si incluye SSO? Si no lo tiene a mano, lo averiguo.
3. **Alcance de esta fase.** ¿Solo acceso y gestión de tareas, o también que HILOS lea los correos de ellos? Recomiendo **solo acceso y gestión** ahora: leer sus buzones exige ampliar permisos sobre el correo de la empresa y multiplica el costo de IA, y no es lo que usted pidió.
4. **Profundidad.** ¿Se abre ya al nivel 3 (Jorge en Almacén, Christian en Manufactura, María Fernanda en SIG, Diana y el resto de Comercial), o solo a los cuatro gerentes?
5. **Sus propias tareas.** ¿Carla ve las tareas cuyo responsable es usted y que están asociadas al área de RRHH, como aparecen hoy en la publicación? ¿Completas, o solo título, estado y fecha?

### Sobre visibilidad y confidencialidad

6. ¿Quién puede marcar un hilo como confidencial: solo usted, o también RRHH y cada gerente en su área?
7. Los confidenciales de RRHH que hoy existen tienen a `rrhh` como responsable, así que por regla Carla los vería. ¿Correcto, o hay hilos que solo debe ver usted?
8. La bitácora de sesiones del 1:1 que usted escribe, ¿la ve el reporte, o queda como nota privada suya?
9. ¿Un gerente ve los hilos donde su reporte es responsable pero el solicitante es otro gerente? Por la regla que propongo, sí. Confirme si está de acuerdo.

### Sobre evaluación de desempeño

10. ¿La persona evaluada ve su propia evaluación de entrega y ejecución?
11. ¿Los gerentes evalúan a sus reportes dentro de HILOS en esta fase, o la evaluación sigue siendo solo suya por ahora?

### Sobre qué pueden hacer

12. ¿Los reportes pueden **crear** hilos nuevos y asignárselos a sus reportes, o solo gestionar lo que ya existe?
13. ¿Pueden cambiar la fecha comprometida de un hilo que usted les asignó, o la reprogramación requiere su visto bueno? Hoy el sistema solo cuenta las reprogramaciones; no las bloquea.
14. ¿Pueden descartar un hilo, o eso queda reservado para usted?
15. ¿Cada reporte recibe su propia publicación del lunes y su propio borrador de temas detectados, o eso espera a la fase siguiente?

### Operación

16. ¿Se mantiene el correo "Seguimiento HILOS" de copiar y pegar cuando ellos ya tengan acceso, o se retira?
17. ¿Quién es el administrador de respaldo con acceso pleno? La propuesta dice Gerencia de Operaciones; con Jeffry de piloto conviene confirmarlo.
18. ¿Techo de gasto mensual adicional para esta fase?

### Estructura

19. "Ejecutivos de Ventas" es hoy un solo puesto con cuatro correos y sin ocupante. ¿Se separa en cuatro puestos con nombre, o son cuatro personas en un mismo puesto? Afecta a quién le llegan las tareas y de quién es la evaluación.
20. Los puestos `info` (Asistente de Ventas) y `ventas` no tienen ocupante registrado. ¿Están vacantes o falta el dato?
