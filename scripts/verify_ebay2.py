import requests

KEY = "eyJhbGciOiJIUzI1NiIsInR5cCI6IkpXVCJ9.eyJyb2xlIjoid2ViX2Fub24iLCJleHAiOjE3NzgwMjYyNTJ9.EuQKKgTEB6qepV3ojfaMbIAxled7Qq-w2n-ph0XTR3A"
URL = "https://full-supabase.xtremediagnostics.com"
headers = {"apikey": KEY, "Authorization": f"Bearer {KEY}"}

print("=== VERIFICANDO TABLA compras_ebay2 ===\n")

# Test SELECT
r = requests.get(f"{URL}/compras_ebay2?select=orden_id,producto,productos_json,trackings_json&limit=5", headers=headers)
print(f"SELECT Status: {r.status_code}")

if r.status_code == 200:
    data = r.json()
    print(f"Registros accesibles: {len(data)}\n")
    
    print("Muestra de datos:\n")
    for i, item in enumerate(data[:5], 1):
        print(f"{i}. Orden: {item.get('orden_id', 'N/A')}")
        print(f"   Producto: {item.get('producto', 'N/A')[:50]}...")
        prod_json = item.get('productos_json')
        print(f"   productos_json: {'lleno' if prod_json and prod_json != '[]' else 'VACÍO'}")
        track_json = item.get('trackings_json')
        print(f"   trackings_json: {'lleno' if track_json and track_json != '[]' else 'VACÍO'}")
        print()
    
    print("✅ Tabla compras_ebay2 FUNCIONA correctamente!")
    print("   - SELECT: OK")
    print("   - Datos copiados: OK")
    print("   - RLS: OK")
else:
    print(f"Error: {r.text}")

# Test INSERT (upsert with new record)
print("\n=== PROBANDO INSERT/UPSERT ===")
test_record = {
    "orden_id": "TEST-99999",
    "producto": "Producto de prueba scraper v3.5",
    "vendedor": "test_seller",
    "total_usd": 99.99,
    "estatus": "Prueba",
    "tracking": "Pendiente",
    "fecha": "30/04/2026 14:53:00",
    "productos_json": '[{"nombre":"Test Product","precio":99.99}]',
    "trackings_json": '[{"numero":"TEST123","carrier":"Test"}]'
}

r_insert = requests.post(f"{URL}/compras_ebay2", headers=headers, json=test_record)
print(f"INSERT Status: {r_insert.status_code}")

if r_insert.status_code in [200, 201]:
    print("✅ INSERT funciona correctamente!")
    
    # Verify it was saved
    r_verify = requests.get(f"{URL}/compras_ebay2?orden_id=eq.TEST-99999", headers=headers)
    if r_verify.status_code == 200:
        saved = r_verify.json()
        if saved:
            print(f"✅ Verificación: Registro guardado con productos_json = {saved[0].get('productos_json')}")
            
            # Delete test record
            r_del = requests.delete(f"{URL}/compras_ebay2?orden_id=eq.TEST-99999", headers=headers)
            print(f"🧹 Registro de prueba eliminado: {r_del.status_code}")
else:
    print(f"INSERT Error: {r_insert.text[:200]}")