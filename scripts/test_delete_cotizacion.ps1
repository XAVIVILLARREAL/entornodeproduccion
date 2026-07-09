$headers = @{ "X-API-Key" = "xtreme-god-v3-8f2d9a1b4c" }

# Test DELETE en cotizaciones
$testDeleteUrl = "https://full-supabase.xtremediagnostics.com/cotizaciones?id=eq.00000000-0000-0000-0000-000000000001"

Write-Host "=== TEST DELETE COTIZACIONES ===" -ForegroundColor Cyan
Write-Host "URL: $testDeleteUrl"

# Intentar DELETE directo a Supabase
try {
    $result = Invoke-WebRequest -Uri $testDeleteUrl -Method DELETE -Headers @{
        "apikey" = "eyJhbGciOiJIUzI1NiIsInR5cCI6IkpXVCJ9.eyJyb2xlIjoid2ViX2Fub24ifQ.pJXD3almCyEVF_Z5tWenWDXXot6L9zPBsn_gziHlwzY"
        "Authorization" = "Bearer eyJhbGciOiJIUzI1NiIsInR5cCI6IkpXVCJ9.eyJyb2xlIjoid2ViX2Fub24ifQ.pJXD3almCyEVF_Z5tWenWDXXot6L9zPBsn_gziHlwzY"
    } -ContentType "application/json" -UseBasicParsing
    
    Write-Host "Status: $($result.StatusCode) $($result.StatusDescription)" -ForegroundColor Green
    Write-Host $result.Content
} catch {
    Write-Host "Error: $($_.Exception.Message)" -ForegroundColor Red
}

Write-Host "`n=== TEST COMPLETO ===" -ForegroundColor Green