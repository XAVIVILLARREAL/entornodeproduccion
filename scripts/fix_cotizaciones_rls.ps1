$headers = @{ "X-API-Key" = "xtreme-god-v3-8f2d9a1b4c" }
$cmd = [System.Web.HttpUtility]::UrlEncode('docker exec supabase-full-db-motor psql -U postgres -d postgres -c "SELECT policyname, cmd, permissive, roles FROM pg_policies WHERE tablename = ''''cotizaciones'''' ORDER BY policyname;"')
$result = Invoke-WebRequest -Uri "https://mcp-server.xtremediagnostics.com/shell/exec?cmd=$cmd" -Headers $headers -UseBasicParsing
Write-Host "=== POLITICAS RLS COTIZACIONES ==="
$result.Content