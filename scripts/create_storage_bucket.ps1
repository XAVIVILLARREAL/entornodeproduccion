# Script para verificar y crear bucket cotizaciones-xtreme en Supabase Storage
$token = "eyJhbGciOiJIUzI1NiIsInR5cCI6IkpXVCJ9.eyJyb2xlIjoid2ViX2Fub24ifQ.pJXD3almCyEVF_Z5tWenWDXXot6L9zPBsn_gziHlwzY"

Write-Host "=== Verificando buckets en Supabase Storage ==="

try {
    # Listar buckets existentes
    $response = Invoke-RestMethod -Uri "https://full-supabase.xtremediagnostics.com/storage/v1/bucket" -Method GET -Headers @{
        "Authorization" = "Bearer $token"
        "apikey" = $token
    } -ContentType "application/json"
    
    Write-Host "Buckets encontrados:"
    $response | ConvertTo-Json -Depth 10
} catch {
    Write-Host "Error al listar buckets: $($_.Exception.Message)"
}

Write-Host ""
Write-Host "=== Intentando crear bucket cotizaciones-xtreme ==="

try {
    $body = @{
        id = "cotizaciones-xtreme"
        name = "cotizaciones-xtreme"
        public = $true
    } | ConvertTo-Json
    
    $bytes = [System.Text.Encoding]::UTF8.GetBytes($body)
    
    $response = Invoke-RestMethod -Uri "https://full-supabase.xtremediagnostics.com/storage/v1/bucket" -Method POST -Headers @{
        "Authorization" = "Bearer $token"
        "apikey" = $token
        "Content-Type" = "application/json"
    } -Body $bytes -ContentType "application/json"
    
    Write-Host "SUCCESS: Bucket creado"
    $response | ConvertTo-Json -Depth 10
} catch {
    Write-Host "Error al crear bucket: $($_.Exception.Message)"
    $details = $_.Exception.Response
    if ($details) {
        $reader = [System.IO.StreamReader]::new($details.GetResponseStream())
        $responseBody = $reader.ReadToEnd()
        $reader.Close()
        Write-Host "Response: $responseBody"
    }
}

Write-Host ""
Write-Host "=== Verificando CORS del bucket (si existe) ==="

try {
    $response = Invoke-RestMethod -Uri "https://full-supabase.xtremediagnostics.com/storage/v1/bucket/cotizaciones-xtreme" -Method GET -Headers @{
        "Authorization" = "Bearer $token"
        "apikey" = $token
    }
    
    Write-Host "Bucket info:"
    $response | ConvertTo-Json -Depth 10
} catch {
    Write-Host "Bucket no existe o error: $($_.Exception.Message)"
}