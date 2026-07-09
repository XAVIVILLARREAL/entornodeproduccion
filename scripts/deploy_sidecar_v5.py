import json, base64, subprocess, sys, tempfile, os

API = "https://mcp-server.xtremediagnostics.com/shell/exec"
KEY = "xtreme-god-v3-8f2d9a1b4c"

with open("dist-sidecar/sidecar-bundle.js", "rb") as f:
    data = f.read()

CHUNK = 50000
chunks = [data[i:i+CHUNK] for i in range(0, len(data), CHUNK)]
total = len(chunks)
print(f"Splitting {len(data)} bytes into {total} chunks")
sys.stdout.flush()

for i, chunk in enumerate(chunks):
    b64 = base64.b64encode(chunk).decode()
    mode = "'ab'"
    if i == 0:
        # Initialize: write fresh
        cmd = "python3 -c \"import base64; open('/tmp/sc_b64.txt','wb').write('" + b64 + "'.encode())\""
    else:
        cmd = "python3 -c \"import base64; open('/tmp/sc_b64.txt','ab').write('" + b64 + "'.encode())\""
    
    payload = json.dumps({"command": cmd})
    tmp = tempfile.NamedTemporaryFile(mode="w", delete=False, suffix=".json")
    tmp.write(payload)
    tmp.close()
    r = subprocess.run(["curl", "-s", "-X", "POST", API, "-H", f"X-API-Key: {KEY}", "-H", "Content-Type: application/json", "--data-binary", f"@{tmp.name}"], capture_output=True, text=True, timeout=120)
    os.unlink(tmp.name)
    
    is_error = r.returncode != 0 or "<title>Error" in r.stdout
    if is_error:
        print(f"Chunk {i+1}/{total}: FAIL r={r.returncode} err={r.stderr[:60]}")
    else:
        out_clean = r.stdout.strip()[:30]
        print(f"Chunk {i+1}/{total}: OK out={out_clean}")
    sys.stdout.flush()

print("All chunks sent. Decoding...")
sys.stdout.flush()

# Decode and copy to container
decode_cmd = "python3 -c \"import base64; open('/tmp/sc_new.js','wb').write(base64.b64decode(open('/tmp/sc_b64.txt').read()))\" && CHATWOOT=$(docker ps --filter name=chatwoot-web --format '{{.Names}}' | head -1) && docker cp /tmp/sc_new.js $CHATWOOT:/app/public/erp-bridge/sidecar-bundle.js && ls -la /tmp/sc_new.js && echo OK"
payload = json.dumps({"command": decode_cmd})
tmp = tempfile.NamedTemporaryFile(mode="w", delete=False, suffix=".json")
tmp.write(payload)
tmp.close()
r = subprocess.run(["curl", "-s", "-X", "POST", API, "-H", f"X-API-Key: {KEY}", "-H", "Content-Type: application/json", "--data-binary", f"@{tmp.name}"], capture_output=True, text=True, timeout=120)
os.unlink(tmp.name)
print(f"Decode result: {r.stdout.strip()}")
