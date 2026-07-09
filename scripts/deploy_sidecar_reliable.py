import json, base64, subprocess, sys, tempfile, os, time

API = "https://mcp-server.xtremediagnostics.com/shell/exec"
KEY = "xtreme-god-v3-8f2d9a1b4c"

with open("dist-sidecar/sidecar-bundle.js", "rb") as f:
    data = f.read()

CHUNK = 100000  
b64_all = base64.b64encode(data).decode()
chunks = [b64_all[i:i+CHUNK] for i in range(0, len(b64_all), CHUNK)]
total = len(chunks)
print(f"Splitting {len(data)} into {total} chunks")
sys.stdout.flush()

# Clean
subprocess.run(["curl", "-s", "-X", "POST", API, "-H", f"X-API-Key: {KEY}", "-H", "Content-Type: application/json", "-d", '{"command":"rm -f /tmp/sc_b64.txt /tmp/sc_new.js" }'], capture_output=True, timeout=30)

# Sleep first to ensure rate limit is reset
time.sleep(5)

BATCH = 15  # Smaller batch to stay under 30/min
sent = 0
for batch_start in range(0, total, BATCH):
    batch_end = min(batch_start + BATCH, total)
    
    for i, b64 in enumerate(chunks[batch_start:batch_end]):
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
            print(f"FAIL {idx+1}/{total}: {r.stdout[:50]}")
            # Retry once after 4s
            time.sleep(4)
            tmp = tempfile.NamedTemporaryFile(mode="w", delete=False, suffix=".json")
            tmp.write(payload)
            tmp.close()
            r2 = subprocess.run(["curl", "-s", "-X", "POST", API, "-H", f"X-API-Key: {KEY}", "-H", "Content-Type: application/json", "--data-binary", f"@{tmp.name}"], capture_output=True, text=True, timeout=60)
            os.unlink(tmp.name)
            if "Error" in r2.stdout:
                print(f"  RETRY ALSO FAILED {idx+1}/{total}")
                sys.exit(1)
            else:
                print(f"  RETRY OK {idx+1}/{total}", end=" ")
        else:
            print(f"OK {idx+1}/{total}", end=" ")
        sys.stdout.flush()
    
    if batch_end < total:
        print(f"\n[sent {sent}, waiting 80s...]")
        sys.stdout.flush()
        time.sleep(80)

print(f"\nAll {sent} chunks sent. Decoding...")
sys.stdout.flush()

decode_cmd = "base64 -d < /tmp/sc_b64.txt > /tmp/sc_new.js && wc -c /tmp/sc_new.js"
r = subprocess.run(["curl", "-s", "-X", "POST", API, "-H", f"X-API-Key: {KEY}", "-H", "Content-Type: application/json", "-d", json.dumps({"command": decode_cmd})], capture_output=True, text=True, timeout=120)
print(f"Decode: {r.stdout.strip()}")

final_cmd = "CHATWOOT=$(docker ps --filter name=chatwoot-web --format '{{.Names}}' | head -1) && docker cp /tmp/sc_new.js $CHATWOOT:/app/public/erp-bridge/sidecar-bundle.js && docker restart $CHATWOOT && echo RESTARTED_OK"
r = subprocess.run(["curl", "-s", "-X", "POST", API, "-H", f"X-API-Key: {KEY}", "-H", "Content-Type: application/json", "-d", json.dumps({"command": final_cmd})], capture_output=True, text=True, timeout=120)
print(f"Restart: {r.stdout.strip()}")
