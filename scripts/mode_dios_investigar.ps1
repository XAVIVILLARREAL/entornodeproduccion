$ErrorActionPreference = "Stop"
[Console]::OutputEncoding = [System.Text.Encoding]::UTF8

function Invoke-Bridge {
    param($cmd)
    $uri = "https://mcp-server.xtremediagnostics.com/shell/exec?cmd=" + [System.Uri]::EscapeDataString($cmd)
    return Invoke-RestMethod -Uri $uri -Headers @{"X-API-Key"="xtreme-god-v3-8f2d9a1b4c"} -ContentType "application/json"
}

Write-Host "=========================================="
Write-Host "  MODO DIOS - INVESTIGAR TUNNEL CLOUDFLARE"
Write-Host "=========================================="

# 1. Ver logs del tunnel de Cloudflare
Write-Host "`n=== 1. LOGS TUNNEL API ==="
$result1 = Invoke-Bridge -cmd "docker logs --tail 30 supabase-datos-chatwood-tunnel-api-1 2>&1"
Write-Host $result1.stdout
Write-Host "STDERR: $($result1.stderr)"

# 2. Ver logs de cloudflared
Write-Host "`n=== 2. LOGS CLOUDFLARED ==="
$result2 = Invoke-Bridge -cmd "docker logs --tail 30 cloudflared 2>&1"
Write-Host $result2.stdout

# 3. Probar acceso interno al API de Supabase (desde el contenedor)
Write-Host "`n=== 3. PRUEBA INTERNA API FULL ==="
$result3 = Invoke-Bridge -cmd "docker exec supabase-datos-chatwood-db-lite-1 sh -c 'wget -q -O- --header=apikey:eyJhbGciOiJIUzI1NiIsInR5cCI6IkpXVCJ9.eyJyb2xlIjoid2ViX2Fub24iLCJleHAiOjE3NzgwMjYyNTJ9.EuQKKgTEB6qepV3ojfaMbIAxled7Qq-w2n-ph0XTR3A http://supabase-api-full:3000/catalogo_inventario?limit=1'"
Write-Host "STDOUT: $($result3.stdout)"
Write-Host "STDERR: $($result3.stderr)"

# 4. Ver si PostgREST está respondiendo localmente
Write-Host "`n=== 4. PRUEBA POSTGREST LOCAL (8081) ==="
$result4 = Invoke-Bridge -cmd "curl -s -w 'HTTP_CODE:%{http_code}' -H 'apikey: eyJhbGciOiJIUzI1NiIsInR5cCI6IkpXVCJ9.eyJyb2xlIjoid2ViX2Fub24iLCJleHAiOjE3NzgwMjYyNTJ9.EuQKKgTEB6qepV3ojfaMbIAxled7Qq-w2n-ph0XTR3A' 'http://localhost:8081/catalogo_inventario?limit=1'"
Write-Host "STDOUT: $($result4.stdout)"
Write-Host "CODE: $($result4.code)"

# 5. Ver contenido de catalogo_inventario (solo para debug)
Write-Host "`n=== 5. DATOS DE EJEMPLO ==="
$result5 = Invoke-Bridge -cmd "docker exec supabase-datos-chatwood-db-lite-1 psql -U admin -d xtreme_db -c 'SELECT producto_servicio, precio FROM catalogo_inventario LIMIT 3;'"
Write-Host $result5.stdout