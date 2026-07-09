$ErrorActionPreference = "Stop"
[Console]::OutputEncoding = [System.Text.Encoding]::UTF8

$cmd = "docker exec supabase-datos-chatwood-db-lite-1 psql -U admin -d xtreme_db -c `"SELECT schemaname, tablename, policyname, cmd FROM pg_policies WHERE tablename IN ('cotizaciones', 'catalogo_inventario');`""

$uri = "https://mcp-server.xtremediagnostics.com/shell/exec?cmd=" + [System.Uri]::EscapeDataString($cmd)

Write-Host "Ejecutando consulta RLS..."
$result = Invoke-RestMethod -Uri $uri -Headers @{"X-API-Key"="xtreme-god-v3-8f2d9a1b4c"} -ContentType "application/json"

$result | ConvertTo-Json -Depth 10