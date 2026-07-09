param(
    [string]$Action = "check"
)

$apiKey = "eyJhbGciOiJIUzI1NiIsInR5cCI6IkpXVCJ9.eyJyb2xlIjoid2ViX2Fub24ifQ.pJXD3almCyEVF_Z5tWenWDXXot6L9zPBsn_gziHlwzY"
$url = "https://full-supabase.xtremediagnostics.com/rest/v1/rpc/exec_sql"

$headers = @{
    'apikey' = $apiKey
    'Authorization' = "Bearer $apiKey"
    'Content-Type' = 'application/json'
}

function Exec-Sql {
    param([string]$Sql)
    $body = @{ sql = $Sql } | ConvertTo-Json
    try {
        $response = Invoke-WebRequest -Uri $url -Method POST -Headers $headers -Body $body -UseBasicParsing
        Write-Host $response.Content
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
    Exec-Sql -Sql "SELECT column_name, data_type, is_nullable FROM information_schema.columns WHERE table_name = 'cotizaciones' ORDER BY ordinal_position;"
}
elseif ($Action -eq "add_columns") {
    Write-Host "=== Adding status column ==="
    Exec-Sql -Sql "ALTER TABLE cotizaciones ADD COLUMN IF NOT EXISTS status text DEFAULT 'active';"
    Start-Sleep -Seconds 1
    Write-Host "=== Adding deleted_at column ==="
    Exec-Sql -Sql "ALTER TABLE cotizaciones ADD COLUMN IF NOT EXISTS deleted_at timestamp;"
    Start-Sleep -Seconds 1
    Write-Host "=== Verifying columns were added ==="
    Exec-Sql -Sql "SELECT column_name, data_type, is_nullable FROM information_schema.columns WHERE table_name = 'cotizaciones' ORDER BY ordinal_position;"
}
elseif ($Action -eq "update_rls") {
    Write-Host "=== Updating RLS policies for cotizaciones ==="
    Exec-Sql -Sql "ALTER TABLE cotizaciones ENABLE ROW LEVEL SECURITY;"
    Start-Sleep -Seconds 1
    Exec-Sql -Sql "DROP POLICY IF EXISTS select_cotizaciones ON cotizaciones; CREATE POLICY select_cotizaciones ON cotizaciones FOR SELECT USING (true);"
    Start-Sleep -Seconds 1
    Exec-Sql -Sql "DROP POLICY IF EXISTS insert_cotizaciones ON cotizaciones; CREATE POLICY insert_cotizaciones ON cotizaciones FOR INSERT WITH CHECK (true);"
    Start-Sleep -Seconds 1
    Exec-Sql -Sql "DROP POLICY IF EXISTS update_cotizaciones ON cotizaciones; CREATE POLICY update_cotizaciones ON cotizaciones FOR UPDATE USING (true) WITH CHECK (true);"
    Start-Sleep -Seconds 1
    Exec-Sql -Sql "DROP POLICY IF EXISTS delete_cotizaciones ON cotizaciones; CREATE POLICY delete_cotizaciones ON cotizaciones FOR DELETE USING (true);"
}
elseif ($Action -eq "gen_uuid") {
    Write-Host "=== Generating UUID extension check ==="
    Exec-Sql -Sql "SELECT * FROM pg_extension WHERE extname = 'uuid-ossp';"
}