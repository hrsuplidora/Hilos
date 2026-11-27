# HILOS · Fase 1 · Base de datos

La regla de visibilidad de `docs/fase2-acceso-reportes.md` §6, escrita como seguridad por fila de PostgreSQL. Vive en la base, no en la pantalla: la aplican por igual la página, las rutinas y cualquier cosa que se conecte después.

## Archivos

| Archivo | Qué es |
|---|---|
| `01_esquema.sql` | Tablas: `puestos`, `personas`, `docs`, `bitacora`. Los documentos conservan la forma JSON que ya usa la página; las columnas que gobiernan permisos se derivan del JSON |
| `02_rls.sql` | Identidad, la función `puede_ver`, la función `puede_editar` y las políticas. Es el archivo que hay que leer para entender quién ve qué |
| `00_local.sql` | Solo para pruebas locales: simula `auth.uid()` y crea el rol de aplicación. **En Supabase no se ejecuta** |
| `03_datos_prueba.sql` | Organigrama real (estructura, sin nombres de personas) y hilos inventados para las pruebas |
| `04_pruebas.sql` | 26 pruebas de visibilidad y de escritura. Si alguna falla, el script termina con error |
| `probar.sh` | Levanta todo en una base limpia y corre las pruebas |

## Correr las pruebas

```bash
./probar.sh                                   # Postgres local en el puerto 5433
./probar.sh "postgresql://usuario:clave@host:5432/postgres"
```

Las pruebas borran y recrean el esquema `hilos`. **Nunca correrlas contra la base de producción.**

## Qué está probado

Que la Gerencia General ve todo; que un gerente ve lo suyo, lo de sus reportes, lo que pidió, lo que espera su decisión y lo que sigue; que dos pares no se ven entre sí; que un reporte ve completas las tareas de la Gerencia General de su área; que un hilo confidencial no lo ve ni la jefa del responsable; que quien tiene una subtarea ve de la madre confidencial solo "Hilo confidencial"; que el borrador es de quien lo pidió; que cada quien ve su publicación del lunes y no la de los demás; que una persona inactiva o sin sesión no ve nada; y que cada escritura queda en la bitácora con su autor.

## Dos puntos que las pruebas dejan a la vista

1. **Un confidencial de un reporte no lo ve su jefa.** La prueba "RRHH NO ve el confidencial de SIG" pasa porque así está escrita la regla: la confidencialidad gana sobre la jerarquía. Si se quiere lo contrario, se cambia una línea de `puede_ver`.
2. **La "publicación del lunes" ya no lleva contenido.** Desde el 9 de noviembre de 2026 el documento es solo `{fecha, generada}`: la marca de que la corrida del lunes terminó. Los resúmenes y las preguntas sugeridas se retiraron por poco prácticos. La pestaña Publicación de la página es una **vista viva** calculada de los hilos, no la lectura de ese documento. Por eso la política la deja leer a cualquier persona activa: no hay nada que proteger y la cabecera la necesita. No hacen falta publicaciones por puesto.
