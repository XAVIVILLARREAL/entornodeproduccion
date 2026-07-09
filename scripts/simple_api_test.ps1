$ErrorActionPreference = "Stop"
[Console]::OutputEncoding = [System.Text.Encoding]::UTF8

Write-Host "=========================================="
Write-Host "  TEST API KEY - INVENTARIO"
Write-Host "=========================================="

# API Key viejo (expira 2026-05-11)
$oldApiKey = "eyJhbGciOiJIUzI1NiIsInR5cCI6IkpXVCJ9.eyJyb2xlIjoid2ViX2Fub24iLCJleHAiOjE3NDcxMjI2NTJ9.EuQKKgTEB6qepV3ojfaMbIAxled7Qq-w2n-ph0XTR3A"

# API Key nuevo (expira 2026-07-08)
$newApiKey = "eyJhbGciOiJIUzI1NiIsInR5cCI6IkpXVCJ9.eyJyb2xlIjoid2ViX2Fub24iLCJleHAiOjE3NzgwMjYyNTJ9.EuQKKgTEB6qepV3ojfaMbIAxled7Qq-w2n-ph0XTR3A"

Write-Host "`n=== 1. TEST API KEY VIEJO ==="
try {
    $result1 = Invoke-RestMethod -Uri "https://full-supabase.xtremediagnostics.com/catalogo_inventario?limit=1" -Headers @{"apikey"=$oldApiKey} -TimeoutSec 15
    Write-Host "SUCCESS - Rows: $($result1.Count)"
} catch {
    Write-Host "ERROR: $($_.Exception.Message)"
}

Write-Host "`n=== 2. TEST API KEY NUEVO ==="
try {
    $result2 = Invoke-RestMethod -Uri "https://full-supabase.xtremediagnostics.com/catalogo_inventario?limit=1" -Headers @{"apikey"=$newApiKey} -TimeoutSec 15
    Write-Host "SUCCESS - Rows: $($result2.Count)"
} catch {
    Write-Host "ERROR: $($_.Exception.Message)"
}