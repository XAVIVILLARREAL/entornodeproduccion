$headers = @{ "X-API-Key" = "xtreme-god-v3-8f2d9a1b4c" }
$cmd = [System.Uri]::EscapeDataString("docker exec supabase-full-db-motor psql -U postgres -d postgres -c `"SELECT policyname, cmd FROM pg_policies WHERE tablename = 'cotizaciones' ORDER BY policyname;`"")
$url = "https://mcp-server.xtremediagnostics.com/shell/exec?cmd=$cmd"
$result = Invoke-WebRequest -Uri $url -Headers $headers -UseBasicParsing
Write-Host "=== POLITICAS ==="
$result.Content