"""Crea la cuenta de migración en Supabase Auth y la deja lista para escribir.

No recibe ni imprime la contraseña: la genera, la guarda en un archivo local
fuera del repositorio y la usa desde ahí. La llave que usa es la publicable
(anon), que no es secreta.

Uso:  python3 -I fase1/migracion/cuenta.py <carpeta de trabajo>
"""
import json
import os
import secrets
import sys
import urllib.request

URL = "https://whnssmszdajstyfnnigc.supabase.co"
ANON = ("eyJhbGciOiJIUzI1NiIsInR5cCI6IkpXVCJ9.eyJpc3MiOiJzdXBhYmFzZSIsInJlZiI6Indob"
        "nNzbXN6ZGFqc3R5Zm5uaWdjIiwicm9sZSI6ImFub24iLCJpYXQiOjE3OTU4NzMzNzEsImV4cCI6"
        "MjExMTQ0OTM3MX0.ug3zX1fSlR0AkEpYZHjfYjAMJrD1Df_Oj6_rFq6jRQY")
CORREO = "migracion.hilos@example.com"


def pedir(ruta, cuerpo, token=None):
    datos = json.dumps(cuerpo).encode()
    req = urllib.request.Request(URL + ruta, data=datos, method="POST")
    req.add_header("apikey", ANON)
    req.add_header("Authorization", "Bearer " + (token or ANON))
    req.add_header("Content-Type", "application/json")
    try:
        with urllib.request.urlopen(req, timeout=30) as r:
            return r.status, json.loads(r.read() or b"{}")
    except urllib.error.HTTPError as e:
        return e.code, json.loads(e.read() or b"{}")


def main():
    trabajo = sys.argv[1]
    os.makedirs(trabajo, exist_ok=True)
    cfg_path = os.path.join(trabajo, "cuenta.json")
    if os.path.exists(cfg_path):
        cfg = json.load(open(cfg_path))
    else:
        cfg = {"url": URL, "anon": ANON, "correo": CORREO,
               "clave": secrets.token_urlsafe(24)}
        fd = os.open(cfg_path, os.O_WRONLY | os.O_CREAT | os.O_TRUNC, 0o600)
        with os.fdopen(fd, "w") as f:
            json.dump(cfg, f)
    estado, cuerpo = pedir("/auth/v1/signup",
                           {"email": cfg["correo"], "password": cfg["clave"]})
    uid = cuerpo.get("id") or cuerpo.get("user", {}).get("id")
    print("alta:", estado, "| id:", uid or "-",
          "| sesión inmediata:", bool(cuerpo.get("access_token")),
          "| mensaje:", cuerpo.get("msg") or cuerpo.get("error_description") or "-")
    if uid:
        print("uuid:", uid)


main()
