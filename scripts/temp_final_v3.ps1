# Generate proper credentials file with Python (fixed encoding)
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

Write-Output "=== WRITE CREDENTIALS WITH PYTHON (direct hex) ==="
# Use Python single-line to avoid quoting issues
$creds = Invoke-MCP "python3 -c 'import base64,json;s=\"D7HFOPZP+cNelP460pUQ2tYMbllD+UnafBKbBIcqs1w1jrRle5Iy9AahvX9RptT4/f2iSuOyz8DIjV019VbVCD/yQ==\";b=base64.b64decode(s);creds={\"AccountTag\":\"c00f175ffd87599332aa9695fe52717f\",\"TunnelID\":\"a5331ed9-43e0-4476-8110-60c0766aae39\",\"TunnelSecret\":base64.b64encode(b).decode()};open(\"/etc/cloudflared/creds.json\",\"w\").write(json.dumps(creds));print(\"OK:\",len(json.load(open(\"/etc/cloudflared/creds.json\"))))'"
Write-Output $creds

# Verify the file
Write-Output "`n=== VERIFY CREDENTIALS FILE ==="
$v = Invoke-MCP "cat /etc/cloudflared/creds.json && echo '' && python3 -c 'import json; d=json.load(open(\"/etc/cloudflared/creds.json\")); print(\"Valid keys:\", list(d.keys())); print(\"Secret len:\", len(d[\"TunnelSecret\"]))'"
Write-Output $v

# Update config to use new creds file
Write-Output "`n=== UPDATE CONFIG ==="
$cfg = Invoke-MCP "cat > /etc/cloudflared/config-ssh.yml << 'CFGEOF'
tunnel: a5331ed9-43e0-4476-8110-60c0766aae39
credentials-file: /etc/cloudflared/creds.json
ingress:
  - hostname: ssh.xtremediagnostics.com
    service: ssh://localhost:22
  - service: http_status:404
CFGEOF
cat /etc/cloudflared/config-ssh.yml"
Write-Output $cfg

# Restart
Write-Output "`n=== RESTART ==="
$start = Invoke-MCP "pkill -x cloudflared 2>/dev/null; sleep 3; nohup cloudflared tunnel --config /etc/cloudflared/config-ssh.yml run > /tmp/mt3.log 2>&1 & sleep 6; head -15 /tmp/mt3.log"
Write-Output $start

Write-Output "`nDONE"
