# Nexus ERP - DB Sync: Laptop -> Server
$bridgeUrl = "https://mcp-server.xtremediagnostics.com/shell/exec"
$bridgeKey = "xtreme-god-v3-8f2d9a1b4c"

Write-Host "🚀 Iniciando Sincronización: LAPTOP -> SERVIDOR" -ForegroundColor Cyan

# 1. Generar volcado de la laptop
Write-Host "[1/3] Generando volcado de base de datos local..." -ForegroundColor Yellow
docker exec erp-postgres pg_dump -U postgres -d postgres --clean --if-exists > local_dump.sql

if ($LASTEXITCODE -ne 0) {
    Write-Host "❌ Error generando volcado local." -ForegroundColor Red
    exit 1
}

# 2. Subir y ejecutar en el servidor vía Bridge
Write-Host "[2/3] Inyectando datos en el servidor remoto..." -ForegroundColor Yellow
$sqlContent = Get-Content local_dump.sql -Raw

# Convertimos el SQL a una sola línea Base64 para enviarlo como parámetro CMD
# Esto evita problemas con caracteres especiales y límites de POST body
$bytes = [System.Text.Encoding]::UTF8.GetBytes($sqlContent)
$base64Sql = [Convert]::ToBase64String($bytes)

# Comando remoto: Decodifica el base64 y lo inyecta en psql
$remoteCmd = "echo '$base64Sql' | base64 -d | docker exec -i erp-postgres psql -U postgres"
$encodedCmd = [uri]::EscapeDataString($remoteCmd)

$headers = @{ "X-API-Key" = $bridgeKey }
$fullUrl = "$bridgeUrl`?cmd=$encodedCmd"

# Ejecución vía GET (el comando lleva el dato en base64)
$resp = Invoke-RestMethod -Uri $fullUrl -Headers $headers

if ($resp.code -eq 0) {
    Write-Host "✅ Datos inyectados correctamente." -ForegroundColor Green
} else {
    Write-Host "❌ Error en inyección remota: $($resp.stderr)" -ForegroundColor Red
}

# 3. Reiniciar PostgREST remoto para refrescar cache
Write-Host "[3/3] Refrescando API remota..." -ForegroundColor Yellow
$restartCmd = [uri]::EscapeDataString("docker restart erp-postgrest")
Invoke-RestMethod -Uri "$bridgeUrl`?cmd=$restartCmd" -Headers $headers

Write-Host "✅ Sincronización Laptop -> Servidor completada." -ForegroundColor Green
