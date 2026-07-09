# Script para verificar y corregir políticas RLS de cotizaciones
# Ejecutar con: powershell -ExecutionPolicy Bypass -File check_cotizaciones_rls.ps1

$API_KEY = "xtreme-god-v3-8f2d9a1b4c"
$MCP_SERVER = "https://mcp-server.xtremediagnostics.com/shell/exec"

Write-Host "=== VERIFICANDO POLÍTICAS RLS DE COTIZACIONES ===" -ForegroundColor Cyan

# 1. Ver políticas actuales
$QUERY1 = "docker exec supabase-full-db-motor psql -U postgres -d postgres -c `"SELECT policyname, cmd, permissive, roles FROM pg_policies WHERE tablename = 'cotizaciones' ORDER BY policyname;`""
$ENCODED1 = [System.Web.HttpUtility]::UrlEncode($QUERY1)
$RESULT1 = Invoke-WebRequest -Uri "$MCP_SERVER?cmd=$ENCODED1" -Headers @{ "X-API-Key" = $API_KEY } -UseBasicParsing

Write-Host "`n=== POLÍTICAS ACTUALES DE COTIZACIONES ===" -ForegroundColor Yellow
Write-Host $RESULT1.Content

# 2. Ver grants de la tabla
$QUERY2 = "docker exec supabase-full-db-motor psql -U postgres -d postgres -c `"SELECT grantee, privilege_type FROM information_schema.table_privileges WHERE table_name = 'cotizaciones' ORDER BY grantee, privilege_type;`""
$ENCODED2 = [System.Web.HttpUtility]::UrlEncode($QUERY2)
$RESULT2 = Invoke-WebRequest -Uri "$MCP_SERVER?cmd=$ENCODED2" -Headers @{ "X-API-Key" = $API_KEY } -UseBasicParsing

Write-Host "`n=== GRANTS DE COTIZACIONES ===" -ForegroundColor Yellow
Write-Host $RESULT2.Content

# 3. Verificar si RLS está habilitado
$QUERY3 = "docker exec supabase-full-db-motor psql -U postgres -d postgres -c `"SELECT relname, relrowsecurity FROM pg_class WHERE relname = 'cotizaciones';`""
$ENCODED3 = [System.Web.HttpUtility]::UrlEncode($QUERY3)
$RESULT3 = Invoke-WebRequest -Uri "$MCP_SERVER?cmd=$ENCODED3" -Headers @{ "X-API-Key" = $API_KEY } -UseBasicParsing

Write-Host "`n=== RLS HABILITADO ===" -ForegroundColor Yellow
Write-Host $RESULT3.Content

Write-Host "`n=== FIN DE VERIFICACIÓN ===" -ForegroundColor Cyan