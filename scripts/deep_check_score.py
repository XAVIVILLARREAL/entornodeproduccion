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

# Query the database for records with match_tipo but no match_score
db_cmd = 'docker exec supabase-full-db-motor psql -U postgres -d postgres -c "SELECT count(*) FROM estafeta_mirror WHERE match_tipo IS NOT NULL AND match_score IS NULL;"'
result = run_cmd(db_cmd)
print("Count with match_tipo but no match_score:\n", result.get("stdout", "No stdout"))

# Query total count
db_cmd = 'docker exec supabase-full-db-motor psql -U postgres -d postgres -c "SELECT count(*) FROM estafeta_mirror;"'
result = run_cmd(db_cmd)
print("Total count:\n", result.get("stdout", "No stdout"))

# Sample of recent records
db_cmd = 'docker exec supabase-full-db-motor psql -U postgres -d postgres -c "SELECT guia_usa, match_tipo, match_score FROM estafeta_mirror ORDER BY created_at DESC LIMIT 10;"'
result = run_cmd(db_cmd)
print("Recent records:\n", result.get("stdout", "No stdout"))
