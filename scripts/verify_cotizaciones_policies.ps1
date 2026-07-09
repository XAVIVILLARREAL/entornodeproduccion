$headers = @{ "X-API-Key" = "xtreme-god-v3-8f2d9a1b4c" }

# Ver políticas
$cmd1 = [System.Uri]::EscapeDataString('docker exec supabase-full-db-motor psql -U postgres -d postgres -c "SELECT policyname, cmd, permissive, roles FROM pg_policies WHERE tablename = ''''cotizaciones'''' ORDER BY policyname;"')
$url1 = "https://mcp-server.xtremediagnostics.com/shell/exec?cmd=$cmd1"
Write-Host "=== VERIFICANDO POLITICAS RLS ===" -ForegroundColor Cyan
$result1 = Invoke-WebRequest -Uri $url1 -Headers $headers -UseBasicParsing
Write-Host $result1.Content

# Ver grants
$cmd2 = [System.Uri]::EscapeDataString('docker exec supabase-full-db-motor psql -U postgres -d postgres -c "SELECT grantee, privilege_type FROM information_schema.table_privileges WHERE table_name = ''''cotizaciones'''' ORDER BY grantee, privilege_type;"')
$url2 = "https://mcp-server.xtremediagnostics.com/shell/exec?cmd=$cmd2"
Write-Host "`n=== VERIFICANDO GRANTS ===" -ForegroundColor Cyan
$result2 = Invoke-WebRequest -Uri $url2 -Headers $headers -UseBasicParsing
Write-Host $result2.Content

Write-Host "`n=== VERIFICACION COMPLETA ===" -ForegroundColor Green