$b64 = [Convert]::ToBase64String([IO.File]::ReadAllBytes("$PSScriptRoot\restart_postgrest.sql"))
$cmd = "docker exec supabase-full-db-motor psql -U postgres -d postgres -c `"`$(echo $b64 | base64 -d)`""
$uri = 'https://mcp-server.xtremediagnostics.com/shell/exec?cmd=' + [System.Uri]::EscapeDataString($cmd)
$r = Invoke-RestMethod -Uri $uri -Method GET -Headers @{'X-API-Key' = 'xtreme-god-v3-8f2d9a1b4c'} -TimeoutSec 30
Write-Host "=== POSTGREST REINICIADO ==="
Write-Host $r.stdout
if ($r.stderr) { Write-Host "=== ERROR ==="; Write-Host $r.stderr }

# Ahora esperar 3 segundos y probar el API
Start-Sleep -Seconds 3
Write-Host ""
Write-Host "=== PROBANDO API ==="
$testUri = 'https://full-supabase.xtremediagnostics.com/rest/v1/compras_ebay?select=orden_id,producto&limit=3'
$testHeaders = @{
    'apikey' = 'eyJhbGciOiJIUzI1NiIsInR5cCI6IkpXVCJ9.eyJyb2xlIjoid2ViX2Fub24iLCJleHAiOjE3NzgwMjYyNTJ9.EuQKKgTEB6qepV3ojfaMbIAxled7Qq-w2n-ph0XTR3A'
    'Authorization' = 'Bearer eyJhbGciOiJIUzI1NiIsInR5cCI6IkpXVCJ9.eyJyb2xlIjoid2ViX2Fub24iLCJleHAiOjE3NzgwMjYyNTJ9.EuQKKgTEB6qepV3ojfaMbIAxled7Qq-w2n-ph0XTR3A'
}
try {
    $testResult = Invoke-RestMethod -Uri $testUri -Method GET -Headers $testHeaders -TimeoutSec 10
    Write-Host "API funciona! Registros encontrados:"
    Write-Host ($testResult | ConvertTo-Json -Depth 3)
} catch {
    Write-Host "API sigue fallando: $_"
}