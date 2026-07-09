# Debug mutagen-agent daemon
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

Write-Output "=== TRY DAEMON START ==="
$r = Invoke-MCP "mutagen-agent daemon start 2>&1; echo EXIT_CODE:\$?"
Write-Output $r

Write-Output "`n=== CHECK LOG ==="
$log = Invoke-MCP "cat /tmp/agent.log 2>/dev/null || echo NO_LOG"
Write-Output $log

Write-Output "`n=== CHECK PROCESS ==="
$ps = Invoke-MCP "ps aux | grep -i mutagen | head -5"
Write-Output $ps

Write-Output "`n=== LISTENING PORTS ==="
$ports = Invoke-MCP "ss -tlnp | head -10"
Write-Output $ports

Write-Output "DONE"
