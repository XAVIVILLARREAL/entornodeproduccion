$cmd = 'docker exec ebay_stealth_bot grep -n "def extraer_ordenes\|def scrape_historial\|SCRAPE\|Navegando\|PÃ¡gina\|Ã³rdenes" /app/ebay_stealth_scraper.py 2>&1 | head -40'
$uri = 'https://mcp-server.xtremediagnostics.com/shell/exec?cmd=' + [System.Uri]::EscapeDataString($cmd)
$r = Invoke-RestMethod -Uri $uri -Method GET -Headers @{'X-API-Key' = 'xtreme-god-v3-8f2d9a1b4c'} -TimeoutSec 30
Write-Host "=== FUNCIÓN DE SCRAPING ==="
Write-Host $r.stdout