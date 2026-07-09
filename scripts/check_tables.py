import requests

KEY = "eyJhbGciOiJIUzI1NiIsInR5cCI6IkpXVCJ9.eyJyb2xlIjoid2ViX2Fub24iLCJleHAiOjE3NzgwMjYyNTJ9.EuQKKgTEB6qepV3ojfaMbIAxled7Qq-w2n-ph0XTR3A"
URL = "https://full-supabase.xtremediagnostics.com"

headers = {"apikey": KEY, "Authorization": f"Bearer {KEY}"}

# Get list of tables
r = requests.get(f"{URL}/rest/v1/", headers=headers)
print(f"Tables Status: {r.status_code}")
print(f"Tables: {r.text[:2000]}")
