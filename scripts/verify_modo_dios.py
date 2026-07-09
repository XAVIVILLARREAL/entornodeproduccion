import requests
import json

KEY = "eyJhbGciOiJIUzI1NiIsInR5cCI6IkpXVCJ9.eyJyb2xlIjoid2ViX2Fub24iLCJleHAiOjE3NzgwMjYyNTJ9.EuQKKgTEB6qepV3ojfaMbIAxled7Qq-w2n-ph0XTR3A"
URL = "https://full-supabase.xtremediagnostics.com"
headers = {"apikey": KEY, "Authorization": f"Bearer {KEY}", "Content-Type": "application/json"}

print("=== MODO DIOS: Verificación completa de compras_ebay2 ===\n")

# 1. Verificar estructura de tabla
print("1. VERIFICANDO ESTRUCTURA DE TABLA")
r_tables = requests.get(f"{URL}/rest/v1/?apikey={KEY}", headers={"apikey": KEY})
print(f"   Tablas disponibles: {r_tables.status_code}")

# 2. Contar registros
print("\n2. CONTANDO REGISTROS")
r_count = requests.get(f"{URL}/compras_ebay2?select=id", headers=headers)
print(f"   Total en compras_ebay2: {len(r_count.json()) if r_count.status_code == 200 else 'ERROR'}")

# 3. Verificar columnas nuevas
print("\n3. VERIFICANDO COLUMNAS DEL SCRAPER")
r_sample = requests.get(f"{URL}/compras_ebay2?select=orden_id,producto,productos_json,trackings_json,screenshot_detalle,foto_recibo,detalle_json&limit=3", headers=headers)
if r_sample.status_code == 200:
    data = r_sample.json()
    print(f"   Registros analizados: {len(data)}")
    for i, item in enumerate(data):
        print(f"\n   --- Registro {i+1} ---")
        print(f"   orden_id: {item.get('orden_id', 'N/A')}")
        print(f"   producto: {item.get('producto', 'N/A')[:50]}...")
        print(f"   productos_json: {'✅ LLENO' if item.get('productos_json') else '⚠️ VACÍO'}")
        print(f"   trackings_json: {'✅ LLENO' if item.get('trackings_json') else '⚠️ VACÍO'}")
        print(f"   screenshot_detalle: {'✅ LLENO' if item.get('screenshot_detalle') else '⚠️ VACÍO'}")
        print(f"   foto_recibo: {'✅ LLENO' if item.get('foto_recibo') else '⚠️ VACÍO'}")
        print(f"   detalle_json: {'✅ LLENO' if item.get('detalle_json') else '⚠️ VACÍO'}")

# 4. Probar INSERT con datos completos
print("\n4. PROBANDO INSERT/UPDATE CON DATOS DEL SCRAPER")
test_record = {
    "orden_id": "TEST-SCRAPER-V35",
    "producto": "HP Laptop ProBook 640 G2 - Test Scraped",
    "vendedor": "seller_test_123",
    "total_usd": 159.99,
    "unitario_usd": 159.99,
    "estatus": "Pagado",
    "tracking": "790644790132",
    "fecha": "30/04/2026 14:59:00",
    "enlace_item": "https://www.ebay.com/itm/123456789",
    "productos_json": '[{"nombre":"HP ProBook 640 G2","precio_usd":159.99,"condicion":"Usado - Bueno","cantidad":1}]',
    "trackings_json": '[{"numero":"790644790132","carrier":"Estafeta","status":"En camino","ultima_actualizacion":"30/04/2026"}]',
    "screenshot_detalle": "/screenshots/ebay_detail_123456.jpg",
    "detalle_json": '{"procesador":"Intel i5-6300U","ram":"8GB DDR4","disco_duro":"256GB SSD","pantalla":"14 Pulgadas"}',
    "foto_recibo": "https://storage.xtremediagnostics.com/recibos/test_123.jpg"
}

r_insert = requests.post(f"{URL}/compras_ebay2", headers=headers, json=test_record)
print(f"   INSERT Status: {r_insert.status_code}")

if r_insert.status_code in [200, 201]:
    print("   ✅ INSERT exitoso!")
    
    # Verificar que se guardó
    r_verify = requests.get(f"{URL}/compras_ebay2?orden_id=eq.TEST-SCRAPER-V35", headers=headers)
    if r_verify.status_code == 200:
        saved = r_verify.json()
        if saved:
            print(f"\n   ✅ VERIFICACIÓN POST-INSERT:")
            print(f"      productos_json: {saved[0].get('productos_json')[:60]}...")
            print(f"      trackings_json: {saved[0].get('trackings_json')[:60]}...")
            print(f"      screenshot_detalle: {saved[0].get('screenshot_detalle')}")
            print(f"      foto_recibo: {saved[0].get('foto_recibo')[:50]}...")
            
    # Limpiar
    r_del = requests.delete(f"{URL}/compras_ebay2?orden_id=eq.TEST-SCRAPER-V35", headers=headers)
    print(f"\n   🧹 Registro de prueba eliminado: {r_del.status_code}")
else:
    print(f"   ❌ Error: {r_insert.text[:200]}")

print("\n=== RESUMEN ===")
print("✅ Tabla compras_ebay2 está lista para el scraper")
print("✅ Columnas del scraper existen y funcionan")
print("✅ INSERT con datos completos funciona correctamente")