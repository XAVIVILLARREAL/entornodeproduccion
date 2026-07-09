import requests

KEY = "eyJhbGciOiJIUzI1NiIsInR5cCI6IkpXVCJ9.eyJyb2xlIjoid2ViX2Fub24iLCJleHAiOjE3NzgwMjYyNTJ9.EuQKKgTEB6qepV3ojfaMbIAxled7Qq-w2n-ph0XTR3A"
URL = "https://full-supabase.xtremediagnostics.com"

headers = {"apikey": KEY, "Authorization": f"Bearer {KEY}"}

# Test base URL
print("Testing base URL...")
r = requests.get(URL, headers=headers)
print(f"Base: {r.status_code} - {r.text[:200]}")

# Test /auth/v1/
r2 = requests.get(f"{URL}/auth/v1/", headers=headers)
print(f"Auth: {r2.status_code} - {r2.text[:200]}")

# Test /rest/v1/
r3 = requests.get(f"{URL}/rest/v1/", headers=headers)
print(f"Rest: {r3.status_code} - {r3.text[:200]}")
