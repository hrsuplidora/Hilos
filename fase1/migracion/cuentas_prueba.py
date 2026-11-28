"""Crea las cuentas de prueba de HILOS y las enlaza a su puesto.

Son cuentas temporales para verificar la seguridad por fila antes de que entre
nadie. Usan el dominio reservado example.com, que no puede recibir correo, así
que no son la cuenta de ninguna persona real: las de verdad llegarán con el
inicio de sesión de Microsoft 365.

Las contraseñas se generan aquí, se guardan con permisos 600 fuera del
repositorio y nunca se imprimen.

Uso:  python3 -I fase1/migracion/cuentas_prueba.py <carpeta de trabajo>
"""
import json
import os
import secrets
import sys
import urllib.error
import urllib.request

BASE = "https://whnssmszdajstyfnnigc.supabase.co"
PUESTOS = ["gg", "comercial", "operaciones", "rrhh", "contable", "bodega"]


def pedir(ruta, cuerpo=None, metodo="POST"):
    datos = json.dumps(cuerpo).encode() if cuerpo is not None else None
    req = urllib.request.Request(BASE + ruta, data=datos, method=metodo)
    req.add_header("Content-Type", "application/json")
    try:
        with urllib.request.urlopen(req, timeout=40) as r:
            return r.status, json.loads(r.read() or b"{}")
    except urllib.error.HTTPError as e:
        return e.code, json.loads(e.read() or b"{}")


def main():
    trabajo = sys.argv[1]
    os.makedirs(trabajo, exist_ok=True)
    ruta = os.path.join(trabajo, "cuentas.json")
    cuentas = json.load(open(ruta)) if os.path.exists(ruta) else {}
    for puesto in PUESTOS:
        if puesto in cuentas:
            continue
        correo = f"prueba.{puesto}@example.com"
        clave = secrets.token_urlsafe(24)
        estado, cuerpo = pedir("/auth/v1/admin/users", {
            "email": correo, "password": clave, "email_confirm": True,
            "user_metadata": {"origen": "prueba HILOS", "puesto": puesto},
        })
        if estado not in (200, 201):
            print(f"{puesto}: FALLÓ ({estado}) {cuerpo.get('msg') or cuerpo}")
            continue
        cuentas[puesto] = {"correo": correo, "clave": clave, "id": cuerpo["id"]}
        print(f"{puesto}: cuenta creada")
    fd = os.open(ruta, os.O_WRONLY | os.O_CREAT | os.O_TRUNC, 0o600)
    with os.fdopen(fd, "w") as f:
        json.dump(cuentas, f)
    print("\nFilas para hilos.personas (se insertan por el conector):")
    for puesto, c in cuentas.items():
        print(f"  ('{c['id']}', 'prueba.{puesto}@example.com', 'Prueba {puesto}', '{puesto}', true),")


main()
