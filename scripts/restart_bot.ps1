$uri = 'https://mcp-server.xtremediagnostics.com/shell/exec?cmd=docker%20restart%20ebay_stealth_bot'
$r = Invoke-RestMethod -Uri $uri -Method GET -Headers @{'X-API-Key'='xtreme-god-v3-8f2d9a1b4c'} -TimeoutSec 60
Write-Host "Restart result:"
Write-Host $r.stdout