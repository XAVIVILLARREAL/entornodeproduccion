# Verificar imágenes en compras_ebay (tabla original)
$r = Invoke-RestMethod -Uri 'https://mcp-server.xtremediagnostics.com/shell/exec?cmd=docker%20exec%20supabase-full-db-motor%20psql%20-U%20postgres%20-d%20postgres%20-t%20-c%20%22SELECT%20COUNT%28*%29%20as%20total%2C%20COUNT%28CASE%20WHEN%20screenshot_detalle%20IS%20NOT%20NULL%20AND%20screenshot_detalle%20%21%3D%20%27%27%20THEN%201%20END%29%20as%20con_screenshot%20FROM%20compras_ebay%3B%22' -Method GET -Headers @{'X-API-Key'='xtreme-god-v3-8f2d9a1b4c'} -TimeoutSec 30
Write-Host "=== compras_ebay (original) ==="
Write-Host $r.stdout