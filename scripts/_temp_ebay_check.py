import urllib.request
import ssl

ctx = ssl.create_default_context()
ctx.check_hostname = False
ctx.verify_mode = ssl.CERT_NONE

def exec_cmd(cmd):
    encoded = urllib.request.quote(cmd)
    url = f"https://mcp-server.xtremediagnostics.com/shell/exec?cmd={encoded}"
    req = urllib.request.Request(url)
    req.add_header("X-API-Key", "xtreme-god-v3-8f2d9a1b4c")
    req.add_header("User-Agent", "Mozilla/5.0")
    with urllib.request.urlopen(req, context=ctx, timeout=30) as resp:
        return resp.read().decode('utf-8')

# 1. Listar archivos en el contenedor ebay_stealth_bot
print("=" * 60)
print("ARCHIVOS EN EL CONTENEDOR ebay_stealth_bot:")
print("=" * 60)
result = exec_cmd("docker exec ebay_stealth_bot ls -la /app/")
print(result)

# 2. Verificar si hay directorio de backups o versiones viejas
print("=" * 60)
print("ESTRUCTURA DE DIRECTORIOS:")
print("=" * 60)
result = exec_cmd("docker exec ebay_stealth_bot find /app -name '*.py' 2>/dev/null")
print(result)