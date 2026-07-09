$headers = @{ "X-API-Key" = "xtreme-god-v3-8f2d9a1b4c" }
$cmd = [System.Uri]::EscapeDataString("docker exec supabase-full-db-motor psql -U postgres -d postgres -c `"SELECT key, role FROM anon_key() LIMIT 1;`"")
$url = "https://mcp-server.xtremediagnostics.com/shell/exec?cmd=$cmd"
$result = Invoke-WebRequest -Uri $url -Headers $headers -UseBasicParsing
Write-Host "=== ANON KEY ==="
$result.Content