import requests

KEY = "eyJhbGciOiJIUzI1NiIsInR5cCI6IkpXVCJ9.eyJyb2xlIjoid2ViX2Fub24iLCJleHAiOjE3NzgwMjYyNTJ9.EuQKKgTEB6qepV3ojfaMbIAxled7Qq-w2n-ph0XTR3A"
URL = "https://full-supabase.xtremediagnostics.com"

headers = {"apikey": KEY, "Authorization": f"Bearer {KEY}"}

print("=== VERIFICANDO COLUMNAS NUEVAS DEL SCRAPER ===\n")

# Get all columns by selecting all fields
r = requests.get(f"{URL}/compras_ebay?select=*&limit=3", headers=headers)
if r.status_code == 200:
    data = r.json()
    if data:
        print("Columnas disponibles en la tabla:\n")
        columns = list(data[0].keys())
        for col in sorted(columns):
            print(f"  - {col}")
        
        print(f"\nTotal columnas: {len(columns)}\n")
        
        # Check new columns specifically
        new_columns = ['productos_json', 'trackings_json', 'screenshot_detalle', 'detalle_json', 'foto_recibo']
        print("=== VERIFICANDO COLUMNAS NUEVAS ===\n")
        for col in new_columns:
            if col in data[0]:
                value = data[0][col]
                if value:
                    print(f"✅ {col}: {str(value)[:100]}...")
                else:
                    print(f"⚠️  {col}: Existe pero está VACÍO")
            else:
                print(f"❌ {col}: NO EXISTE")
        
        # Check if products_json has data
        print("\n=== DATOS DE PRODUCTOS_JSON ===")
        if 'productos_json' in data[0] and data[0]['productos_json']:
            try:
                productos = eval(data[0]['productos_json']) if isinstance(data[0]['productos_json'], str) else data[0]['productos_json']
                print(f"Productos encontrados: {len(productos)}")
                for p in productos[:3]:
                    print(f"  - {p.get('nombre', 'N/A')[:50]}...")
            except:
                print(f"Valor: {data[0]['productos_json'][:100]}...")
        else:
            print("Sin datos de productos")
        
        # Check trackings
        print("\n=== DATOS DE TRACKINGS_JSON ===")
        if 'trackings_json' in data[0] and data[0]['trackings_json']:
            try:
                trackings = eval(data[0]['trackings_json']) if isinstance(data[0]['trackings_json'], str) else data[0]['trackings_json']
                print(f"Trackings encontrados: {len(trackings)}")
                for t in trackings[:3]:
                    print(f"  - {t.get('numero', 'N/A')} ({t.get('carrier', 'N/A')})")
            except:
                print(f"Valor: {data[0]['trackings_json'][:100]}...")
        else:
            print("Sin datos de trackings")
        
        # Check foto_recibo
        print("\n=== FOTO_RECIBO ===")
        foto = data[0].get('foto_recibo', 'N/A')
        print(f"Valor: {foto[:100] if foto else 'VACÍO'}...")
        
    else:
        print("No hay datos en la tabla")
else:
    print(f"Error: {r.status_code} - {r.text[:200]}")