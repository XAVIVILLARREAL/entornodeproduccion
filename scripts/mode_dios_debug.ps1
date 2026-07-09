$ErrorActionPreference = "Stop"
[Console]::OutputEncoding = [System.Text.Encoding]::UTF8

function Invoke-Bridge {
    param($cmd)
    $uri = "https://mcp-server.xtremediagnostics.com/shell/exec?cmd=" + [System.Uri]::EscapeDataString($cmd)
    return Invoke-RestMethod -Uri $uri -Headers @{"X-API-Key"="xtreme-god-v3-8f2d9a1b4c"} -ContentType "application/json"
}

Write-Host "=========================================="
Write-Host "  MODO DIOS - DEBUG TUNNEL Y POSTGREST"
Write-Host "=========================================="

# 1. Ver estado del contenedor supabase_api
Write-Host "`n=== 1. ESTADO supabase_api ==="
$result1 = Invoke-Bridge -cmd "docker inspect supabase_api --format 'Status: {{.State.Status}}, Health: {{.State.Health.Status}}, Running: {{.State.Running}}'"
Write-Host $result1.stdout

# 2. Ver logs de supabase_api
Write-Host "`n=== 2. LOGS supabase_api ==="
$result2 = Invoke-Bridge -cmd "docker logs --tail 30 supabase_api 2>&1"
Write-Host $result2.stdout

# 3. Ver si el puerto 8081 está escuchando
Write-Host "`n=== 3. VER PUERTO 8081 ==="
$result3 = Invoke-Bridge -cmd "netstat -tlnp 2>/dev/null | grep 8081 || ss -tlnp | grep 8081 || lsof -i :8081"
Write-Host $result3.stdout

# 4. Probar API interno con curl
Write-Host "`n=== 4. PRUEBA API INTERNA (supabase-api-full) ==="
$result4 = Invoke-Bridge -cmd "docker exec supabase-api-full wget -q -O- --header='apikey: eyJhbGciOiJIUzI1NiIsInR5cCI6IkpXVCJ9.eyJyb2xlIjoid2ViX2Fub24iLCJleHAiOjE3NzgwMjYyNTJ9.EuQKKgTEB6qepV3ojfaMbIAxled7Qq-w2n-ph0XTR3A' 'http://localhost:3000/catalogo_inventario?limit=1' 2>&1"
Write-Host "STDOUT: $($result4.stdout)"
Write-Host "STDERR: $($result4.stderr)"
Write-Host "CODE: $($result4.code)"

# 5. Ver configuración del tunnel
Write-Host "`n=== 5. CONFIG TUNNEL ==="
$result5 = Invoke-Bridge -cmd "docker exec supabase-datos-chatwood-tunnel-api-1 cat /etc/cloudflared/config.yml 2>/dev/null || docker inspect supabase-datos-chatwood-tunnel-api-1 --format '{{range .Mounts}}{{.Source}} -> {{.Destination}}{{printf \"%s\" \"\"}}{{end}}'"
Write-Host $result5.stdout

# 6. Ver si el contenedor tiene curl
Write-Host "`n=== 6. HERRAMIENTAS DISPONIBLES ==="
$result6 = Invoke-Bridge -cmd "docker exec supabase-datos-chatwood-db-lite-1 which curl wget"
Write-Host $result6.stdout

# 7. Verificar si PostgREST está respondiendo
Write-Host "`n=== 7. TEST POSTGREST DESDE EL MISMO CONTENEDOR ==="
$result7 = Invoke-Bridge -cmd "docker exec supabase-datos-chatwood-db-lite-1 bash -c 'curl -s -w HTTP_CODE:%{http_code} -H apikey:eyJhbGciOiJIUzI1NiIsInR5cCI6IkpXVCJ9.eyJyb2xlIjoid2ViX2Fub24iLCJleHAiOjE3NzgwMjYyNTJ9.EuQKKgTEB6qepV3ojfaMbIAxled7Qq-w2n-ph0XTR3A http://localhost:5432 2>&1 | head -20'"
Write-Host "STDOUT: $($result7.stdout)"
Write-Host "CODE: $($result7.code)"