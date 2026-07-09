#!/usr/bin/env python3
"""Script para agregar usuarios al ERP usando la API de Supabase."""

import urllib.request
import urllib.error
import json
import ssl

# Configuración
SUPABASE_URL = "https://full-supabase.xtremediagnostics.com"
ANON_KEY = "eyJhbGciOiJIUzI1NiIsInR5cCI6IkpXVCJ9.eyJyb2xlIjoid2ViX2Fub24iLCJleHAiOjE3NzgwMjYyNTJ9.EuQKKgTEB6qepV3ojfaMbIAxled7Qq-w2n-ph0XTR3A"

# Crear contexto SSL que ignora errores de certificado
ctx = ssl.create_default_context()
ctx.check_hostname = False
ctx.verify_mode = ssl.CERT_NONE

def insert_user(username, password_hash):
    """Inserta un usuario en erp_users."""
    data = {
        "username": username,
        "password_hash": password_hash,
        "role": "user",
        "session_time": "Semanal",
        "status": "active"
    }
    
    url = f"{SUPABASE_URL}/erp_users"
    
    req = urllib.request.Request(
        url,
        data=json.dumps(data).encode('utf-8'),
        headers={
            'apikey': ANON_KEY,
            'Authorization': f'Bearer {ANON_KEY}',
            'Content-Type': 'application/json',
            'Prefer': 'resolution=merge-duplicates'
        },
        method='POST'
    )
    
    try:
        with urllib.request.urlopen(req, context=ctx) as response:
            result = json.loads(response.read().decode('utf-8'))
            print(f"✅ {username}: Insertado correctamente")
            return result
    except urllib.error.HTTPError as e:
        error_body = e.read().decode('utf-8')
        print(f"❌ {username}: Error {e.code} - {error_body}")
        return None

# Usuarios a crear
usuarios = [
    ("Valeria", "departamentocomercial"),
    ("Ivan", "Ingenieria1234"),
    ("Laura", "Amor"),
    ("Javier", "envios"),
    ("Jona", "Sistemas1234"),
]

print("Agregando usuarios al ERP...\n")
for username, password in usuarios:
    insert_user(username, password)

print("\n✅ Proceso completado!")
