# Script para probar upload a S3 vía Cloudflare Worker
$token = "eyJhbGciOiJIUzI1NiIsInR5cCI6IkpXVCJ9.eyJyb2xlIjoid2ViX2Fub24ifQ.pJXD3almCyEVF_Z5tWenWDXXot6L9zPBsn_gziHlwzY"

Write-Host "=== Verificando Supabase Database (cotizaciones table) ==="

try {
    $response = Invoke-RestMethod -Uri "https://full-supabase.xtremediagnostics.com/rest/v1/cotizaciones?select=id,folio&limit=3" -Method GET -Headers @{
        "Authorization" = "Bearer $token"
        "apikey" = $token
        "Content-Type" = "application/json"
    }
    
    Write-Host "Cotizaciones encontradas:"
    $response | ConvertTo-Json -Depth 5
} catch {
    Write-Host "Error: $($_.Exception.Message)"
}

Write-Host ""
Write-Host "=== Verificando tablas disponibles ==="

try {
    $response = Invoke-RestMethod -Uri "https://full-supabase.xtremediagnostics.com/rest/v1/?limit=5" -Method GET -Headers @{
        "Authorization" = "Bearer $token"
        "apikey" = $token
        "Content-Type" = "application/json"
    }
    
    Write-Host "Tablas: $($response | ConvertTo-Json)"
} catch {
    Write-Host "Error: $($_.Exception.Message)"
}

Write-Host ""
Write-Host "=== Probando upload S3 vía Worker (el existente) ==="

try {
    # Usar el endpoint del worker de Cloudflare
    $workerUrl = "https://erp-before-ai.pages.dev/api/s3/upload"
    
    $timestamp = [DateTimeOffset]::Now.ToUnixTimeMilliseconds()
    $testKey = "test/$timestamp-test.txt"
    
    $body = @{
        bucket = "cotizaciones-xtreme"
        key = $testKey
        data = [Convert]::ToBase64String([System.Text.Encoding]::UTF8.GetBytes("Test content $(Get-Date)"))
        contentType = "text/plain"
    } | ConvertTo-Json
    
    $bytes = [System.Text.Encoding]::UTF8.GetBytes($body)
    
    $response = Invoke-WebRequest -Uri $workerUrl -Method POST -Headers @{
        "Content-Type" = "application/json"
    } -Body $bytes
    
    Write-Host "Worker response: $($response.StatusCode) - $($response.Content)"
} catch {
    Write-Host "Worker error: $($_.Exception.Message)"
}

Write-Host ""
Write-Host "=== Verificando si el bucket existe directamente en S3 ==="

try {
    $s3Url = "https://s3.xtremediagnostics.com/cotizaciones-xtreme?max-keys=1"
    $response = Invoke-WebRequest -Uri $s3Url -Method HEAD -Headers @{
        "Authorization" = "AWS PMVOF73TI5D7H0HQ0PX3:GyQgYLdOu8jp2KzAl58vy92EqTPS7DA+0KpiUz2l"
    }
    
    Write-Host "S3 response: $($response.StatusCode)"
} catch {
    Write-Host "S3 error: $($_.Exception.Message)"
    $details = $_.Exception.Response
    if ($details) {
        Write-Host "Status: $($details.StatusCode) - $($details.StatusDescription)"
    }
}