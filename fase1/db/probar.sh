#!/usr/bin/env bash
# Instala el esquema en una base limpia y corre las pruebas de permisos.
# Uso: ./probar.sh [cadena de conexión]   (por omisión, Postgres local en 5433)
set -euo pipefail
cd "$(dirname "$0")"
CONN="${1:-postgresql://postgres@127.0.0.1:5433/postgres}"
psql "$CONN" -v ON_ERROR_STOP=1 -q -c "drop schema if exists hilos cascade;"
for f in 01_esquema.sql 00_local.sql 02_rls.sql; do
  psql "$CONN" -v ON_ERROR_STOP=1 -q -f "$f"
done
# El orden importa: la guarda y el arnés primero, después los datos de prueba.
psql "$CONN" -v ON_ERROR_STOP=1 -f 04_pruebas.sql -f 03_datos_prueba.sql -f 04b_casos.sql -f 05_informe.sql
