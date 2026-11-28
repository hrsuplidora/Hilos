"""Carga en Supabase los documentos exportados del artefacto.

El contenido va máquina a máquina: lee los archivos de la carpeta de exportación
y los escribe contra la API del proyecto. Nada pasa por la conversación.
La llave la inyecta el proxy del ambiente como secreto de red; este script no
la conoce ni la pide.

Uso:  python3 -I fase1/migracion/cargar.py <carpeta de exportación> [coleccion ...]
"""
import json
import os
import sys
import urllib.error
import urllib.request

URL = "https://whnssmszdajstyfnnigc.supabase.co/rest/v1/docs"
LOTE = 25
COLECCIONES = ["hilos", "borrador", "publicaciones", "config", "estado", "ingesta",
               "puestos", "areas", "proyectos"]
# puestos, areas y proyectos ya se cargaron por el conector; se pueden repetir
# sin daño porque la carga es un upsert.
SOLO_DOCS = {"hilos", "borrador", "publicaciones", "config", "estado", "ingesta"}


def enviar(filas):
    datos = json.dumps(filas, ensure_ascii=False).encode()
    req = urllib.request.Request(URL, data=datos, method="POST")
    req.add_header("Content-Type", "application/json")
    req.add_header("Content-Profile", "hilos")
    req.add_header("Prefer", "resolution=merge-duplicates,return=minimal")
    with urllib.request.urlopen(req, timeout=60) as r:
        return r.status


def main():
    base = sys.argv[1]
    pedidas = sys.argv[2:] or [c for c in COLECCIONES if c in SOLO_DOCS]
    total = 0
    for col in pedidas:
        carpeta = os.path.join(base, col)
        if not os.path.isdir(carpeta):
            print(f"{col}: sin carpeta, se omite")
            continue
        filas = []
        for nombre in sorted(os.listdir(carpeta)):
            if not nombre.endswith(".json"):
                continue
            with open(os.path.join(carpeta, nombre), encoding="utf-8") as f:
                filas.append({"coleccion": col, "id": nombre[:-5], "data": json.load(f)})
        enviados = 0
        for i in range(0, len(filas), LOTE):
            trozo = filas[i:i + LOTE]
            try:
                enviar(trozo)
                enviados += len(trozo)
            except urllib.error.HTTPError as e:
                cuerpo = e.read().decode(errors="replace")[:300]
                print(f"{col}: FALLÓ el lote {i // LOTE + 1} ({e.code}) {cuerpo}")
                sys.exit(1)
        print(f"{col}: {enviados} de {len(filas)} documentos")
        total += enviados
    print(f"total enviado: {total}")


main()
