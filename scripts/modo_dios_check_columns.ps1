$apiUrl = "https://mcp-server.xtremediagnostics.com/shell/exec"
$apiKey = "xtreme-god-v3-8f2d9a1b4c"

$cmd = 'docker exec supabase-full-db-motor psql -U postgres -d postgres -c "SELECT column_name, data_type, is_nullable FROM information_schema.columns WHERE table_name = ''cotizaciones'' ORDER BY ordinal_position;"'
$encodedCmd = [System.Web.HttpUtility]::UrlEncode($cmd)
$fullUrl = "$apiUrl?cmd=$encodedCmd"

$headers = @{
    "X-API-Key" = $apiKey
}

try {
    $response = Invoke-WebRequest -Uri $fullUrl -Headers $headers -UseBasicParsing -SkipCertificateCheck
    Write-Host "StatusCode: $($response.StatusCode)"
    Write-Host "Response: $($response.Content)"
} catch {
    Write-Host "Error: $($_.Exception.Message)"
    if ($_.Exception.Response) {
        $stream = $_.Exception.Response.GetResponseStream()
        $reader = New-Object System.IO.StreamReader($stream)
        Write-Host "Body: $($reader.ReadToEnd())"
    }
}