$body = "test content"
$bytes = [System.Text.Encoding]::UTF8.GetBytes($body)

Write-Host "Testing storage endpoint..."

try {
    $response = Invoke-RestMethod -Uri "https://full-supabase.xtremediagnostics.com/storage/v1/object/cotizaciones-xtreme/test.txt" -Method POST -Headers @{
        "Authorization" = "Bearer eyJhbGciOiJIUzI1NiIsInR5cCI6IkpXVCJ9.eyJyb2xlIjoid2ViX2Fub24ifQ.pJXD3almCyEVF_Z5tWenWDXXot6L9zPBsn_gziHlwzY"
        "apikey" = "eyJhbGciOiJIUzI1NiIsInR5cCI6IkpXVCJ9.eyJyb2xlIjoid2ViX2Fub24ifQ.pJXD3almCyEVF_Z5tWenWDXXot6L9zPBsn_gziHlwzY"
        "Content-Type" = "text/plain"
        "x-upsert" = "true"
    } -Body $bytes -ContentType "application/octet-stream" -TimeoutSec 30
    
    Write-Host "SUCCESS: Storage upload worked"
    Write-Host $response
} catch {
    Write-Host "ERROR: $($_.Exception.Message)"
    $details = $_.Exception.Response
    if ($details) {
        Write-Host "Status: $($details.StatusCode) $($details.StatusDescription)"
    }
}