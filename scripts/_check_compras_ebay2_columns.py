import urllib.request
import ssl
import json

ctx = ssl.create_default_context()
ctx.check_hostname = False
ctx.verify_mode = ssl.CERT_NONE

def exec_cmd(cmd):
    encoded = urllib.request.quote(cmd)
    url = f"https://mcp-server.xtremediagnostics.com/shell/exec?cmd={encoded}"
    req = urllib.request.Request(url)
    req.add_header("X-API-Key", "xtreme-god-v3-8f2d9a1b4c")
    req.add_header("User-Agent", "Mozilla/5.0")
    with urllib.request.urlopen(req, context=ctx, timeout=60) as resp:
        return json.loads(resp.read().decode('utf-8'))

# Check columns of compras_ebay2 table
print("=" * 60)
print("📊 ESTRUCTURA DE TABLA compras_ebay2")
print("=" * 60)

# Use psql to get column info
cmd = "docker exec supabase_db psql -U postgres -d postgres -c \"SELECT column_name, data_type, is_nullable FROM information_schema.columns WHERE table_name = 'compras_ebay2' ORDER BY ordinal_position;\""
result = exec_cmd(cmd)
print(result.get("stdout", "No output"))
if result.get("stderr"):
    print(f"STDERR: {result['stderr']}")

# Also check if there's a comprobante_url column
print("\n🔍 Buscando columna 'comprobante' o 'foto_recibo'...")
cmd = "docker exec supabase_db psql -U postgres -d postgres -c \"SELECT column_name FROM information_schema.columns WHERE table_name = 'compras_ebay2' AND column_name LIKE '%comprob%' OR column_name LIKE '%foto_rec%' OR column_name LIKE '%captura%' OR column_name LIKE '%screenshot%';\""
result = exec_cmd(cmd)
print(result.get("stdout", "No columns found"))
if result.get("stderr"):
    print(f"STDERR: {result['stderr']}")