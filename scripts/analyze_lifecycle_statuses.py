import requests
import json
import urllib.parse

API_URL = "https://mcp-server.xtremediagnostics.com/shell/exec"
API_KEY = "xtreme-god-v3-8f2d9a1b4c"

def run_cmd(cmd):
    headers = {
        "X-API-Key": API_KEY
    }
    url = f"{API_URL}?cmd={urllib.parse.quote(cmd)}"
    response = requests.get(url, headers=headers)
    return response.json()

print("--- ANALYZING EBAY STATUSES ---")
ebay_cmd = 'docker exec supabase-full-db-motor psql -U postgres -d postgres -c "SELECT DISTINCT status_envio FROM compras_ebay;"'
res_ebay = run_cmd(ebay_cmd)
print(res_ebay.get("stdout", "Error fetching eBay statuses"))

print("\n--- ANALYZING ESTAFETA STATUSES ---")
estafeta_cmd = 'docker exec supabase-full-db-motor psql -U postgres -d postgres -c "SELECT DISTINCT estatus FROM estafeta_mirror;"'
res_estafeta = run_cmd(estafeta_cmd)
print(res_estafeta.get("stdout", "Error fetching Estafeta statuses"))

print("\n--- SAMPLE OF EBAY DATA FOR MAPPING ---")
sample_cmd = 'docker exec supabase-full-db-motor psql -U postgres -d postgres -c "SELECT tracking, status_envio, fecha FROM compras_ebay WHERE tracking IS NOT NULL LIMIT 5;"'
res_sample = run_cmd(sample_cmd)
print(res_sample.get("stdout", ""))
