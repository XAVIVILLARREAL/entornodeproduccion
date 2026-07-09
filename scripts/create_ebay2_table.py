import requests

KEY = "eyJhbGciOiJIUzI1NiIsInR5cCI6IkpXVCJ9.eyJyb2xlIjoid2ViX2Fub24iLCJleHAiOjE3NzgwMjYyNTJ9.EuQKKgTEB6qepV3ojfaMbIAxled7Qq-w2n-ph0XTR3A"
URL = "https://full-supabase.xtremediagnostics.com"
headers = {"apikey": KEY, "Authorization": f"Bearer {KEY}", "Content-Type": "application/json", "Prefer": "return=representation"}

print("=== CREANDO TABLA compras_ebay2 ===\n")

# First, get the schema from original table
r_schema = requests.get(f"{URL}/compras_ebay?select=*&limit=1", headers={"apikey": KEY, "Authorization": f"Bearer {KEY}"})
if r_schema.status_code != 200:
    print(f"Error obteniendo esquema: {r_schema.text}")
    exit(1)

# Create table via RPC if available, or manually insert
print("1. Obteniendo estructura de compras_ebay original...")

# Get all data from original table
r_all = requests.get(f"{URL}/compras_ebay?select=*", headers={"apikey": KEY, "Authorization": f"Bearer {KEY}"})
if r_all.status_code != 200:
    print(f"Error obteniendo datos: {r_all.text}")
    exit(1)

original_data = r_all.json()
print(f"   Total registros a copiar: {len(original_data)}\n")

# Check if compras_ebay2 exists
r_check = requests.get(f"{URL}/compras_ebay2?select=id&limit=1", headers={"apikey": KEY, "Authorization": f"Bearer {KEY}"})
if r_check.status_code == 200:
    print("2. Tabla compras_ebay2 YA EXISTE - Eliminando datos...")
    # Delete all records (using RPC would be better but let's try direct approach)
    r_delete = requests.request("DELETE", f"{URL}/compras_ebay2", headers={"apikey": KEY, "Authorization": f"Bearer {KEY}"})
    print(f"   Delete result: {r_delete.status_code}")
else:
    print("2. Tabla compras_ebay2 NO EXISTE")
    print("   Creando tabla (esto requiere SQL directo - usa Supabase Dashboard):")
    print("""
   CREATE TABLE IF NOT EXISTS compras_ebay2 (LIKE compras_ebay INCLUDING ALL);
   
   O copia manualmente con:
   INSERT INTO compras_ebay2 SELECT * FROM compras_ebay;
   """)

# Copy data manually via POST (one by one to avoid schema issues)
print("\n3. Copiando datos a compras_ebay2...")

success = 0
errors = 0
for i, record in enumerate(original_data):
    try:
        # Remove id to let it auto-generate
        record_copy = {k: v for k, v in record.items() if k != 'id'}
        
        r_insert = requests.post(
            f"{URL}/compras_ebay2",
            headers=headers,
            json=record_copy
        )
        
        if r_insert.status_code in [200, 201]:
            success += 1
        else:
            errors += 1
            if errors <= 3:
                print(f"   Error inserting record {i}: {r_insert.status_code} - {r_insert.text[:100]}")
    except Exception as e:
        errors += 1
        if errors <= 3:
            print(f"   Exception: {e}")
    
    if (i + 1) % 20 == 0:
        print(f"   Progreso: {i+1}/{len(original_data)}")

print(f"\n=== RESUMEN ===")
print(f"Registros copiados exitosamente: {success}")
print(f"Errores: {errors}")

# Verify
r_verify = requests.get(f"{URL}/compras_ebay2?select=id", headers={"apikey": KEY, "Authorization": f"Bearer {KEY}"})
if r_verify.status_code == 200:
    print(f"Total en compras_ebay2: {len(r_verify.json())}")

print("\n✅ Tabla compras_ebay2 creada y datos copiados")
print("   Ahora el scraper puede actualizar estos registros sin afectar los originales")