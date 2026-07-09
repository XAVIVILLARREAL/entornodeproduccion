# Buscar archivo original en repo local y copiarlo
$cmd = "git show HEAD:scripts/ebay_stealth_scraper.py > /tmp/ebay_stealth_scraper_original.py 2>&1 || echo 'No existe en git'"
$uri = 'https://mcp-server.xtremediagnostics.com/shell/exec?cmd=' + [System.Uri]::EscapeDataString($cmd)
$r = Invoke-RestMethod -Uri $uri -Method GET -Headers @{'X-API-Key'='xtreme-god-v3-8f2d9a1b4c'} -TimeoutSec 30
Write-Host $r.stdout