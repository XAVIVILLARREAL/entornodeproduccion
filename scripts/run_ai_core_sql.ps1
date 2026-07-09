# Ejecuta las vistas SQL para Nexus AI Core
$headers = @{
    'apikey' = 'eyJhbGciOiJIUzI1NiIsInR5cCI6IkpXVCJ9.eyJyb2xlIjoid2ViX2Fub24ifQ.pJXD3almCyEVF_Z5tWenWDXXot6L9zPBsn_gziHlwzY'
    'Authorization' = 'Bearer eyJhbGciOiJIUzI1NiIsInR5cCI6IkpXVCJ9.eyJyb2xlIjoid2ViX2Fub24ifQ.pJXD3almCyEVF_Z5tWenWDXXot6L9zPBsn_gziHlwzY'
    'Content-Type' = 'application/json'
}
$sql = Get-Content 'C:\Users\javir\vs-code-proyectos\ERP-BEFORE-AI\supabase\migrations\20260519_nexus_ai_core_v01.sql' -Raw
$body = @{sql=$sql} | ConvertTo-Json
try {
    $response = Invoke-WebRequest -Uri 'https://full-supabase.xtremediagnostics.com/rest/v1/rpc/exec_sql' -Method POST -Headers $headers -Body $body -UseBasicParsing
    Write-Output "SQL OK - Status: $($response.StatusCode)"
    Write-Output $response.Content
} catch {
    Write-Output "ERROR: $_"
    if ($_.Exception.Response) {
        $reader = New-Object System.IO.StreamReader($_.Exception.Response.GetResponseStream())
        $reader.BaseStream.Position = 0
        $reader.DiscardBufferedData()
        Write-Output "Response: $($reader.ReadToEnd())"
    }
}
