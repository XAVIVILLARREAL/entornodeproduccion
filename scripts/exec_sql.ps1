$cmd = "docker exec supabase-full-db-motor sh -c 'psql -U postgres -d postgres -f /tmp/fix_img_query.sql'"
$uri = 'https://mcp-server.xtremediagnostics.com/shell/exec?cmd=' + [System.Uri]::EscapeDataString($cmd)
$r = Invoke-RestMethod -Uri $uri -Method GET -Headers @{'X-API-Key' = 'xtreme-god-v3-8f2d9a1b4c'} -TimeoutSec 30
Write-Host $r.stdout