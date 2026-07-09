# Configurar tunel con archivo de config + DNS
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

$TUNNEL_ID = "a5331ed9-43e0-4476-8110-60c0766aae39"
$TUNNEL_TOKEN = "eyJhIjoiYzAwZjE3NWZmZDg3NTk5MzMyYWE5Njk1ZmU1MjcxN2YiLCJ0IjoiYTUzMzFlZDktNDNlMC00NDc2LTgxMTAtNjBjMDc2NmFhZTM5IiwicyI6IkQ3SEZPWlArY05lbFA0NjBwVVEydFlNYmxsRCtVbmFmQktiSWNxczF3MWpyUmxlNUl5OUFhaHZYOVRwdFQ0L2YxaVN1T3l6OERJVjAxOVdiVkNEL3lRPT0ifQ=="

# 1. Stop current tunnel process
Write-Output "=== STOP CURRENT TUNNEL ==="
$stop = Invoke-MCP "pkill -f 'mutagen-ssh' 2>/dev/null; pkill -f 'a5331ed9' 2>/dev/null; sleep 2; echo 'STOPPED'"
Write-Output $stop

# 2. Write credentials file
Write-Output "`n=== WRITE CREDENTIALS ==="
$creds = Invoke-MCP "mkdir -p /etc/cloudflared && printf '%s' '$TUNNEL_TOKEN' > /etc/cloudflared/tunnel-token.txt && echo 'CREDS_OK'; ls -la /etc/cloudflared/"
Write-Output $creds

# 3. Write config.yml
Write-Output "`n=== WRITE CONFIG ==="
$config = Invoke-MCP "cat > /etc/cloudflared/config-ssh.yml << 'EOF'
tunnel: $TUNNEL_ID
credentials-file: /etc/cloudflared/tunnel-token.txt
ingress:
  - hostname: ssh.xtremediagnostics.com
    service: ssh://localhost:22
  - service: http_status:404
EOF
echo 'CONFIG_WRITTEN'; cat /etc/cloudflared/config-ssh.yml"
Write-Output $config

# 4. Start tunnel with config
Write-Output "`n=== START TUNNEL WITH CONFIG ==="
$start = Invoke-MCP "nohup cloudflared tunnel --config /etc/cloudflared/config-ssh.yml run > /tmp/mutagen-tunnel.log 2>&1 & echo PID:\$!; sleep 5; tail -10 /tmp/mutagen-tunnel.log 2>&1"
Write-Output $start

# 5. Check tunnel status
Write-Output "`n=== TUNNEL STATUS ==="
$stat = Invoke-MCP "ps aux | grep 'cloudflared tunnel' | grep -v grep | head -3"
Write-Output $stat

Write-Output "`nDONE - TUNNEL PERMANENTE CON INGRESS SSH ACTIVO"
