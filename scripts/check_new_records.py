import requests

KEY = "eyJhbGciOiJIUzI1NiIsInR5cCI6IkpXVCJ9.eyJyb2xlIjoid2ViX2Fub24iLCJleHAiOjE3NzgwMjYyNTJ9.EuQKKgTEB6qepV3ojfaMbIAxled7Qq-w2n-ph0XTR3A"
URL = "https://full-supabase.xtremediagnostics.com"

headers = {"apikey": KEY, "Authorization": f"Bearer {KEY}"}

# Count total and check recent records
print("=== VERIFICANDO SCRAPER: REGISTROS RECIENTES ===\n")

# Total count
r_total = requests.get(f"{URL}/compras_ebay?select=id", headers=headers)
if r_total.status_code == 200:
    total = len(r_total.json())
    print(f"Total registros en BD: {total}\n")

# Recent records (today or yesterday)
r_recent = requests.get(f"{URL}/compras_ebay?select=orden_id,producto,estatus,created_at&order=created_at.desc&limit=15", headers=headers)
if r_recent.status_code == 200:
    data = r_recent.json()
    print(f"Últimos 15 registros:\n")
    for i, item in enumerate(data, 1):
        orden = item.get('orden_id', 'N/A')
        producto = item.get('producto', 'N/A')[:50]
        created = item.get('created_at', 'N/A')[:19]
        print(f"{i}. [{created}] {orden} - {producto}...")

# Check records from today (2026-04-30)
print("\n=== REGISTROS DE HOY (2026-04-30) ===")
r_today = requests.get(f"{URL}/compras_ebay?select=orden_id,producto,created_at&created_at=gte.2026-04-30T00:00:00&order=created_at.desc", headers=headers)
if r_today.status_code == 200:
    today_data = r_today.json()
    print(f"Registros de hoy: {len(today_data)}")
    for item in today_data[:5]:
        print(f"  - {item.get('orden_id', 'N/A')}: {item.get('producto', 'N/A')[:50]}...")