# Test API and restart if needed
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

Write-Output "=== TEST API ==="
$test = Invoke-MCP "echo API_OK_$(date +%s)"
Write-Output $test

Write-Output "=== RESTART CLOUDFLARED TOKEN ONLY ==="
$start = Invoke-MCP "nohup cloudflared tunnel --no-autoupdate run --token 'eyJhIjoiYzAwZjE3NWZmZDg3NTk5MzMyYWE5Njk1ZmU1MjcxN2YiLCJ0IjoiYTUzMzFlZDktNDNlMC00NDc2LTgxMTAtNjBjMDc2NmFhZTM5IiwicyI6IkQ3SEZPWlArY05lbFA0NjBwVVEydFlNYmxsRCtVbmFmQktiSWNxczF3MWpyUmxlNUl5OUFhaHZYOVRwdFQ0L2YxaVN1T3l6OERJVjAxOVdiVkNEL3lRPT0ifQ==' > /tmp/mt.log 2>&1 & sleep 5; tail -3 /tmp/mt.log 2>&1"
Write-Output $start

Write-Output "DONE"
