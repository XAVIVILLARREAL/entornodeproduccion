import json, base64, subprocess, sys, tempfile, os

API = "https://mcp-server.xtremediagnostics.com/shell/exec"
KEY = "xtreme-god-v3-8f2d9a1b4c"

with open("dist-sidecar/sidecar-bundle.js", "rb") as f:
    data = f.read()

# Use 50KB chunks to avoid server-side shell arg limits
CHUNK = 50000
chunks = [data[i:i+CHUNK] for i in range(0, len(data), CHUNK)]
print(f"Splitting {len(data)} bytes into {len(chunks)} chunks of 50KB")
sys.stdout.flush()

for i, chunk in enumerate(chunks):
    b64 = base64.b64encode(chunk).decode()
    op = "wb" if i == 0 else "ab"
    # Use Python on the server to write/append binary base64
    # Open file, write decoded data directly (avoids echo arg limit on server)
    # Write the base64 to a JSON payload file, Python decodes on server
    # Actually: write raw binary via Python, base64 decode on our side first
    # No: we need to send base64 safely. Let's use printf with the hex.
    # Simplest: write base64 as text via Python on server, append
    
    # Python on server: read base64 from stdin, decode, append to file
    # Use heredoc for each chunk (heredoc has no arg limit)
    cmd = f"cat << 'B64EOF' >> /tmp/sc_b64.txt\n{b64}\nB64EOF"
    payload = json.dumps({"command": cmd})
    tmp = tempfile.NamedTemporaryFile(mode="w", delete=False, suffix=".json")
    tmp.write(payload)
    tmp.close()
    r = subprocess.run(["curl", "-s", "-X", "POST", API, "-H", f"X-API-Key: {KEY}", "-H", "Content-Type: application/json", "--data-binary", f"@{tmp.name}"], capture_output=True, text=True, timeout=120)
    os.unlink(tmp.name)
    if r.returncode != 0 or "error" in r.stdout.lower() or "<title>Error" in r.stdout:
        print(f"Chunk {i+1}/{len(chunks)}: FAILED exit={r.returncode}")
        sys.stdout.flush()
    else:
        print(f"Chunk {i+1}/{len(chunks)}: OK", end=" ")
        sys.stdout.flush()

print("")
print("All chunks sent. Decoding and copying to container...")
sys.stdout.flush()

# Decode and docker cp
cmd2 = "python3 -c \"import base64; open('/tmp/sc_new.js','wb').write(base64.b64decode(open('/tmp/sc_b64.txt').read()))\" && CHATWOOT=$(docker ps --filter name=chatwoot-web --format '{{.Names}}' | head -1) && docker cp /tmp/sc_new.js $CHATWOOT:/app/public/erp-bridge/sidecar-bundle.js && ls -la /tmp/sc_new.js && echo SIDECAR_DEPLOYED"
payload = json.dumps({"command": cmd2})
tmp = tempfile.NamedTemporaryFile(mode="w", delete=False, suffix=".json")
tmp.write(payload)
tmp.close()
r = subprocess.run(["curl", "-s", "-X", "POST", API, "-H", f"X-API-Key: {KEY}", "-H", "Content-Type: application/json", "--data-binary", f"@{tmp.name}"], capture_output=True, text=True, timeout=120)
os.unlink(tmp.name)
print(f"Final: {r.stdout}")
