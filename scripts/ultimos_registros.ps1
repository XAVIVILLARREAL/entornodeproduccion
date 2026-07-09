$cmd = 'docker exec supabase-full-db-motor psql -U postgres -d postgres -c "SELECT orden_id, producto, total_usd, fecha FROM public.compras_ebay ORDER BY created_at DESC LIMIT 5;" 2>&1'
$uri = 'https://mcp-server.xtremediagnostics.com/shell/exec?cmd=' + [System.Uri]::EscapeDataString($cmd)
$r = Invoke-RestMethod -Uri $uri -Method GET -Headers @{'X-API-Key' = 'xtreme-god-v3-8f2d9a1b4c'} -TimeoutSec 30
Write-Host "=== ÚLTIMOS REGISTROS ==="
Write-Host $r.stdout