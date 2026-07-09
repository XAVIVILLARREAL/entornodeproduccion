import json, base64, subprocess, sys, tempfile, os, time

API = "https://mcp-server.xtremediagnostics.com/shell/exec"
KEY = "xtreme-god-v3-8f2d9a1b4c"

with open("dist-sidecar/sidecar-bundle.js", "rb") as f:
    data = f.read()

CHUNK = 50000
chunks = [data[i:i+CHUNK] for i in range(0, len(data), CHUNK)]
total = len(chunks)
print(f"Splitting {len(data)} bytes into {total} chunks")
sys.stdout.flush()

# First, clean up any old file on the server
cmd_init = "rm -f /tmp/sc_b64.txt /tmp/sc_new.js 2>/dev/null; echo INIT_OK"
payload = json.dumps({"command": cmd_init})
tmp = tempfile.NamedTemporaryFile(mode="w", delete=False, suffix=".json")
tmp.write(payload)
tmp.close()
subprocess.run(["curl", "-s", "-X", "POST", API, "-H", f"X-API-Key: {KEY}", "-H", "Content-Type: application/json", "--data-binary", f"@{tmp.name}"], capture_output=True, text=True, timeout=30)
os.unlink(tmp.name)
print("Server cleaned up")

BATCH = 25
for batch_start in range(0, total, BATCH):
    batch_end = min(batch_start + BATCH, total)
    batch_chunks = chunks[batch_start:batch_end]
    
    for i, chunk in enumerate(batch_chunks):
        idx = batch_start + i
        b64 = base64.b64encode(chunk).decode()
        
        if idx == 0:
            cmd = f"python3 -c \"import base64; open('/tmp/sc_b64.txt','wb').write('{b64}'.encode())\""
        else:
            cmd = f"python3 -c \"import base64; open('/tmp/sc_b64.txt','ab').write('{b64}'.encode())\""
        
        payload = json.dumps({"command": cmd})
        tmp = tempfile.NamedTemporaryFile(mode="w", delete=False, suffix=".json")
        tmp.write(payload)
        tmp.close()
        r = subprocess.run(["curl", "-s", "-X", "POST", API, "-H", f"X-API-Key: {KEY}", "-H", "Content-Type: application/json", "--data-binary", f"@{tmp.name}"], capture_output=True, text=True, timeout=120)
        os.unlink(tmp.name)
        
        if "Rate limit exceeded" in r.stdout or "Rate limit" in r.stderr:
            print(f"Chunk {idx+1}/{total}: RATE LIMITED - waiting 60s...")
            sys.stdout.flush()
            time.sleep(60)
            # Retry this chunk
            payload = json.dumps({"command": cmd})
            tmp2 = tempfile.NamedTemporaryFile(mode="w", delete=False, suffix=".json")
            tmp2.write(payload)
            tmp2.close()
            r = subprocess.run(["curl", "-s", "-X", "POST", API, "-H", f"X-API-Key: {KEY}", "-H", "Content-Type: application/json", "--data-binary", f"@{tmp2.name}"], capture_output=True, text=True, timeout=120)
            os.unlink(tmp2.name)
        
        is_error = r.returncode != 0 or "<title>Error" in r.stdout
        if is_error:
            print(f"Chunk {idx+1}/{total}: FAIL r={r.returncode}")
        else:
            print(f"Chunk {idx+1}/{total}: OK", end=" ")
        sys.stdout.flush()
    
    if batch_end < total:
        print(f"\nBatch done. Waiting 70s before next batch...")
        sys.stdout.flush()
        time.sleep(70)

print("\nAll chunks sent. Decoding...")
sys.stdout.flush()

# Decode and copy
decode_cmd = "python3 -c \"import base64; open('/tmp/sc_new.js','wb').write(base64.b64decode(open('/tmp/sc_b64.txt').read()))\" && CHATWOOT=$(docker ps --filter name=chatwoot-web --format '{{.Names}}' | head -1) && docker cp /tmp/sc_new.js $CHATWOOT:/app/public/erp-bridge/sidecar-bundle.js && wc -c /tmp/sc_new.js && echo OK"
payload = json.dumps({"command": decode_cmd})
tmp = tempfile.NamedTemporaryFile(mode="w", delete=False, suffix=".json")
tmp.write(payload)
tmp.close()
r = subprocess.run(["curl", "-s", "-X", "POST", API, "-H", f"X-API-Key: {KEY}", "-H", "Content-Type: application/json", "--data-binary", f"@{tmp.name}"], capture_output=True, text=True, timeout=120)
os.unlink(tmp.name)
print(f"Decode: {r.stdout.strip()}")
