# Activar tunel permanente mutagen-ssh en servidor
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

$TUNNEL_TOKEN = "eyJhIjoiYzAwZjE3NWZmZDg3NTk5MzMyYWE5Njk1ZmU1MjcxN2YiLCJ0IjoiYTUzMzFlZDktNDNlMC00NDc2LTgxMTAtNjBjMDc2NmFhZTM5IiwicyI6IkQ3SEZPWlArY05lbFA0NjBwVVEydFlNYmxsRCtVbmFmQktiSWNxczF3MWpyUmxlNUl5OUFhaHZYOVRwdFQ0L2YxaVN1T3l6OERJVjAxOVdiVkNEL3lRPT0ifQ=="

Write-Output "=== STOP OLD QUICK TUNNEL ==="
$stopOld = Invoke-MCP "pkill -f 'cloudflared tunnel --url' 2>/dev/null; echo 'OLD_STOPPED'"
Write-Output $stopOld

Write-Output "`n=== START PERMANENT TUNNEL ==="
$startTunnel = Invoke-MCP "nohup cloudflared tunnel --no-autoupdate run --token '$TUNNEL_TOKEN' > /tmp/mutagen-tunnel.log 2>&1 & echo PID:\$!; sleep 6; tail -20 /tmp/mutagen-tunnel.log 2>&1"
Write-Output $startTunnel

Write-Output "`n=== SSH PORT ==="
$sshCheck = Invoke-MCP "ss -tlnp | grep 22 | head -2"
Write-Output $sshCheck

Write-Output "DONE"
