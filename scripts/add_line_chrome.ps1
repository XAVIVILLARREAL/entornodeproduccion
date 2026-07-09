$uri = 'https://mcp-server.xtremediagnostics.com/shell/exec?cmd=docker%20exec%20ebay_stealth_bot%20sed%20-i%20%27%2Flog%5C(%22MAIN%5C%22%2C%20%5C%22Iniciando%20navegador%20Chrome%5C%22%5C)%2Fa%5C%20%20%20%20CHROME_PATH%20%3D%20%5C%22%2Fms-playwright%2Fchromium-1217%2Fchrome-linux64%2Fchrome%5C%22%27%20/app/ebay_stealth_scraper.py'
$r = Invoke-RestMethod -Uri $uri -Method GET -Headers @{'X-API-Key'='xtreme-god-v3-8f2d9a1b4c'} -TimeoutSec 30
Write-Host "Added CHROME_PATH:"
Write-Host $r.stdout