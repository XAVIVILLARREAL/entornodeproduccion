$ErrorActionPreference = "Stop"
[Console]::OutputEncoding = [System.Text.Encoding]::UTF8

# Probar endpoint de producción directamente
Write-Host "=== PROBANDO ENDPOINT SUPABASE CLOUDFLARE ==="

$anonKey = "eyJhbGciOiJIUzI1NiIsInR5cCI6IkpXVCJ9.eyJyb2xlIjoid2ViX2Fub24iLCJleHAiOjE3NzgwMjYyNTJ9.EuQKKgTEB6qepV3ojfaMbIAxled7Qq-w2n-ph0XTR3A"
$url = "https://full-supabase.xtremediagnostics.com/catalogo_inventario?select=producto_servicio,precio&limit=5"

try {
    $response = Invoke-WebRequest -Uri $url -Headers @{
        "apikey" = $anonKey
        "Authorization" = "Bearer $anonKey"
    } -Method GET -ContentType "application/json" -TimeoutSec 30
    
    Write-Host "Status: $($response.StatusCode)"
    Write-Host "Content: $($response.Content.Substring(0, [Math]::Min(500, $response.Content.Length)))"
} catch {
    Write-Host "ERROR: $($_.Exception.Message)"
    Write-Host "Status: $($_.Exception.Response.StatusCode)"
}