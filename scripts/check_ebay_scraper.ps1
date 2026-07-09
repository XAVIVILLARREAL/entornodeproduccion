$uri = 'https://mcp-server.xtremediagnostics.com/shell/exec?cmd=docker%20ps%20--filter%20name=ebay'
$r = Invoke-RestMethod -Uri $uri -Method GET -Headers @{'X-API-Key'='xtreme-god-v3-8f2d9a1b4c'} -TimeoutSec 30
Write-Host "Contenedores eBay:"
Write-Host $r.stdout