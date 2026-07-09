import json, base64, os, subprocess, sys

API = "https://mcp-server.xtremediagnostics.com/shell/exec"
KEY = "xtreme-god-v3-8f2d9a1b4c"

# Read and split sidecar bundle
with open("dist-sidecar/sidecar-bundle.js", "rb") as f:
    data = f.read()

CHUNK = 400000
chunks = [data[i:i+CHUNK] for i in range(0, len(data), CHUNK)]
print(f"Splitting {len(data)} bytes into {len(chunks)} chunks")

# Initialize file on server (first chunk)
b64 = base64.b64encode(chunks[0]).decode()
cmd = f"echo '{b64}' > /tmp/sc_new.b64"
payload = json.dumps({"command": cmd})
r = subprocess.run(["curl", "-s", "-X", "POST", API, "-H", f"X-API-Key: {KEY}", "-H", "Content-Type: application/json", "-d", payload], capture_output=True, text=True, timeout=30)
print(f"Chunk 0: {r.stdout[:100] if r.stdout else 'sent'}")

# Append remaining chunks
for i, chunk in enumerate(chunks[1:], 1):
    b64 = base64.b64encode(chunk).decode()
    cmd = f"echo '{b64}' >> /tmp/sc_new.b64"
    payload = json.dumps({"command": cmd})
    r = subprocess.run(["curl", "-s", "-X", "POST", API, "-H", f"X-API-Key: {KEY}", "-H", "Content-Type: application/json", "-d", payload], capture_output=True, text=True, timeout=30)
    print(f"Chunk {i}/{len(chunks)-1}: {r.stdout[:100] if r.stdout else 'sent'}")
    sys.stdout.flush()

# Final: decode and copy to container
cmd = "base64 -d < /tmp/sc_new.b64 > /tmp/sc_new.js && CHATWOOT=$(docker ps --filter name=chatwoot-web --format '{{.Names}}' | head -1) && docker cp /tmp/sc_new.js $CHATWOOT:/app/public/erp-bridge/sidecar-bundle.js && echo SIDECAR_DEPLOYED"
payload = json.dumps({"command": cmd})
r = subprocess.run(["curl", "-s", "-X", "POST", API, "-H", f"X-API-Key: {KEY}", "-H", "Content-Type: application/json", "-d", payload], capture_output=True, text=True, timeout=30)
print(f"Final: {r.stdout}")

print("Deploy complete")
