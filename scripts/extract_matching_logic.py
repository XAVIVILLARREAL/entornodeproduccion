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

# 1. List functions
list_cmd = 'docker exec supabase-full-db-motor psql -U postgres -d postgres -c "SELECT routine_name FROM information_schema.routines WHERE routine_schema = \'public\' AND routine_name LIKE \'%match%\';"'
res = run_cmd(list_cmd)
print("Matching Functions:\n", res.get("stdout", "No functions found"))

# 2. Get definitions of specific functions
functions = ['smart_match_estafeta', 'get_available_ebay', 'manual_match_estafeta']
for fn in functions:
    print(f"--- Definition of {fn} ---")
    def_cmd = f'docker exec supabase-full-db-motor psql -U postgres -d postgres -c "SELECT pg_get_functiondef(p.oid) FROM pg_proc p WHERE p.proname = \'{fn}\';"'
    res = run_cmd(def_cmd)
    print(res.get("stdout", "Definition not found"))
