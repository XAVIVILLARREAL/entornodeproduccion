import json, base64, subprocess, sys, tempfile, os, time

API = "https://mcp-server.xtremediagnostics.com/shell/exec"
KEY = "xtreme-god-v3-8f2d9a1b4c"

tarfile = sys.argv[1]
target_container = "compose-compress-primary-pixel-j3w4i4-erp-app-1"

with open(tarfile, "rb") as f:
    data = f.read()

CHUNK = 100000
b64_all = base64.b64encode(data).decode()
chunks = [b64_all[i:i+CHUNK] for i in range(0, len(b64_all), CHUNK)]
total = len(chunks)
print(f"Deploying {tarfile}: {len(data)} bytes in {total} chunks -> {target_container}")
sys.stdout.flush()

subprocess.run(["curl", "-s", "-X", "POST", API, "-H", f"X-API-Key: {KEY}", "-H", "Content-Type: application/json", "-d", '{"command":"rm -f /tmp/dist_b64.txt /tmp/dist_new.tar.gz 2>/dev/null"}'], capture_output=True, timeout=30)

BATCH = 25
sent = 0
for batch_start in range(0, total, BATCH):
    batch_end = min(batch_start + BATCH, total)
    for i, b64 in enumerate(chunks[batch_start:batch_end]):
        idx = batch_start + i
        op = ">" if idx == 0 else ">>"
        cmd = f"echo '{b64}' {op} /tmp/dist_b64.txt"
        payload = json.dumps({"command": cmd})
        tmp = tempfile.NamedTemporaryFile(mode="w", delete=False, suffix=".json")
        tmp.write(payload)
        tmp.close()
        r = subprocess.run(["curl", "-s", "-X", "POST", API, "-H", f"X-API-Key: {KEY}", "-H", "Content-Type: application/json", "--data-binary", f"@{tmp.name}"], capture_output=True, text=True, timeout=60)
        os.unlink(tmp.name)
        sent += 1
        failed = "Error" in r.stdout or r.returncode != 0
        if failed:
            print(f"FAIL {idx+1}/{total}")
        else:
            print(f"OK {idx+1}/{total}", end=" ")
        sys.stdout.flush()
    if batch_end < total:
        print(f"\n[sent {sent}, waiting 70s...]")
        time.sleep(70)

print(f"\nAll {sent} chunks sent. Decoding + extracting...")
sys.stdout.flush()

# Decode and extract inside erp-app container
extract_cmd = f"base64 -d < /tmp/dist_b64.txt > /tmp/dist_new.tar.gz && docker cp /tmp/dist_new.tar.gz {target_container}:/tmp/dist_new.tar.gz && docker exec {target_container} sh -c \"cd /app && tar xzf /tmp/dist_new.tar.gz && rm /tmp/dist_new.tar.gz\" && echo DEPLOYED_OK"
payload = json.dumps({"command": extract_cmd})
r = subprocess.run(["curl", "-s", "-X", "POST", API, "-H", f"X-API-Key: {KEY}", "-H", "Content-Type: application/json", "-d", payload], capture_output=True, text=True, timeout=120)
print(f"Result: {r.stdout.strip()[:200]}")
