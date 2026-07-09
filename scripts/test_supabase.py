import requests

KEY = "eyJhbGciOiJIUzI1NiIsInR5cCI6IkpXVCJ9.eyJyb2xlIjoid2ViX2Fub24iLCJleHAiOjE3NzgwMjYyNTJ9.EuQKKgTEB6qepV3ojfaMbIAxled7Qq-w2n-ph0XTR3A"
URL = "https://full-supabase.xtremediagnostics.com"

# Test 1: Try RPC function
headers = {"apikey": KEY, "Authorization": f"Bearer {KEY}", "Content-Type": "application/json"}
r = requests.post(f"{URL}/rest/v1/rpc/get_compras_ebay", headers=headers, json={"p_limit": 3})
print(f"RPC Status: {r.status_code}")
print(f"RPC Response: {r.text[:500]}")

# Test 2: Try direct table
r2 = requests.get(f"{URL}/rest/v1/compras_ebay?limit=3", headers=headers)
print(f"\nTable Status: {r2.status_code}")
print(f"Table Response: {r2.text[:500]}")
