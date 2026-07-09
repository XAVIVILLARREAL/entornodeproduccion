$uri = 'https://mcp-server.xtremediagnostics.com/shell/exec?cmd=docker%20exec%20ebay_stealth_bot%20test%20-f%20/tmp/inject_func.py%20%26%26%20wc%20-l%20/tmp/inject_func.py%20%7C%7C%20echo%20%22File%20not%20found%22'
$r = Invoke-RestMethod -Uri $uri -Method GET -Headers @{'X-API-Key'='xtreme-god-v3-8f2d9a1b4c'} -TimeoutSec 30
Write-Host "Check inject file:"
Write-Host $r.stdout