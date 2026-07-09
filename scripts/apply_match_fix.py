import requests
import json
import urllib.parse
import os

API_URL = "https://mcp-server.xtremediagnostics.com/shell/exec"
API_KEY = "xtreme-god-v3-8f2d9a1b4c"

def run_cmd(cmd):
    headers = {
        "X-API-Key": API_KEY
    }
    url = f"{API_URL}?cmd={urllib.parse.quote(cmd)}"
    response = requests.get(url, headers=headers)
    return response.json()

sql_file = 'supabase/migrations/20260518_fix_match_address_exclusion.sql'
with open(sql_file, 'r', encoding='utf-8') as f:
    sql_content = f.read()

# Using a more robust way to send large SQL: write to a temp file on server then execute
# But first, let's try the direct way with proper escaping
escaped_sql = sql_content.replace("'", "'\\''")
db_cmd = f"docker exec supabase-full-db-motor psql -U postgres -d postgres -c \"{escaped_sql}\""

# Since the SQL is large, let's try writing it to a file first via docker cp
with open('temp_fix.sql', 'w', encoding='utf-8') as f:
    f.write(sql_content)

print("Copying SQL file to server...")
# We can't use docker cp directly because we are going through an API
# We have to send the content. Let's use the -c approach but with caution on size.
# Actually, the API might have a limit. Let's try to send it in chunks or simplify.

# Let's try the simplest: execute it directly
res = run_cmd(f"docker exec supabase-full-db-motor psql -U postgres -d postgres -c \"{sql_content.replace('$', '\\$').replace('\"', '\\\"')}\"")
print("STDOUT:", res.get("stdout", ""))
print("STDERR:", res.get("stderr", ""))
