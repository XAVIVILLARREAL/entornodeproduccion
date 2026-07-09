import json, tempfile, subprocess, os

API = "https://mcp-server.xtremediagnostics.com/shell/exec"
KEY = "xtreme-god-v3-8f2d9a1b4c"

# Check what files exist
cmds = [
    "ls -la /tmp/sc_* 2>/dev/null; echo SEP",
    "find /tmp -name 'sc_b64*' -o -name 'sc_new*' 2>/dev/null; echo SEP",
    "docker exec compose-compress-primary-pixel-j3w4i4-chatwoot-web-1 ls -la /app/public/erp-bridge/ 2>/dev/null; echo SEP",
]

for cmd in cmds:
    payload = json.dumps({"command": cmd})
    tmp = tempfile.NamedTemporaryFile(mode="w", delete=False, suffix=".json")
    tmp.write(payload)
    tmp.close()
    r = subprocess.run(["curl", "-s", "-X", "POST", API, "-H", f"X-API-Key: {KEY}", "-H", "Content-Type: application/json", "--data-binary", f"@{tmp.name}"], capture_output=True, text=True, timeout=30)
    os.unlink(tmp.name)
    print(r.stdout[:300])
    print("---")
