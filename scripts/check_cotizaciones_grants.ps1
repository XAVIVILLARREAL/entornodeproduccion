$headers = @{ "X-API-Key" = "xtreme-god-v3-8f2d9a1b4c" }
$cmd = [System.Uri]::EscapeDataString("docker exec supabase-full-db-motor psql -U postgres -d postgres -c `"SELECT grantee, privilege_type FROM information_schema.table_privileges WHERE table_name = 'cotizaciones' ORDER BY grantee, privilege_type;`"")
$url = "https://mcp-server.xtremediagnostics.com/shell/exec?cmd=$cmd"
$result = Invoke-WebRequest -Uri $url -Headers $headers -UseBasicParsing
Write-Host "=== GRANTS COTIZACIONES ==="
$result.Content