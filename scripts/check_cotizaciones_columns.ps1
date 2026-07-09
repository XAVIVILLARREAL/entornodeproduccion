$headers = @{
    'apikey' = 'eyJhbGciOiJIUzI1NiIsInR5cCI6IkpXVCJ9.eyJyb2xlIjoid2ViX2Fub24ifQ.pJXD3almCyEVF_Z5tWenWDXXot6L9zPBsn_gziHlwzY'
    'Authorization' = 'Bearer eyJhbGciOiJIUzI1NiIsInR5cCI6IkpXVCJ9.eyJyb2xlIjoid2ViX2Fub24ifQ.pJXD3almCyEVF_Z5tWenWDXXot6L9zPBsn_gziHlwzY'
    'Content-Type' = 'application/json'
}

$sql = @"
SELECT column_name, data_type, is_nullable 
FROM information_schema.columns 
WHERE table_name = 'cotizaciones' 
ORDER BY ordinal_position;
"@

$body = @{
    sql = $sql
} | ConvertTo-Json

try {
    $response = Invoke-WebRequest -Uri 'https://full-supabase.xtremediagnostics.com/rest/v1/rpc/exec_sql' -Method POST -Headers $headers -Body $body -UseBasicParsing
    Write-Host "StatusCode: $($response.StatusCode)"
    $content = $response.Content | ConvertFrom-Json
    Write-Host "Columns:"
    $content | ForEach-Object { Write-Host "$($_.column_name) - $($_.data_type) - nullable:$($_.is_nullable)" }
}
catch {
    Write-Host "Error: $($_.Exception.Message)"
    if ($_.Exception.Response) {
        $stream = $_.Exception.Response.GetResponseStream()
        $reader = New-Object System.IO.StreamReader($stream)
        Write-Host "Response body: $($reader.ReadToEnd())"
    }
}