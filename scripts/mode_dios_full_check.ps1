$ErrorActionPreference = "Stop"
[Console]::OutputEncoding = [System.Text.Encoding]::UTF8

function Invoke-Bridge {
    param($cmd)
    $uri = "https://mcp-server.xtremediagnostics.com/shell/exec?cmd=" + [System.Uri]::EscapeDataString($cmd)
    return Invoke-RestMethod -Uri $uri -Headers @{"X-API-Key"="xtreme-god-v3-8f2d9a1b4c"} -ContentType "application/json"
}

Write-Host "=========================================="
Write-Host "  MODO DIOS - INVESTIGACION COMPLETA"
Write-Host "=========================================="

# 1. Ver contenedores Docker y sus estados
Write-Host "`n=== 1. CONTENEDORES DOCKER ==="
$result1 = Invoke-Bridge -cmd "docker ps -a --format 'table {{.Names}}\t{{.Status}}\t{{.Ports}}'"
Write-Host $result1.stdout
if ($result1.stderr) { Write-Host "STDERR: $($result1.stderr)" -ForegroundColor Yellow }

# 2. Ver servicios de Supabase (PostgREST, Kong, etc)
Write-Host "`n=== 2. SERVICIOS SUPABASE ==="
$result2 = Invoke-Bridge -cmd "docker exec supabase-datos-chatwood-db-lite-1 psql -U admin -d xtreme_db -c 'SELECT * FROM pg_extension WHERE extname = 'uuid-ossp';'"
Write-Host $result2.stdout

# 3. Verificar que existe la tabla catalogo_inventario
Write-Host "`n=== 3. TABLA catalogo_inventario ==="
$result3 = Invoke-Bridge -cmd "docker exec supabase-datos-chatwood-db-lite-1 psql -U admin -d xtreme_db -c 'SELECT COUNT(*) as total FROM catalogo_inventario;'"
Write-Host $result3.stdout

# 4. Ver configuracion de PostgREST
Write-Host "`n=== 4. CONFIGURACION POSTGREST ==="
$result4 = Invoke-Bridge -cmd "docker exec supabase-datos-chatwood-db-lite-1 psql -U admin -d xtreme_db -c 'SHOW port;'"
Write-Host $result4.stdout

# 5. Ver si hay archivos de config de Kong/PostgREST
Write-Host "`n=== 5. RED DOCKER ==="
$result5 = Invoke-Bridge -cmd "docker network ls"
Write-Host $result5.stdout

# 6. Hacer curl directo al endpoint de Cloudflare desde el contenedor
Write-Host "`n=== 6. PRUEBA DESDE DOCKER (curl a Cloudflare) ==="
$result6 = Invoke-Bridge -cmd "docker exec supabase-datos-chatwood-db-lite-1 sh -c 'curl -s -w \"\nHTTP_CODE:%{http_code}\n\" -H \"apikey: eyJhbGciOiJIUzI1NiIsInR5cCI6IkpXVCJ9.eyJyb2xlIjoid2ViX2Fub24iLCJleHAiOjE3NzgwMjYyNTJ9.EuQKKgTEB6qepV3ojfaMbIAxled7Qq-w2n-ph0XTR3A\" https://full-supabase.xtremediagnostics.com/catalogo_inventario?limit=1'"
Write-Host "STDOUT: $($result6.stdout)"
Write-Host "STDERR: $($result6.stderr)"
Write-Host "CODE: $($result6.code)"

# 7. Ver logs de la base de datos
Write-Host "`n=== 7. LOGS RECIENTES ==="
$result7 = Invoke-Bridge -cmd "docker logs --tail 30 supabase-datos-chatwood-db-lite-1 2>&1"
Write-Host $result7.stdout