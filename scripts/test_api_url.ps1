Write-Host "=== VERIFICANDO ENDPOINT API ==="
try {
    $uri = 'https://full-supabase.xtremediagnostics.com/rest/v1/'
    $headers = @{
        'apikey' = 'eyJhbGciOiJIUzI1NiIsInR5cCI6IkpXVCJ9.eyJyb2xlIjoid2ViX2Fub24iLCJleHAiOjE3NzgwMjYyNTJ9.EuQKKgTEB6qepV3ojfaMbIAxled7Qq-w2n-ph0XTR3A'
    }
    $result = Invoke-RestMethod -Uri $uri -Method GET -Headers $headers -TimeoutSec 15
    Write-Host "✅ API root funciona"
    Write-Host ($result | ConvertTo-Json -Depth 2)
} catch {
    Write-Host "❌ API root falla:"
    Write-Host $_.Exception.Message
}

Write-Host ""
Write-Host "=== PROBANDO tablas disponibles ==="
$uri2 = 'https://full-supabase.xtremediagnostics.com/rest/v1/?tables=compras_ebay,compras_ebay2'
try {
    $result2 = Invoke-RestMethod -Uri $uri2 -Method GET -Headers $headers -TimeoutSec 15
    Write-Host "✅"
} catch {
    Write-Host "❌ Error: " $_.Exception.Message
}

Write-Host ""
Write-Host "=== INTENTANDO POST A compras_ebay2 ==="
$uri3 = 'https://full-supabase.xtremediagnostics.com/rest/v1/compras_ebay2'
$body = @{
    orden_id = "EBAY-API-TEST"
    producto = "Test desde API"
    total_usd = 99.99
} | ConvertTo-Json
try {
    $result3 = Invoke-RestMethod -Uri $uri3 -Method POST -Headers $headers -Body $body -TimeoutSec 15
    Write-Host "✅ POST funciona"
} catch {
    Write-Host "❌ POST falla:"
    Write-Host $_.Exception.Message
}