import requests

KEY = "eyJhbGciOiJIUzI1NiIsInR5cCI6IkpXVCJ9.eyJyb2xlIjoid2ViX2Fub24iLCJleHAiOjE3NzgwMjYyNTJ9.EuQKKgTEB6qepV3ojfaMbIAxled7Qq-w2n-ph0XTR3A"
URL = "https://full-supabase.xtremediagnostics.com"

headers = {"apikey": KEY, "Authorization": f"Bearer {KEY}"}

# Test directly on root (PostgREST at root, not /rest/v1/)
print("Testing directly on root...")
r = requests.get(f"{URL}/compras_ebay?limit=3", headers=headers)
print(f"Root/compras_ebay: {r.status_code}")
print(f"Response: {r.text[:500]}")

# Test rpc directly
r2 = requests.post(f"{URL}/rpc/get_compras_ebay", headers=headers, json={"p_limit": 3})
print(f"\nRPC at root: {r2.status_code}")
print(f"Response: {r2.text[:500]}")
