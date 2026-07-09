$uri = 'https://mcp-server.xtremediagnostics.com/shell/exec?cmd=docker%20exec%20ebay_stealth_bot%20python3%20-c%20%22f%3Dopen(%27%2Fapp%2Febay_playwright_scraper.py%27%2C%27r%27)%3Bc%3Df.read()%3Bf.close()%3Bprint(len(c))%22'
$r = Invoke-RestMethod -Uri $uri -Method GET -Headers @{'X-API-Key'='xtreme-god-v3-8f2d9a1b4c'} -TimeoutSec 30
Write-Host "File size:"
Write-Host $r.stdout