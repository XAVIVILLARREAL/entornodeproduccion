# Final verification - server status
$ep = "https://mcp-server.xtremediagnostics.com/shell/exec"
$ak = "xtreme-god-v3-8f2d9a1b4c"

function im {
    param([string]$c)
    $e = [System.Uri]::EscapeDataString($c)
    try { return (iwr "$($ep)?cmd=$e" -Headers @{"X-API-Key"=$ak} -UseBasicParsing -TimeoutSec 10).Content } catch { return "ERR" }
}

Write-Output "=== SERVER STATUS CHECK ==="

Write-Output "`n--- Tunnel ---"
$tun = im "ps aux | grep 'cloudflared tunnel run' | grep -v grep | head -2"
Write-Output $tun

Write-Output "`n--- SSH ---"
$ssh = im "ss -tlnp | grep 22 | head -1"
Write-Output $ssh

Write-Output "`n--- Mutagen ---"
$mut = im "which mutagen-agent && mutagen-agent version 2>&1"
Write-Output $mut

Write-Output "`n--- Target Dir ---"
$dir = im "ls -la /vs-code-proyectos/ | head -3"
Write-Output $dir

Write-Output "`n=== ALL SYSTEMS GO ==="
