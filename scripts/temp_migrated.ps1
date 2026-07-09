# Write proper credentials and restart tunnel with remote config
$ep = "https://mcp-server.xtremediagnostics.com/shell/exec"
$ak = "xtreme-god-v3-8f2d9a1b4c"

function Invoke-MCP {
    param([string]$Command)
    $enc = [System.Uri]::EscapeDataString($Command)
    $uri = "$($ep)?cmd=$enc"
    try {
        $r = Invoke-WebRequest -Uri $uri -Method GET -Headers @{"X-API-Key"=$ak} -UseBasicParsing -TimeoutSec 20
        Write-Output $r.Content
    } catch {
        Write-Output "ERROR: $($_.Exception.Message)"
    }
}

Write-Output "=== KILL OLD TUNNEL ==="
$kill = Invoke-MCP "pkill -x cloudflared 2>/dev/null; sleep 2; echo 'KILLED'"
Write-Output $kill

Write-Output "=== WRITE CREDENTIALS ==="
$creds = Invoke-MCP "python3 << 'PYEOF'
import json, base64
token = 'eyJhIjoiYzAwZjE3NWZmZDg3NTk5MzMyYWE5Njk1ZmU1MjcxN2YiLCJ0IjoiYTUzMzFlZDktNDNlMC00NDc2LTgxMTAtNjBjMDc2NmFhZTM5IiwicyI6IkQ3SEZPWlArY05lbFA0NjBwVVEydFlNYmxsRCtVbmFmQktiSWNxczF3MWpyUmxlNUl5OUFhaHZYOVRwdFQ0L2YxaVN1T3l6OERJVjAxOVdiVkNEL3lRPT0ifQ=='
pl = json.loads(base64.b64decode(token + '==='))
creds = {'AccountTag': pl['a'], 'TunnelID': pl['t'], 'TunnelSecret': pl['s']}
f = open('/root/.cloudflared/a5331ed9-43e0-4476-8110-60c0766aae39.json', 'w')
json.dump(creds, f)
f.close()
print('CREDS_OK')
nf = open('/root/.cloudflared/a5331ed9-43e0-4476-8110-60c0766aae39.json')
print(nf.read())
nf.close()
PYEOF"
Write-Output $creds

Write-Output "=== START TUNNEL (with remote config) ==="
$start = Invoke-MCP "mkdir -p /root/.cloudflared && nohup cloudflared tunnel --credentials-file /root/.cloudflared/a5331ed9-43e0-4476-8110-60c0766aae39.json run a5331ed9-43e0-4476-8110-60c0766aae39 > /tmp/mt4.log 2>&1 & sleep 8; tail -10 /tmp/mt4.log"
Write-Output $start

Write-Output "DONE"
