$ErrorActionPreference = "Stop"
[Console]::OutputEncoding = [System.Text.Encoding]::UTF8

function Invoke-Bridge {
    param($cmd)
    $uri = "https://mcp-server.xtremediagnostics.com/shell/exec?cmd=" + [System.Uri]::EscapeDataString($cmd)
    return Invoke-RestMethod -Uri $uri -Headers @{"X-API-Key"="xtreme-god-v3-8f2d9a1b4c"} -ContentType "application/json"
}

Write-Host "=========================================="
Write-Host "  MODO DIOS - VERIFICAR POSTGREST FULL"
Write-Host "=========================================="

# 1. Ver contenedores de PostgREST
Write-Host "`n=== 1. TODOS LOS CONTENEDORES RELACIONADOS ==="
$result1 = Invoke-Bridge -cmd "docker ps --filter name=supabase --format 'table {{.Names}}\t{{.Status}}\t{{.Ports}}'"
Write-Host $result1.stdout

# 2. Ver logs del API full
Write-Host "`n=== 2. LOGS supabase-api-full ==="
$result2 = Invoke-Bridge -cmd "docker logs --tail 30 supabase-api-full 2>&1"
Write-Host $result2.stdout

# 3. Ver logs del panel visual (9900)
Write-Host "`n=== 3. LOGS supabase-panel-visual ==="
$result3 = Invoke-Bridge -cmd "docker logs --tail 30 supabase-panel-visual 2>&1"
Write-Host $result3.stdout

# 4. Ver configuración del tunnel - qué servicio expone
Write-Host "`n=== 4. CONFIG DEL TUNNEL API ==="
$result4 = Invoke-Bridge -cmd "docker inspect supabase-datos-chatwood-tunnel-api-1 --format '{{range .Config.Env}}{{println .}}{{end}}'"
Write-Host $result4.stdout

# 5. Ver las variables de entorno del tunnel
Write-Host "`n=== 5. VARIABLES TUNNEL ==="
$result5 = Invoke-Bridge -cmd "docker exec supabase-datos-chatwood-tunnel-api-1 env 2>/dev/null | grep -E 'TUNNEL|CLOUD|UPDATE|DOMAIN' || echo 'No env found'"
Write-Host $result5.stdout

# 6. Probar el API desde el host local (8081 y 9900)
Write-Host "`n=== 6. TEST PUERTOS LOCALES ==="
Write-Host "Puerto 8081 (supabase_api - lite):"
try {
    $r1 = Invoke-WebRequest -Uri "http://localhost:8081/" -UseBasicParsing -TimeoutSec 5
    Write-Host "  Status: $($r1.StatusCode)"
} catch { Write-Host "  Error: $($_.Exception.Message)" }

Write-Host "Puerto 9900 (supabase-panel-visual - full):"
try {
    $r2 = Invoke-WebRequest -Uri "http://localhost:9900/" -UseBasicParsing -TimeoutSec 5
    Write-Host "  Status: $($r2.StatusCode)"
} catch { Write-Host "  Error: $($_.Exception.Message)" }

# 7. Verificar que catalogo_inventario existe en db full
Write-Host "`n=== 7. VERIFICAR TABLA EN DB FULL ==="
$result7 = Invoke-Bridge -cmd "docker exec supabase-full-db-motor psql -U admin -d xtreme_db -c 'SELECT COUNT(*) FROM catalogo_inventario;'"
Write-Host $result7.stdout