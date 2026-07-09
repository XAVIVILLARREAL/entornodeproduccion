$uri = 'https://mcp-server.xtremediagnostics.com/shell/exec?cmd=docker%20exec%20ebay_stealth_bot%20ls%20-la%20%2Ftmp%2F'
$r = Invoke-RestMethod -Uri $uri -Method GET -Headers @{'X-API-Key'='xtreme-god-v3-8f2d9a1b4c'} -TimeoutSec 30
Write-Host "Tmp dir:"
Write-Host $r.stdout