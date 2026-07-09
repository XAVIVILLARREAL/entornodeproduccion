# Write credentials for migrated tunnel + start it
$ep = "https://mcp-server.xtremediagnostics.com/shell/exec"
$ak = "xtreme-god-v3-8f2d9a1b4c"

function Invoke-MCP {
    param([string]$Command)
    $enc = [System.Uri]::EscapeDataString($Command)
    $uri = "$($ep)?cmd=$enc"
    try {
        $r = Invoke-WebRequest -Uri $uri -Method GET -Headers @{"X-API-Key"=$ak} -UseBasicParsing -TimeoutSec 30
        Write-Output $r.Content
    } catch {
        Write-Output "ERROR: $($_.Exception.Message)"
    }
}

Write-Output "=== STOP OLD TUNNELS ==="
# Stop Quick Tunnel but NOT Docker tunnels (different UID)
$stop = Invoke-MCP "pkill -f 'cloudflared tunnel --url' 2>/dev/null; sleep 2; echo 'QUICK_STOPPED'"
Write-Output $stop

Write-Output "=== WRITE CREDENTIALS ==="
$creds = Invoke-MCP "python3 << 'PYEOF'
import json, base64
t = 'eyJhIjoiYzAwZjE3NWZmZDg3NTk5MzMyYWE5Njk1ZmU1MjcxN2YiLCJ0IjoiYTUzMzFlZDktNDNlMC00NDc2LTgxMTAtNjBjMDc2NmFhZTM5IiwicyI6IkQ3SEZPWlArY05lbFA0NjBwVVEydFlNYmxsRCtVbmFmQktiSWNxczF3MWpyUmxlNUl5OUFhaHZYOVRwdFQ0L2YxaVN1T3l6OERJVjAxOVdiVkNEL3lRPT0ifQ=='
p = json.loads(base64.b64decode(t + '==='))
c = {'AccountTag': p['a'], 'TunnelID': p['t'], 'TunnelSecret': p['s']}
import os
os.makedirs('/root/.cloudflared', exist_ok=True)
json.dump(c, open('/root/.cloudflared/a5331ed9-43e0-4476-8110-60c0766aae39.json', 'w'))
print('CREDS_OK')
PYEOF"
Write-Output $creds

Write-Output "=== VERIFY CREDENTIALS ==="
$v = Invoke-MCP "python3 -c 'import json; d=json.load(open(\"/root/.cloudflared/a5331ed9-43e0-4476-8110-60c0766aae39.json\")); print(\"VALID:\", list(d.keys()), len(d[\"TunnelSecret\"]))'"
Write-Output $v

Write-Output "=== START TUNNEL (remote config) ==="
$start = Invoke-MCP "nohup cloudflared tunnel --credentials-file /root/.cloudflared/a5331ed9-43e0-4476-8110-60c0766aae39.json run a5331ed9-43e0-4476-8110-60c0766aae39 > /tmp/mt5.log 2>&1 & sleep 8; tail -8 /tmp/mt5.log"
Write-Output $start

Write-Output "DONE"
