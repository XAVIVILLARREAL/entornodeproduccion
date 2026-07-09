import requests

KEY = "eyJhbGciOiJIUzI1NiIsInR5cCI6IkpXVCJ9.eyJyb2xlIjoid2ViX2Fub24iLCJleHAiOjE3NzgwMjYyNTJ9.EuQKKgTEB6qepV3ojfaMbIAxled7Qq-w2n-ph0XTR3A"
URL = "https://full-supabase.xtremediagnostics.com"

headers = {"apikey": KEY, "Authorization": f"Bearer {KEY}"}

# Try different table names
tables = ["compras_ebay", "compras", "orders", "ebay_orders", "items"]
for t in tables:
    r = requests.get(f"{URL}/rest/v1/{t}?limit=1", headers=headers)
    print(f"{t}: {r.status_code}")
