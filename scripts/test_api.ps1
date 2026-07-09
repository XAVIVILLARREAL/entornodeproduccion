$testUri = 'https://full-supabase.xtremediagnostics.com/rest/v1/compras_ebay2?select=orden_id,producto&limit=3'
$testHeaders = @{
    'apikey' = 'eyJhbGciOiJIUzI1NiIsInR5cCI6IkpXVCJ9.eyJyb2xlIjoid2ViX2Fub24iLCJleHAiOjE3NzgwMjYyNTJ9.EuQKKgTEB6qepV3ojfaMbIAxled7Qq-w2n-ph0XTR3A'
    'Authorization' = 'Bearer eyJhbGciOiJIUzI1NiIsInR5cCI6IkpXVCJ9.eyJyb2xlIjoid2ViX2Fub24iLCJleHAiOjE3NzgwMjYyNTJ9.EuQKKgTEB6qepV3ojfaMbIAxled7Qq-w2n-ph0XTR3A'
    'Content-Type' = 'application/json'
}
Write-Host "=== PROBANDO API compras_ebay2 ==="
try {
    $testResult = Invoke-RestMethod -Uri $testUri -Method GET -Headers $testHeaders -TimeoutSec 15
    Write-Host "✅ API funciona!"
    Write-Host ($testResult | ConvertTo-Json -Depth 3)
} catch {
    Write-Host "❌ API falla:"
    Write-Host $_.Exception.Message
    $err = $_.Exception.Response
    if ($err) {
        $reader = [System.IO.StreamReader]::new($err.GetResponseStream())
        $respBody = $reader.ReadToEnd()
        $reader.Close()
        Write-Host "Response: $respBody"
    }
}

Write-Host ""
Write-Host "=== PROBANDO API compras_ebay ==="
$testUri2 = 'https://full-supabase.xtremediagnostics.com/rest/v1/compras_ebay?select=orden_id,producto&limit=3'
try {
    $testResult2 = Invoke-RestMethod -Uri $testUri2 -Method GET -Headers $testHeaders -TimeoutSec 15
    Write-Host "✅ API funciona!"
    Write-Host ($testResult2 | ConvertTo-Json -Depth 3)
} catch {
    Write-Host "❌ API falla:"
    Write-Host $_.Exception.Message
}