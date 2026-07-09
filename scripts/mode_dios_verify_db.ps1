$ErrorActionPreference = "Stop"
[Console]::OutputEncoding = [System.Text.Encoding]::UTF8

function Invoke-Bridge {
    param($cmd)
    $uri = "https://mcp-server.xtremediagnostics.com/shell/exec?cmd=" + [System.Uri]::EscapeDataString($cmd)
    return Invoke-RestMethod -Uri $uri -Headers @{"X-API-Key"="xtreme-god-v3-8f2d9a1b4c"} -ContentType "application/json"
}

Write-Host "=========================================="
Write-Host "  MODO DIOS - VERIFICAR BASE DE DATOS"
Write-Host "=========================================="

# 1. Ver qué tablas tiene la base de datos FULL (desde el API)
Write-Host "`n=== 1. VERIFICAR catalogo_inventario EN DB FULL ==="
$result1 = Invoke-Bridge -cmd "docker exec supabase-full-db-motor psql -U admin -d xtreme_db -c 'SELECT COUNT(*) as total FROM catalogo_inventario;'"
Write-Host $result1.stdout

# 2. Ver todas las tablas en la base de datos
Write-Host "`n=== 2. TODAS LAS TABLAS ==="
$result2 = Invoke-Bridge -cmd "docker exec supabase-full-db-motor psql -U admin -d xtreme_db -c 'SELECT tablename FROM pg_tables WHERE schemaname='public' ORDER BY tablename LIMIT 20;'"
Write-Host $result2.stdout

# 3. Ver las políticas RLS en la DB full
Write-Host "`n=== 3. POLITICAS RLS EN DB FULL ==="
$result3 = Invoke-Bridge -cmd "docker exec supabase-full-db-motor psql -U admin -d xtreme_db -c 'SELECT tablename, policyname, permissive FROM pg_policies WHERE schemaname='public';'"
Write-Host $result3.stdout

# 4. Ver qué servicio está expuesto en el tunnel
Write-Host "`n=== 4. VERIFICAR TUNNEL CLOUDFLARE ==="
$result4 = Invoke-Bridge -cmd "docker exec cloudflared cat /etc/cloudflared/config.yml 2>/dev/null | head -30"
Write-Host $result4.stdout

# 5. Ver si el endpoint de Cloudflare está funcionando
Write-Host "`n=== 5. TEST ENDPOINT CLOUDFLARE ==="
$result5 = Invoke-Bridge -cmd "curl -s -w 'HTTP:%{http_code}' 'https://full-supabase.xtremediagnostics.com/' --max-time 10 2>&1 | head -5"
Write-Host "STDOUT: $($result5.stdout)"
Write-Host "STDERR: $($result5.stderr)"

# 6. Verificar que la tabla existe en db-full
Write-Host "`n=== 6. COLUMNAS DE catalogo_inventario ==="
$result6 = Invoke-Bridge -cmd "docker exec supabase-full-db-motor psql -U admin -d xtreme_db -c '\d catalogo_inventario' 2>&1 | head -20"
Write-Host $result6.stdout