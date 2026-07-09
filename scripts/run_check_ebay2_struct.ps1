$b64 = [Convert]::ToBase64String([IO.File]::ReadAllBytes("$PSScriptRoot\check_ebay2_struct.sql"))
$cmd = "docker exec supabase-full-db-motor psql -U postgres -d postgres -c `"`$(echo $b64 | base64 -d)`""
$uri = 'https://mcp-server.xtremediagnostics.com/shell/exec?cmd=' + [System.Uri]::EscapeDataString($cmd)
$r = Invoke-RestMethod -Uri $uri -Method GET -Headers @{'X-API-Key' = 'xtreme-god-v3-8f2d9a1b4c'} -TimeoutSec 30
Write-Host "=== EBAY2 STRUCTURE ==="
Write-Host $r.stdout