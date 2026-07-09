$uri = 'https://mcp-server.xtremediagnostics.com/shell/exec?cmd=docker%20exec%20ebay_stealth_bot%20ls%20/usr/bin/%7Cgrep%20-i%20chrom'
$r = Invoke-RestMethod -Uri $uri -Method GET -Headers @{'X-API-Key'='xtreme-god-v3-8f2d9a1b4c'} -TimeoutSec 30
Write-Host "Browsers in /usr/bin:"
Write-Host $r.stdout