param(
    [string]$Action = "check"
)

$apiUrl = "https://mcp-server.xtremediagnostics.com/shell/exec"
$apiKey = "xtreme-god-v3-8f2d9a1b4c"

function Call-ModoDios {
    param([string]$SqlCommand)
    
    $cmd = "docker exec supabase-full-db-motor psql -U postgres -d postgres -c ""$SqlCommand"""
    $encoded = [System.Web.HttpUtility]::UrlEncode($cmd)
    $fullUrl = "$apiUrl?cmd=$encoded"
    
    $headers = @{
        "X-API-Key" = $apiKey
    }
    
    try {
        $response = Invoke-WebRequest -Uri $fullUrl -Headers $headers -UseBasicParsing -SkipCertificateCheck
        Write-Host "StatusCode: $($response.StatusCode)"
        Write-Host "Response: $($response.Content)"
    }
    catch {
        Write-Host "Error: $($_.Exception.Message)"
        if ($_.Exception.Response) {
            $stream = $_.Exception.Response.GetResponseStream()
            $reader = New-Object System.IO.StreamReader($stream)
            Write-Host "Body: $($reader.ReadToEnd())"
        }
    }
}

if ($Action -eq "check") {
    Write-Host "=== Checking columns in cotizaciones ==="
    Call-ModoDios -SqlCommand "SELECT column_name, data_type, is_nullable FROM information_schema.columns WHERE table_name = 'cotizaciones' ORDER BY ordinal_position;"
}
elseif ($Action -eq "add_columns") {
    Write-Host "=== Adding status and deleted_at columns to cotizaciones ==="
    Call-ModoDios -SqlCommand "ALTER TABLE cotizaciones ADD COLUMN IF NOT EXISTS status text DEFAULT 'active';"
    Start-Sleep -Seconds 1
    Call-ModoDios -SqlCommand "ALTER TABLE cotizaciones ADD COLUMN IF NOT EXISTS deleted_at timestamp;"
    Start-Sleep -Seconds 1
    Write-Host "=== Verifying columns were added ==="
    Call-ModoDios -SqlCommand "SELECT column_name, data_type, is_nullable FROM information_schema.columns WHERE table_name = 'cotizaciones' ORDER BY ordinal_position;"
}