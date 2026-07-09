# Start mutagen-agent in background on server
$ep = "https://mcp-server.xtremediagnostics.com/shell/exec"
$ak = "xtreme-god-v3-8f2d9a1b4c"

function im {
    param([string]$c)
    $e = [System.Uri]::EscapeDataString($c)
    try {
        $r = Invoke-WebRequest -Uri "$($ep)?cmd=$e" -Headers @{"X-API-Key"=$ak} -UseBasicParsing -TimeoutSec 15
        return $r.Content
    } catch {
        return "ERR"
    }
}

Write-Output "=== MUTAGEN-AGENT HELP ==="
$help = im "mutagen-agent --help 2>&1"
Write-Output $help

Write-Output "`n=== TRY STARTING AGENT (port 33076) ==="
$start = im "nohup mutagen-agent > /tmp/agent.log 2>&1 & sleep 2; ss -tlnp | grep 33076 || echo NOT_OPEN"
Write-Output $start

Write-Output "`n=== CHECK PROCESS ==="
$ps = im "ps aux | grep mutagen | grep -v grep | head -5"
Write-Output $ps

Write-Output "DONE"
