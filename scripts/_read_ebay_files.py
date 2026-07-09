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

def read_file_cat(filename):
    """Read a file from the ebay container"""
    cmd = f"docker exec ebay_stealth_bot cat /app/{filename}"
    result = exec_cmd(cmd)
    return result.get("stdout", ""), result.get("stderr", ""), result.get("code", -1)

def read_logs():
    """Read last 100 lines of container logs"""
    cmd = "docker logs --tail 100 ebay_stealth_bot"
    result = exec_cmd(cmd)
    return result.get("stdout", ""), result.get("stderr", "")

# Files to download
files = [
    "ebay_playwright_scraper.py",
    "ebay_stealth_scraper.py",
    "ebay_api_scraper.py",
]

for fname in files:
    content, stderr, code = read_file_cat(fname)
    # Save locally
    local_name = f"scripts/ebay_remote_{fname}"
    with open(local_name, "w", encoding="utf-8") as f:
        f.write(content)
    print(f"✅ Saved: {local_name} ({len(content)} bytes, exit={code})")
    if stderr:
        print(f"   stderr: {stderr[:200]}")

# Read logs
print("\n📜 Reading container logs...")
stdout, stderr = read_logs()

# Save logs
with open("scripts/ebay_container_logs.txt", "w", encoding="utf-8") as f:
    f.write("=== STDOUT ===\n")
    f.write(stdout)
    f.write("\n=== STDERR ===\n")
    f.write(stderr)
print(f"✅ Logs saved ({len(stdout)} bytes stdout, {len(stderr)} bytes stderr)")

# Also check directory contents
print("\n📁 Checking logs/ and screenshots/ directories...")
cmd = "docker exec ebay_stealth_bot sh -c 'ls -la /app/logs/ /app/screenshots/ /app/debug/ /app/fotos/ 2>/dev/null'"
result = exec_cmd(cmd)
print(result.get("stdout", "No output"))

# Check if the bot process is running
print("\n🔍 Checking running processes in container...")
cmd = "docker exec ebay_stealth_bot ps aux 2>/dev/null || docker exec ebay_stealth_bot sh -c 'ps aux'"
result = exec_cmd(cmd)
print(result.get("stdout", "No output"))
if result.get("stderr"):
    print(f"stderr: {result['stderr'][:200]}")