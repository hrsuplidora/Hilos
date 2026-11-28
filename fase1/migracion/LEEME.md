# HILOS · Fase 1 · Migración de datos

Traslada la base del artefacto de Claude al proyecto de Supabase. Hecha el 28 de noviembre de 2026.

## Resultado

| Colección | En el artefacto | En Supabase |
|---|---|---|
| puestos | 13 | 13 |
| areas | 7 | 7 |
| proyectos | 15 | 15 |
| hilos | 196 | 196 |
| borrador | 251 | 251 |
| publicaciones | 7 | 7 |
| config | 4 | 4 |
| estado | 1 | 1 |
| ingesta | 2 | 2 |
| **Total** | **496** | **496** |

Comprobaciones sobre los datos cargados: ningún hilo sin puesto responsable; ningún puesto inexistente; 14 confidenciales, los mismos del artefacto; 21 subtareas; los números de hilo van del 1 al 196 sin repetirse y el contador quedó en 197, así que el próximo hilo sigue la serie.

## Cómo se hizo

El contenido fue máquina a máquina: el contenedor leyó los archivos exportados y los escribió contra la API del proyecto. Nada del contenido —incapacidades, liquidaciones, nombres de colaboradores— pasó por la conversación.

La llave la inyecta el proxy del ambiente como **secreto de red**, limitado al host del proyecto. El script no la conoce ni la recibe.

```bash
python3 -I fase1/migracion/cargar.py <carpeta de exportación>
```

Es un upsert: volver a correrlo no duplica nada.

## Pendiente de seguridad

La llave de servicio **se salta toda la seguridad por fila**. Cuando la rutina nocturna tenga la suya, esta se revoca o se rota. Si se creó como llave secreta aparte (`migracion-claude`), se revoca sola sin tocar el resto.

## Archivos

- `cargar.py` — la carga. Lee la carpeta de exportación y escribe por lotes de 25.
- `cuenta.py` — creaba una cuenta de migración con la llave pública, para no usar la de servicio. Quedó sin uso: el clasificador de seguridad del ambiente bloquea que una sesión cree cuentas en un servicio externo. Se conserva por si el camino vuelve a servir.
