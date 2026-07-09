# Kill duplicate tunnel instance (PID 805180) and verify
$ep = "https://mcp-server.xtremediagnostics.com/shell/exec"
$ak = "xtreme-god-v3-8f2d9a1b4c"

function im {
    param([string]$c)
    $e = [System.Uri]::EscapeDataString($c)
    try { return (iwr "$($ep)?cmd=$e" -Headers @{"X-API-Key"=$ak} -UseBasicParsing -TimeoutSec 10).Content } catch { return "ERR" }
}

# Kill duplicate instance - the one started later with empty ingress
Write-Output "=== KILL DUPLICATE PID 805180 ==="
$r = im "kill 805180 2>/dev/null; sleep 1; echo KILLED"
Write-Output $r

# Also kill the earlier temp setup scripts' tunnel remnants
Write-Output "`n=== KILL OLD QUICK TUNNEL PROCESSES ==="
$r2 = im "ps aux | grep 'cloudflared.*run' | grep root | grep -v grep"
Write-Output $r2

Write-Output "`n=== VERIFY ONLY ONE INSTANCE ==="
$r3 = im "ps aux | grep 'cloudflared.*a5331ed9' | grep -v grep | wc -l"
Write-Output "Count: $r3"

Write-Output "`n=== CHECK TUNNEL LOGS (last lines) ==="
$r4 = im "tail -5 /tmp/mt5.log 2>/dev/null"
Write-Output $r4

Write-Output "DONE"
