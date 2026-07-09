import json, base64, subprocess, sys, tempfile

API = "https://mcp-server.xtremediagnostics.com/shell/exec"
KEY = "xtreme-god-v3-8f2d9a1b4c"

with open("dist-sidecar/sidecar-bundle.js", "rb") as f:
    data = f.read()

b64 = base64.b64encode(data).decode()
# Write directly via Python on the server to avoid shell arg limits
# The JSON payload with the base64 content is ~5.9MB but --data-binary should handle it
cmd = 'python3 -c "import base64; open('/tmp/sc_new.js','wb').write(base64.b64decode(open('/dev/stdin').read().strip()))" << ENDB64\n' + b64 + '\nENDB64'
payload = json.dumps({"command": cmd})

tmp = tempfile.NamedTemporaryFile(mode="w", delete=False, suffix=".json")
tmp.write(payload)
tmp.close()

print("Sending full payload via --data-binary...")
sys.stdout.flush()

r = subprocess.run(["curl", "-s", "-X", "POST", API, "-H", f"X-API-Key: {KEY}", "-H", "Content-Type: application/json", "--data-binary", f"@{tmp.name}"], capture_output=True, text=True, timeout=120)
print(f"Exit: {r.returncode}")
print(f"Out: {r.stdout.strip()[:200]}")
print(f"Err: {r.stderr.strip()[:200]}")
sys.stdout.flush()

# Now copy to container
cmd2 = 'ls -la /tmp/sc_new.js && CHATWOOT=$(docker ps --filter name=chatwoot-web --format '{{.Names}}' | head -1) && docker cp /tmp/sc_new.js $CHATWOOT:/app/public/erp-bridge/sidecar-bundle.js && echo CP_OK'
payload2 = json.dumps({"command": cmd2})
tmp2 = tempfile.NamedTemporaryFile(mode="w", delete=False, suffix=".json")
tmp2.write(payload2)
tmp2.close()

r2 = subprocess.run(["curl", "-s", "-X", "POST", API, "-H", f"X-API-Key: {KEY}", "-H", "Content-Type: application/json", "--data-binary", f"@{tmp2.name}"], capture_output=True, text=True, timeout=120)
print(f"Verify: {r2.stdout}")
