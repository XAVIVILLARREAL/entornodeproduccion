$cmd = "docker exec ebay_stealth_bot grep -n 'guardar_compra_en_supabase\|foto_recibo\|imagen_producto_subida' /app/ebay_stealth_scraper.py | head -30"
$uri = 'https://mcp-server.xtremediagnostics.com/shell/exec?cmd=' + [System.Uri]::EscapeDataString($cmd)
$r = Invoke-RestMethod -Uri $uri -Method GET -Headers @{'X-API-Key' = 'xtreme-god-v3-8f2d9a1b4c'} -TimeoutSec 30
Write-Host $r.stdout