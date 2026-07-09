$ErrorActionPreference = "Stop"
[Console]::OutputEncoding = [System.Text.Encoding]::UTF8

# Verificar qué contenedores Docker están corriendo
Write-Host "=== VERIFICAR CLOUDFLARE ENDPOINT ==="

# 1. Probar sin apikey
Write-Host "`n=== PRUEBA 1: Sin apikey ==="
try {
    $response1 = Invoke-WebRequest -Uri "https://full-supabase.xtremediagnostics.com/" -Method GET -TimeoutSec 15
    Write-Host "Status: $($response1.StatusCode)"
} catch {
    Write-Host "Error: $($_.Exception.Message)"
}

# 2. Probar con /rest/v1
Write-Host "`n=== PRUEBA 2: Con /rest/v1 ==="
$anonKey = "eyJhbGciOiJIUzI1NiIsInR5cCI6IkpXVCJ9.eyJyb2xlIjoid2ViX2Fub24iLCJleHAiOjE3NzgwMjYyNTJ9.EuQKKgTEB6qepV3ojfaMbIAxled7Qq-w2n-ph0XTR3A"
try {
    $response2 = Invoke-WebRequest -Uri "https://full-supabase.xtremediagnostics.com/rest/v1/catalogo_inventario?limit=1" -Headers @{
        "apikey" = $anonKey
    } -Method GET -TimeoutSec 15
    Write-Host "Status: $($response2.StatusCode)"
    Write-Host "Content: $($response2.Content.Substring(0, [Math]::Min(300, $response2.Content.Length)))"
} catch {
    Write-Host "Error: $($_.Exception.Message)"
}

# 3. Verificar versión del token (fecha de expiración)
Write-Host "`n=== TOKEN INFO ==="
# El token expira en 1778026252 = Unix timestamp
$expiry = 1778026252
$expiryDate = [DateTimeOffset]::FromUnixTimeSeconds($expiry).DateTime
Write-Host "Token expira: $expiryDate"
Write-Host "Token es para rol: web_anon"