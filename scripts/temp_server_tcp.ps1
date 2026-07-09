# Test cloudflared access tcp from the SERVER
$ep = "https://mcp-server.xtremediagnostics.com/shell/exec"
$ak = "xtreme-god-v3-8f2d9a1b4c"

function im {
    param([string]$c)
    $e = [System.Uri]::EscapeDataString($c)
    try { return (iwr "$($ep)?cmd=$e" -Headers @{"X-API-Key"=$ak} -UseBasicParsing -TimeoutSec 20).Content } catch { return "ERR:$($_.Exception.Message)" }
}

Write-Output "=== TEST CLOUDFLARED ACCESS TCP FROM SERVER ==="
$test = im "timeout 8 cloudflared access tcp --hostname mutagen.xtremediagnostics.com --url localhost:2222 --service-token-id 5ca7d1c8-37f0-4630-9111-a3789e709ee2 --service-token-secret 738f098d7316957bdf818a18f60bb16b430c688a4fb4264813bec9e50baac1b5 --log-level debug 2>&1; echo DONE"
Write-Output $test

Write-Output "DONE"
