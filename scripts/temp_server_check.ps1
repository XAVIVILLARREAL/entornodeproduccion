# Check server-side cloudflared logs
$ep = "https://mcp-server.xtremediagnostics.com/shell/exec"
$ak = "xtreme-god-v3-8f2d9a1b4c"

function im {
    param([string]$c)
    $e = [System.Uri]::EscapeDataString($c)
    try { return (iwr "$($ep)?cmd=$e" -Headers @{"X-API-Key"=$ak} -UseBasicParsing -TimeoutSec 10).Content } catch { return "ERR" }
}

Write-Output "=== TUNNEL LOGS ==="
$logs = im "ls -t /tmp/mt*.log 2>/dev/null | head -1 | xargs tail -20 2>/dev/null || echo NO_LOG"
Write-Output $logs

Write-Output "=== CLOUDFLARED PROCS ==="
$ps = im "ps aux | grep cloudflared | grep -v grep"
Write-Output $ps

Write-Output "=== SSH TEST LOCAL ==="
$test = im "ssh -o StrictHostKeyChecking=no -o ConnectTimeout=5 root@localhost 'echo LOCAL_SSH_OK' 2>&1"
Write-Output $test

Write-Output "DONE"
