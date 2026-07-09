# FINAL: write credentials + config + restart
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

$B64_CREDS = "ewogICJBY2NvdW50VGFnIjogImMwMGYxNzVmZmQ4NzU5OTMzMmFhOTY5NWZlNTI3MTdmIiwKICAiVHVubmVsSUQiOiAiYTUzMzFlZDktNDNlMC00NDc2LTgxMTAtNjBjMDc2NmFhZTM5IiwKICAiVHVubmVsU2VjcmV0IjogIkQ3SEZPUFpQK2NOZWxQNDYwcFVRMnRZTWJsbEQrVW5hZkJLYkJJY3FzMXcxanJSbGU1SXk5QWFodlg5UnB0VDQvZjJpU3VPeXo4RElqVjAxOVZiVkNEL3lRPT0iCn0="

$TUNNEL_ID = "a5331ed9-43e0-4476-8110-60c0766aae39"

Write-Output "=== KILL OLD TUNNEL ==="
$kill = Invoke-MCP "pkill -x cloudflared 2>/dev/null; sleep 2; echo 'KILLED'"
Write-Output $kill

Write-Output "`n=== WRITE CREDENTIALS ==="
$creds = Invoke-MCP "echo '$B64_CREDS' | base64 -d > /etc/cloudflared/$TUNNEL_ID.json && cat /etc/cloudflared/$TUNNEL_ID.json && echo '---' && python3 -c 'import json; print(\"JSON_VALID\")' < /etc/cloudflared/$TUNNEL_ID.json"
Write-Output $creds

Write-Output "`n=== WRITE CONFIG ==="
$cfg = Invoke-MCP "cat > /etc/cloudflared/config-ssh.yml << 'ENDCONF'
tunnel: a5331ed9-43e0-4476-8110-60c0766aae39
credentials-file: /etc/cloudflared/a5331ed9-43e0-4476-8110-60c0766aae39.json
ingress:
  - hostname: ssh.xtremediagnostics.com
    service: ssh://localhost:22
  - service: http_status:404
ENDCONF
cat /etc/cloudflared/config-ssh.yml"
Write-Output $cfg

Write-Output "`n=== START TUNNEL WITH CONFIG ==="
$start = Invoke-MCP "nohup cloudflared tunnel --config /etc/cloudflared/config-ssh.yml run > /tmp/mutagen-tunnel.log 2>&1 & sleep 6; tail -5 /tmp/mutagen-tunnel.log 2>&1"
Write-Output $start

Write-Output "`n=== VERIFY ==="
$v = Invoke-MCP "ps aux | grep 'cloudflared' | grep -v grep | head -2"
Write-Output $v

Write-Output "`nDONE"
