import json, tempfile, subprocess, os

API = "https://mcp-server.xtremediagnostics.com/shell/exec"
KEY = "xtreme-god-v3-8f2d9a1b4c"

# Check file size
payload = json.dumps({"command": "ls -la /tmp/sc_b64.txt && wc -c /tmp/sc_b64.txt"})
tmp = tempfile.NamedTemporaryFile(mode="w", delete=False, suffix=".json")
tmp.write(payload)
tmp.close()
r = subprocess.run(["curl", "-s", "-X", "POST", API, "-H", f"X-API-Key: {KEY}", "-H", "Content-Type: application/json", "--data-binary", f"@{tmp.name}"], capture_output=True, text=True, timeout=30)
os.unlink(tmp.name)
print("CHECK:", r.stdout)
print("ERR:", r.stderr)
