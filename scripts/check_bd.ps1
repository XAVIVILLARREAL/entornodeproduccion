$headers = @{
    'apikey' = 'eyJhbGciOiJIUzI1NiIsInR5cCI6IkpXVCJ9.eyJyb2xlIjoid2ViX2Fub24ifQ.pJXD3almCyEVF_Z5tWenWDXXot6L9zPBsn_gziHlwzY'
    'Authorization' = 'Bearer eyJhbGciOiJIUzI1NiIsInR5cCI6IkpXVCJ9.eyJyb2xlIjoid2ViX2Fub24ifQ.pJXD3almCyEVF_Z5tWenWDXXot6L9zPBsn_gziHlwzY'
    'Content-Type' = 'application/json'
}

$action = $args[0]
if (-not $action) { $action = "check" }

function Exec-Sql($sql) {
    $body = @{ sql = $sql } | ConvertTo-Json
    try {
        $response = Invoke-WebRequest -Uri 'https://full-supabase.xtremediagnostics.com/rest/v1/rpc/exec_sql' -Method POST -Headers $headers -Body $body -UseBasicParsing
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

if ($action -eq "check") {
    Write-Host "=== Columns in cotizaciones ==="
    Exec-Sql "SELECT column_name, data_type, is_nullable FROM information_schema.columns WHERE table_name = 'cotizaciones' ORDER BY ordinal_position;"
}
elseif ($action -eq "data") {
    Write-Host "=== Recent data in cotizaciones ==="
    Exec-Sql "SELECT id::text, folio, contact_id, agente, estado, monto_total FROM cotizaciones ORDER BY created_at DESC LIMIT 10;"
}
elseif ($action -eq "add_columns") {
    Write-Host "=== Adding status column ==="
    Exec-Sql "ALTER TABLE cotizaciones ADD COLUMN IF NOT EXISTS status text DEFAULT 'active';"
    Start-Sleep -Seconds 1
    Write-Host "=== Adding deleted_at column ==="
    Exec-Sql "ALTER TABLE cotizaciones ADD COLUMN IF NOT EXISTS deleted_at timestamp;"
    Start-Sleep -Seconds 1
    Write-Host "=== Verifying columns ==="
    Exec-Sql "SELECT column_name, data_type, is_nullable FROM information_schema.columns WHERE table_name = 'cotizaciones' ORDER BY ordinal_position;"
}
elseif ($action -eq "test_delete") {
    Write-Host "=== Testing soft delete on first record ==="
    Exec-Sql "UPDATE cotizaciones SET status = 'deleted', deleted_at = NOW() WHERE id = (SELECT id FROM cotizaciones ORDER BY created_at DESC LIMIT 1) RETURNING id::text, status, deleted_at;"
}
else {
    Write-Host "Usage: check_bd.ps1 [check|data|add_columns|test_delete]"
}