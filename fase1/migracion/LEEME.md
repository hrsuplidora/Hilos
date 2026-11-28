# HILOS · Fase 1 · Migración de datos

Traslada la base del artefacto de Claude al proyecto de Supabase.

## Estado

| Colección | En el artefacto | Cargado en Supabase |
|---|---|---|
| puestos | 13 | 13 |
| areas | 7 | 7 |
| proyectos | 15 | 15 |
| hilos | 196 | — |
| borrador | 251 | — |
| publicaciones | 7 | — |
| config | 4 | — |
| estado | 1 | — |
| ingesta | 2 | — |

Los catálogos se cargaron por el conector de Supabase, porque son pocos y pequeños.

## Por qué el resto no va por el conector

Los 196 hilos pesan 572 KB y los 251 borradores otro tanto. Cargarlos con el conector obliga a que cada documento pase por la conversación, con todo su contenido: incapacidades, liquidaciones laborales y nombres de colaboradores. Es caro, lento y deja ese contenido copiado en una transcripción de chat.

La forma correcta es que el traslado vaya máquina a máquina: el contenedor lee los archivos exportados y los escribe directo contra la API del proyecto. Para eso hacen falta dos cosas, ya pedidas a la Gerencia General:

1. `*.supabase.co` en Allowed domains del ambiente. **Hecho.**
2. La llave del proyecto en **Secretos de red**, no en Variables de entorno. El propio formulario de variables de entorno advierte que cualquiera que use el ambiente las puede ver y que los tokens de API van en Secretos de red.

## Archivos

- `cuenta.py` — crea la cuenta de migración en Supabase Auth. Genera la contraseña, la guarda con permisos 600 fuera del repositorio y nunca la imprime. Quedó a medio camino: el clasificador de seguridad del ambiente bloquea que una sesión cree cuentas en un servicio externo, así que la cuenta la crea la Gerencia General desde el panel de Supabase, o se usa la llave de servicio.
