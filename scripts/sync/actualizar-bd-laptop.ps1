# Nexus ERP - DB Sync: Server -> Laptop
Add-Type -AssemblyName System.Web

$bridgeUrl = "https://mcp-server.xtremediagnostics.com/shell/exec"
$bridgeKey = "xtreme-god-v3-8f2d9a1b4c"

Write-Host "🚀 Iniciando Sincronización: SERVIDOR -> LAPTOP" -ForegroundColor Cyan

# 1. Solicitar volcado al servidor
Write-Host "[1/3] Solicitando volcado al servidor remoto..." -ForegroundColor Yellow
$headers = @{ "X-API-Key" = $bridgeKey }
$encodedCmd = [System.Web.HttpUtility]::UrlEncode("docker exec erp-postgres pg_dump -U postgres -d postgres --clean --if-exists")
$uri = [System.Uri]"$bridgeUrl?cmd=$encodedCmd"

$resp = Invoke-RestMethod -Uri $uri -Headers $headers

if ($resp.stdout) {
    $resp.stdout | Out-File -FilePath "remote_dump.sql" -Encoding utf8
    Write-Host "✅ Volcado remoto descargado." -ForegroundColor Green
} else {
    Write-Host "❌ Error descargando volcado: $($resp.stderr)" -ForegroundColor Red
    exit 1
}

# 2. Inyectar en la laptop
Write-Host "[2/3] Inyectando datos en Docker local..." -ForegroundColor Yellow
Get-Content remote_dump.sql | docker exec -i erp-postgres psql -U postgres

if ($LASTEXITCODE -ne 0) {
    Write-Host "❌ Error inyectando datos localmente." -ForegroundColor Red
    exit 1
}

# 3. Reiniciar PostgREST local
Write-Host "[3/3] Refrescando API local..." -ForegroundColor Yellow
docker restart erp-postgrest

Write-Host "✅ Sincronización Servidor -> Laptop completada." -ForegroundColor Green
Write-Host "Tu laptop ahora tiene los datos reales de producción." -ForegroundColor White
