$ErrorActionPreference = "Stop"
[Console]::OutputEncoding = [System.Text.Encoding]::UTF8

# 1. Ver todas las políticas RLS
$cmd1 = "docker exec supabase-datos-chatwood-db-lite-1 psql -U admin -d xtreme_db -c `"SELECT schemaname, tablename, policyname, permissive, roles, cmd, qual FROM pg_policies WHERE schemaname = 'public';`""

$uri1 = "https://mcp-server.xtremediagnostics.com/shell/exec?cmd=" + [System.Uri]::EscapeDataString($cmd1)

Write-Host "=== POLICIES RLS ==="
$result1 = Invoke-RestMethod -Uri $uri1 -Headers @{"X-API-Key"="xtreme-god-v3-8f2d9a1b4c"} -ContentType "application/json"
Write-Host $result1.stdout

# 2. Ver si RLS está habilitado en las tablas
$cmd2 = "docker exec supabase-datos-chatwood-db-lite-1 psql -U admin -d xtreme_db -c `"SELECT tablename, rowsecurity FROM pg_tables WHERE schemaname = 'public' AND tablename IN ('cotizaciones', 'catalogo_inventario', 'ventas');`""

$uri2 = "https://mcp-server.xtremediagnostics.com/shell/exec?cmd=" + [System.Uri]::EscapeDataString($cmd2)

Write-Host "=== RLS HABILITADO ==="
$result2 = Invoke-RestMethod -Uri $uri2 -Headers @{"X-API-Key"="xtreme-god-v3-8f2d9a1b4c"} -ContentType "application/json"
Write-Host $result2.stdout