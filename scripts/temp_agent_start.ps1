# Start mutagen-agent daemon on server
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

Write-Output "=== CHECK CURRENT AGENT ==="
$check = Invoke-MCP "ss -tlnp | grep 33076 || echo NOT_RUNNING"
Write-Output $check

Write-Output "=== START MUTAGEN-AGENT DAEMON ==="
$start = Invoke-MCP "nohup mutagen-agent daemon start > /tmp/agent.log 2>&1 & sleep 3; ss -tlnp | grep 33076 || echo PORT_NOT_OPEN"
Write-Output $start

Write-Output "=== VERIFY PROCESS ==="
$verify = Invoke-MCP "ps aux | grep 'mutagen-agent' | grep -v grep | head -3"
Write-Output $verify

Write-Output "=== MAKE PERSISTENT (cron) ==="
$persist = Invoke-MCP "(crontab -l 2>/dev/null | grep -v mutagen-agent; echo '@reboot /usr/local/bin/mutagen-agent daemon start > /tmp/agent.log 2>&1') | crontab - && crontab -l | grep mutagen && echo CRON_OK"
Write-Output $persist

Write-Output "DONE"
