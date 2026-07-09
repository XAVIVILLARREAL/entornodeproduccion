Write-Host "=== PROBANDO MÚLTIPLES URLs ==="

$urls = @(
    "https://full-supabase.xtremediagnostics.com",
    "https://full-supabase.xtremediagnostics.com/rest/v1",
    "http://localhost:8081",
    "http://localhost:8081/rest/v1"
)

$headers = @{
    'apikey' = 'eyJhbGciOiJIUzI1NiIsInR5cCI6IkpXVCJ9.eyJyb2xlIjoid2ViX2Fub24iLCJleHAiOjE3NzgwMjYyNTJ9.EuQKKgTEB6qepV3ojfaMbIAxled7Qq-w2n-ph0XTR3A'
}

foreach ($url in $urls) {
    Write-Host ""
    Write-Host "Probando: $url"
    try {
        $result = Invoke-WebRequest -Uri $url -Method GET -Headers $headers -TimeoutSec 10 -UseBasicParsing
        Write-Host "✅ Status: $($result.StatusCode)"
    } catch {
        Write-Host "❌ Error: $($_.Exception.Message)"
    }
}