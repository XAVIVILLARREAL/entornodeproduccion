import requests

KEY = "eyJhbGciOiJIUzI1NiIsInR5cCI6IkpXVCJ9.eyJyb2xlIjoid2ViX2Fub24iLCJleHAiOjE3NzgwMjYyNTJ9.EuQKKgTEB6qepV3ojfaMbIAxled7Qq-w2n-ph0XTR3A"
URL = "https://full-supabase.xtremediagnostics.com"

headers = {"apikey": KEY, "Authorization": f"Bearer {KEY}"}

# Get latest 10 orders from compras_ebay
print("=== MODO DIOS: VERIFICANDO COMPRAS EBAY ===\n")

r = requests.get(f"{URL}/compras_ebay?select=orden_id,producto,estatus,fecha,created_at&order=created_at.desc&limit=10", headers=headers)
print(f"Status: {r.status_code}")

if r.status_code == 200:
    data = r.json()
    print(f"Total registros en BD: {len(data)} (últimos 10)\n")
    
    for i, item in enumerate(data, 1):
        print(f"{i}. Orden: {item.get('orden_id', 'N/A')}")
        print(f"   Producto: {item.get('producto', 'N/A')[:60]}...")
        print(f"   Estatus: {item.get('estatus', 'N/A')}")
        print(f"   Fecha: {item.get('fecha', 'N/A')}")
        print(f"   Created: {item.get('created_at', 'N/A')}")
        print()
else:
    print(f"Error: {r.text[:500]}")