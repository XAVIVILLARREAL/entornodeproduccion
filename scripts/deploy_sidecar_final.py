import json, base64, subprocess, sys, tempfile, os, time

API = "https://mcp-server.xtremediagnostics.com/shell/exec"
KEY = "xtreme-god-v3-8f2d9a1b4c"

with open("dist-sidecar/sidecar-bundle.js", "rb") as f:
    data = f.read()

# Use 100KB chunks - small enough for echo, manageable count
CHUNK = 100000  
b64_all = base64.b64encode(data).decode()
chunks = [b64_all[i:i+CHUNK] for i in range(0, len(b64_all), CHUNK)]
total = len(chunks)
print(f"Splitting {len(data)} into {total} base64 chunks")
sys.stdout.flush()

# Clean up first
subprocess.run(["curl", "-s", "-X", "POST", API, "-H", f"X-API-Key: {KEY}", "-H", "Content-Type: application/json", "-d", '{"command":"rm -f /tmp/sc_b64.txt /tmp/sc_new.js" }'], capture_output=True, timeout=30)

# Rate limit budget: 30 calls per minute
# With 60 chunks, need 2 minutes. Do 25 chunks per batch, 70s pause.

BATCH = 25
sent = 0
for batch_start in range(0, total, BATCH):
    batch_end = min(batch_start + BATCH, total)
    batch_chunks = chunks[batch_start:batch_end]
    
    for i, b64 in enumerate(batch_chunks):
        idx = batch_start + i
        op = ">" if idx == 0 else ">>"
        cmd = f"echo '{b64}' {op} /tmp/sc_b64.txt"
        payload = json.dumps({"command": cmd})
        tmp = tempfile.NamedTemporaryFile(mode="w", delete=False, suffix=".json")
        tmp.write(payload)
        tmp.close()
        r = subprocess.run(["curl", "-s", "-X", "POST", API, "-H", f"X-API-Key: {KEY}", "-H", "Content-Type: application/json", "--data-binary", f"@{tmp.name}"], capture_output=True, text=True, timeout=60)
        os.unlink(tmp.name)
        sent += 1
        
        failed = "Error" in r.stdout or "error" in r.stdout.lower() or r.returncode != 0
        if failed:
            print(f"FAIL chunk {idx+1}/{total}: {r.stdout[:80]}")
        else:
            print(f"OK {idx+1}/{total}", end=" ")
        sys.stdout.flush()
    
    if batch_end < total:
        print(f"\n[sent {sent}, waiting 70s...]")
        sys.stdout.flush()
        time.sleep(70)

print(f"\nAll {sent} chunks sent. Decoding...")
sys.stdout.flush()

# Decode - use busybox base64 since python3 is not available
decode_cmd = "base64 -d < /tmp/sc_b64.txt > /tmp/sc_new.js && wc -c /tmp/sc_new.js"
payload = json.dumps({"command": decode_cmd})
r = subprocess.run(["curl", "-s", "-X", "POST", API, "-H", f"X-API-Key: {KEY}", "-H", "Content-Type: application/json", "-d", payload], capture_output=True, text=True, timeout=120)
print(f"Decode: {r.stdout.strip()}")
sys.stdout.flush()

# Copy to container and restart
final_cmd = "CHATWOOT=$(docker ps --filter name=chatwoot-web --format '{{.Names}}' | head -1) && docker cp /tmp/sc_new.js $CHATWOOT:/app/public/erp-bridge/sidecar-bundle.js && docker restart $CHATWOOT && echo RESTARTED_OK"
payload = json.dumps({"command": final_cmd})
r = subprocess.run(["curl", "-s", "-X", "POST", API, "-H", f"X-API-Key: {KEY}", "-H", "Content-Type: application/json", "-d", payload], capture_output=True, text=True, timeout=120)
print(f"Restart: {r.stdout.strip()}")
