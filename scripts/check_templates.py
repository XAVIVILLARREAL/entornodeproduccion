import json, tempfile, subprocess, os, time

API = "https://mcp-server.xtremediagnostics.com/shell/exec"
KEY = "xtreme-god-v3-8f2d9a1b4c"

cmd1 = "docker inspect compose-compress-primary-pixel-j3w4i4-chatwoot-web-1 --format '{{.Created}}' 2>/dev/null"
cmd2 = "docker exec compose-compress-primary-pixel-j3w4i4-postgres-db-1 sh -c \"psql -U postgres -d postgres -c \\\\\\\"SELECT id, name, blocks FROM plantillas WHERE status='active' ORDER BY use_count DESC LIMIT 3;\\\\\\\"\""

for cmd in [cmd1, cmd2]:
    payload = json.dumps({"command": cmd})
    tmp = tempfile.NamedTemporaryFile(mode="w", delete=False, suffix=".json")
    tmp.write(payload)
    tmp.close()
    r = subprocess.run(["curl", "-s", "-X", "POST", API, "-H", f"X-API-Key: {KEY}", "-H", "Content-Type", "application/json", "--data-binary", f"@{tmp.name}"], capture_output=True, text=True, timeout=30)
    os.unlink(tmp.name)
    print(r.stdout[:600])
    print("---")
    time.sleep(1.5)
