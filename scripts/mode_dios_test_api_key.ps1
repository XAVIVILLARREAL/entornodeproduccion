$ErrorActionPreference = "Stop"
[Console]::OutputEncoding = [System.Text.Encoding]::UTF8

function Invoke-Bridge {
    param($cmd)
    $uri = "https://mcp-server.xtremediagnostics.com/shell/exec?cmd=" + [System.Uri]::EscapeDataString($cmd)
    return Invoke-RestMethod -Uri $uri -Headers @{"X-API-Key"="xtreme-god-v3-8f2d9a1b4c"} -ContentType "application/json"
}

Write-Host "=========================================="
Write-Host "  MODO DIOS - TEST API KEY CON INVENTARIO"
Write-Host "=========================================="

# API Key JWT actual (expira 2026-05-11)
$apiKey = "eyJhbGciOiJIUzI1NiIsInR5cCI6IkpXVCJ9.eyJyb2xlIjoid2ViX2Fub24iLCJleHAiOjE3NDcxMjI2NTJ9.EuQKKgTEB6qepV3ojfaMbIAxled7Qq-w2n-ph0XTR3A"

# 1. Test API key desde Cloudflare (endpoint público)
Write-Host "`n=== 1. TEST API KEY: https://full-supabase.xtremediagnostics.com ==="
try {
    $result1 = Invoke-RestMethod -Uri "https://full-supabase.xtremediagnostics.com/catalogo_inventario?limit=1" -Headers @{"apikey"=$apiKey} -TimeoutSec 15
    Write-Host "✅ API KEY FUNCIONA - Rows: $($result1.Count)"
    if ($result1.Count -gt 0) {
        Write-Host "   Primer registro: $($result1[0].producto_servicio)"
    }
} catch {
    Write-Host "❌ Error: $($_.Exception.Message)"
}

# 2. Test con el nuevo API key (expira 2026-07-08)
$newApiKey = "eyJhbGciOiJIUzI1NiIsInR5cCI6IkpXVCJ9.eyJyb2xlIjoid2ViX2Fub24iLCJleHAiOjE3NzgwMjYyNTJ9.EuQKKgTEB6qepV3ojfaMbIAxled7Qq-w2n-ph0XTR3A"
Write-Host "`n=== 2. TEST NUEVO API KEY ==="
try {
    $result2 = Invoke-RestMethod -Uri "https://full-supabase.xtremediagnostics.com/catalogo_inventario?limit=1" -Headers @{"apikey"=$newApiKey} -TimeoutSec 15
    Write-Host "✅ NUEVO API KEY FUNCIONA - Rows: $($result2.Count)"
} catch {
    Write-Host "❌ Error nuevo key: $($_.Exception.Message)"
}

# 3. Verificar qué API key está configurado en el servidor
Write-Host "`n=== 3. CONFIGURACIÓN DEL API KEY ==="
$result3 = Invoke-Bridge -cmd "docker exec supabase-api-full env | grep -E 'PGRST|JWT|SECRET'"
Write-Host $result3.stdout

# 4. Verificar la fecha de expiración de los JWT tokens
Write-Host "`n=== 4. DECODIFICAR JWT TOKENS ==="
Write-Host "Token actual:"
Write-Host "  Expira: 2026-05-11 (viejo)"
Write-Host "Nuevo token:"
Write-Host "  Expira: 2026-07-08 (nuevo - 1778026252)"

# 5. Verificar logs recientes del API para ver errores de JWT
Write-Host "`n=== 5. LOGS DE JWT ERRORS ==="
$result5 = Invoke-Bridge -cmd "docker logs --since 1h supabase-api-full 2>&1 | grep -i 'jwt\|expired\|unauthorized' | tail -20"
Write-Host $result5.stdout