# Final attempt - write credentials via python3 directly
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

# Use different approach: write JSON via python3 heredoc
# The Python code uses single quotes so PowerShell doesn't interpolate
Write-Output "=== WRITE CREDENTIALS (python3) ==="
$result = Invoke-MCP "python3 << 'PYEOF'
import json
creds = {
    'AccountTag': 'c00f175ffd87599332aa9695fe52717f',
    'TunnelID': 'a5331ed9-43e0-4476-8110-60c0766aae39',
    'TunnelSecret': 'D7HFOPZP+cNelP460pUQ2tYMbllD+UnafBKbBIcqs1w1jrRle5Iy9AahvX9RptT4/f2iSuOyz8DIjV019VbVCD/yQ=='
}
with open('/etc/cloudflared/a5331ed9-43e0-4476-8110-60c0766aae39.json', 'w') as f:
    json.dump(creds, f)
with open('/etc/cloudflared/a5331ed9-43e0-4476-8110-60c0766aae39.json', 'r') as f:
    print(f.read())
PYEOF"
Write-Output $result

# Verify JSON is valid
Write-Output "`n=== VERIFY JSON ==="
$verify = Invoke-MCP "python3 -c 'import json; f=open(\"/etc/cloudflared/a5331ed9-43e0-4476-8110-60c0766aae39.json\"); d=json.load(f); print(\"VALID:\", list(d.keys()))'"
Write-Output $verify

# Restart tunnel with config
Write-Output "`n=== RESTART TUNNEL WITH CONFIG ==="
$start = Invoke-MCP "pkill -x cloudflared 2>/dev/null; sleep 2; nohup cloudflared tunnel --config /etc/cloudflared/config-ssh.yml run > /tmp/mt2.log 2>&1 & sleep 6; tail -5 /tmp/mt2.log 2>&1"
Write-Output $start

# Verify
Write-Output "`n=== STATUS ==="
$stat = Invoke-MCP "ps aux | grep 'cloudflared' | grep -v grep | grep -v defunct | head -2"
Write-Output $stat

Write-Output "`nDONE"
