$r = Invoke-RestMethod -Uri 'https://mcp-server.xtremediagnostics.com/shell/exec?cmd=python3%20-m%20py_compile%20/app/ebay_stealth_scraper.py%202%3E%261' -Method GET -Headers @{'X-API-Key'='xtreme-god-v3-8f2d9a1b4c'} -TimeoutSec 30
Write-Host "Container syntax:"
Write-Host $r.stdout