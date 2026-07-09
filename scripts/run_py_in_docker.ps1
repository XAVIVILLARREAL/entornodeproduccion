$cmd = "docker cp scripts/fix_img_query.py supabase-full-db-motor:/tmp/fix_img_query.py"
$uri = 'https://mcp-server.xtremediagnostics.com/shell/exec?cmd=' + [System.Uri]::EscapeDataString($cmd)
$r = Invoke-RestMethod -Uri $uri -Method GET -Headers @{'X-API-Key' = 'xtreme-god-v3-8f2d9a1b4c'} -TimeoutSec 30
Write-Host "Copiado archivo"
Write-Host $r.stdout