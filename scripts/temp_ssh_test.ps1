# Test SSH through tunnel from server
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

Write-Output "=== TEST SSH THROUGH CLOUDFLARE TUNNEL ==="
$sshTest = Invoke-MCP "ssh -o StrictHostKeyChecking=no -o ConnectTimeout=10 -i /root/.ssh/id_ed25519 root@mutagen.xtremediagnostics.com 'echo SSH_THROUGH_TUNNEL_OK' 2>&1"
Write-Output $sshTest

Write-Output "=== TEST DIRECT SSH (localhost) ==="
$localTest = Invoke-MCP "ssh -o StrictHostKeyChecking=no -o ConnectTimeout=5 root@localhost 'echo SSH_LOCAL_OK' 2>&1"
Write-Output $localTest

Write-Output "=== CHECK TUNNEL STATUS ==="
$tunStat = Invoke-MCP "ps aux | grep 'cloudflared' | grep -v grep | grep -v defunct | head -3"
Write-Output $tunStat

Write-Output "DONE"
