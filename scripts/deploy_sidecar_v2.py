import json, base64, os, subprocess, sys, tempfile

API = "https://mcp-server.xtremediagnostics.com/shell/exec"
KEY = "xtreme-god-v3-8f2d9a1b4c"

with open("dist-sidecar/sidecar-bundle.js", "rb") as f:
    data = f.read()

CHUNK = 400000
chunks = [data[i:i+CHUNK] for i in range(0, len(data), CHUNK)]
print(f"Splitting {len(data)} bytes into {len(chunks)} chunks")
sys.stdout.flush()

for i, chunk in enumerate(chunks):
    b64 = base64.b64encode(chunk).decode()
    op = ">" if i == 0 else ">>"
    cmd = f"echo '{b64}' {op} /tmp/sc_new.b64"
    payload = json.dumps({"command": cmd})
    # Write to temp file to avoid "Argument list too long"
    tmp = tempfile.NamedTemporaryFile(mode="w", delete=False, suffix=".json")
    tmp.write(payload)
    tmp.close()
    r = subprocess.run(["curl", "-s", "-X", "POST", API, "-H", f"X-API-Key: {KEY}", "-H", "Content-Type: application/json", "--data-binary", f"@{tmp.name}"], capture_output=True, text=True, timeout=60)
    os.unlink(tmp.name)
    out = r.stdout.strip()[:80] if r.stdout else ""
    err = r.stderr.strip()[:80] if r.stderr else ""
    print(f"  Chunk {i+1}/{len(chunks)}: exit={r.returncode} out={out} err={err}")
    sys.stdout.flush()

# Final decode + docker cp
cmd = "base64 -d < /tmp/sc_new.b64 > /tmp/sc_new.js && CHATWOOT=$(docker ps --filter name=chatwoot-web --format '{{.Names}}' | head -1) && docker cp /tmp/sc_new.js $CHATWOOT:/app/public/erp-bridge/sidecar-bundle.js && echo SIDECAR_DEPLOYED_OK"
payload = json.dumps({"command": cmd})
tmp = tempfile.NamedTemporaryFile(mode="w", delete=False, suffix=".json")
tmp.write(payload)
tmp.close()
r = subprocess.run(["curl", "-s", "-X", "POST", API, "-H", f"X-API-Key: {KEY}", "-H", "Content-Type: application/json", "--data-binary", f"@{tmp.name}"], capture_output=True, text=True, timeout=60)
os.unlink(tmp.name)
print(f"Final: {r.stdout}")
print("Deploy complete")
