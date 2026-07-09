import json, tempfile, subprocess, os, time

API = "https://mcp-server.xtremediagnostics.com/shell/exec"
KEY = "xtreme-god-v3-8f2d9a1b4c"

# Check if chatwoot-web already has updated files from CI/CD
# First check container uptime to see if restarted
cmds = [
    "docker inspect compose-compress-primary-pixel-j3w4i4-chatwoot-web-1 --format '{{.State.StartedAt}}' 2>/dev/null",
    "docker exec compose-compress-primary-pixel-j3w4i4-chatwoot-web-1 wc -c /app/public/erp-bridge/sidecar-bundle.js 2>/dev/null",
    "docker exec compose-compress-primary-pixel-j3w4i4-chatwoot-web-1 wc -c /app/public/erp-bridge/erp-bridge.js 2>/dev/null",
]

for cmd in cmds:
    payload = json.dumps({"command": cmd})
    tmp = tempfile.NamedTemporaryFile(mode="w", delete=False, suffix=".json")
    tmp.write(payload)
    tmp.close()
    r = subprocess.run(["curl", "-s", "-X", "POST", API, "-H", f"X-API-Key: {KEY}", "-H", "Content-Type: application/json", "--data-binary", f"@{tmp.name}"], capture_output=True, text=True, timeout=30)
    os.unlink(tmp.name)
    print(cmd[:50] + "...")
    print(r.stdout.strip())
    print("---")
    time.sleep(0.5)
