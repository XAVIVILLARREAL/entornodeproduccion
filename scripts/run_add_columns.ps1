$b64 = [Convert]::ToBase64String([IO.File]::ReadAllBytes("$PSScriptRoot\add_columns.sql"))
$cmd = "docker exec supabase-full-db-motor psql -U postgres -d postgres -c `"`$(echo $b64 | base64 -d)`""
$uri = 'https://mcp-server.xtremediagnostics.com/shell/exec?cmd=' + [System.Uri]::EscapeDataString($cmd)
$r = Invoke-RestMethod -Uri $uri -Method GET -Headers @{'X-API-Key' = 'xtreme-god-v3-8f2d9a1b4c'} -TimeoutSec 30
Write-Host "=== COLUMNAS AGREGADAS ==="
Write-Host $r.stdout
if ($r.stderr) { Write-Host "=== ERROR ==="; Write-Host $r.stderr }