"""Entra con cada cuenta de prueba y cuenta qué le devuelve la API.

Es la prueba de extremo a extremo de la seguridad por fila: no consulta la
función interna, sino la misma API que usará la página, con la sesión de cada
persona. Compara contra lo esperado y dice si cuadra.

Uso:  python3 -I fase1/migracion/verificar_accesos.py <carpeta de trabajo>
"""
import json
import sys
import urllib.error
import urllib.request

BASE = "https://whnssmszdajstyfnnigc.supabase.co"
ANON = ("eyJhbGciOiJIUzI1NiIsInR5cCI6IkpXVCJ9.eyJpc3MiOiJzdXBhYmFzZSIsInJlZiI6Indob"
        "nNzbXN6ZGFqc3R5Zm5uaWdjIiwicm9sZSI6ImFub24iLCJpYXQiOjE3OTU4NzMzNzEsImV4cCI6"
        "MjExMTQ0OTM3MX0.ug3zX1fSlR0AkEpYZHjfYjAMJrD1Df_Oj6_rFq6jRQY")

ESPERADO = {  # puesto: (hilos visibles, confidenciales visibles)
    "gg": (196, 14), "comercial": (51, 0), "operaciones": (38, 0),
    "rrhh": (56, 8), "contable": (40, 5), "bodega": (9, 0),
}


def entrar(correo, clave):
    datos = json.dumps({"email": correo, "password": clave}).encode()
    req = urllib.request.Request(
        BASE + "/auth/v1/token?grant_type=password", data=datos, method="POST")
    req.add_header("Content-Type", "application/json")
    req.add_header("apikey", ANON)
    req.add_header("Authorization", "Bearer " + ANON)
    with urllib.request.urlopen(req, timeout=40) as r:
        return json.loads(r.read())["access_token"]


def contar(token, filtro=""):
    req = urllib.request.Request(
        f"{BASE}/rest/v1/docs?select=id&coleccion=eq.hilos{filtro}", method="GET")
    req.add_header("apikey", ANON)
    req.add_header("Authorization", "Bearer " + token)
    req.add_header("Accept-Profile", "hilos")
    req.add_header("Prefer", "count=exact")
    req.add_header("Range", "0-0")
    with urllib.request.urlopen(req, timeout=40) as r:
        return int(r.headers["Content-Range"].split("/")[1])


def main():
    cuentas = json.load(open(sys.argv[1] + "/cuentas.json"))
    fallas = 0
    print(f"{'puesto':<14} {'ve':>5} {'esperado':>9}  {'confid':>7} {'esperado':>9}  resultado")
    for puesto, c in cuentas.items():
        token = entrar(c["correo"], c["clave"])
        ve = contar(token)
        conf = contar(token, "&confidencial=is.true")
        esp_ve, esp_conf = ESPERADO[puesto]
        ok = (ve, conf) == (esp_ve, esp_conf)
        fallas += 0 if ok else 1
        print(f"{puesto:<14} {ve:>5} {esp_ve:>9}  {conf:>7} {esp_conf:>9}  {'ok' if ok else 'NO CUADRA'}")
    print()
    print("Todo cuadra." if not fallas else f"{fallas} puesto(s) no cuadran.")
    sys.exit(1 if fallas else 0)


main()
