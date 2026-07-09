# ==========================================
# MODO DIOS - Bridge Chatwoot -> Supabase Full
# Script AUTOMATICO
# ==========================================
# USO:
#   powershell -ExecutionPolicy Bypass -File .\scripts\bridge-chatwoot-full.ps1
# ==========================================

$ErrorActionPreference = "Stop"
$ScriptDir = Split-Path -Parent $MyInvocation.MyCommand.Path
$ProjectRoot = Resolve-Path "$ScriptDir\.."

Write-Host ""
Write-Host "==============================================" -ForegroundColor Magenta
Write-Host "  MODO DIOS - BRIDGE CHATWOOT->FULL" -ForegroundColor Magenta
Write-Host "  Asistente para conectar Supabase Full" -ForegroundColor Magenta
Write-Host "  a la base de datos de Chatwoot via FDW" -ForegroundColor Magenta
Write-Host "==============================================" -ForegroundColor Magenta

$ModoDios = Join-Path $ScriptDir "modo-dios-seguro.ps1"
if (-not (Test-Path $ModoDios)) {
    Write-Host "ERROR: modo-dios-seguro.ps1 no encontrado" -ForegroundColor Red
    exit 1
}
Write-Host "[OK] modo-dios-seguro.ps1 encontrado" -ForegroundColor Green

function Run-ModoDios {
    param([string]$Action, [string]$Args)
    $cmd = "& '$ModoDios' $Action $Args 2>&1"
    return Invoke-Expression $cmd
}

# PASO 1: Health Check
Write-Host "`n[1/7] Health Check..." -ForegroundColor Cyan
$health = Run-ModoDios -Action "health"
Write-Host $health

# PASO 2: Descubrir password de Chatwoot DB
Write-Host "`n[2/7] Descubriendo acceso a postgres_chatwoot..." -ForegroundColor Cyan
$pwCheck = Run-ModoDios -Action "mcp" -Args '"docker exec postgres_chatwoot env | grep -i password | head -3"'
Write-Host $pwCheck

$testConn = Run-ModoDios -Action "mcp" -Args '"docker exec postgres_chatwoot pg_isready -U postgres 2>&1"'
Write-Host $testConn

# Pedir password al usuario
$cwPassword = Read-Host "Ingresa la password de postgres_chatwoot (o Enter si no tiene)"
if (-not $cwPassword) { $cwPassword = "" }

# PASO 3: Probar conexion
Write-Host "`n[3/7] Probando conexion..." -ForegroundColor Cyan
if ($cwPassword) {
    $test = Run-ModoDios -Action "mcp" -Args '"docker exec postgres_chatwoot PGPASSWORD=$cwPassword psql -U postgres -c SELECT 1 AS test 2>&1"'
} else {
    $test = Run-ModoDios -Action "mcp" -Args '"docker exec postgres_chatwoot psql -U postgres -c SELECT 1 AS test 2>&1"'
}
Write-Host $test
if ($test -match "ERROR") { Write-Host "ERROR de conexion" -ForegroundColor Red; exit 1 }

# PASO 4: Listar tablas
Write-Host "`n[4/7] Tablas de Chatwoot disponibles..." -ForegroundColor Cyan
$tables = Run-ModoDios -Action "mcp" -Args '"docker exec postgres_chatwoot psql -U postgres -d chatwoot -c \dt 2>&1"'
Write-Host $tables

# PASO 5: Crear FDW
Write-Host "`n[5/7] Creando FDW en Supabase Full..." -ForegroundColor Cyan
$fdwSQL = @"
CREATE EXTENSION IF NOT EXISTS postgres_fdw;
DROP SERVER IF EXISTS chatwoot_server CASCADE;
CREATE SERVER chatwoot_server FOREIGN DATA WRAPPER postgres_fdw OPTIONS (host 'postgres_chatwoot', port '5432', dbname 'chatwoot');
CREATE USER MAPPING FOR postgres SERVER chatwoot_server OPTIONS (user 'postgres', password '$cwPassword');
CREATE SCHEMA IF NOT EXISTS chatwoot;
IMPORT FOREIGN SCHEMA public LIMIT TO (contacts, conversations, messages) FROM SERVER chatwoot_server INTO chatwoot;
"@

$fdwResult = Run-ModoDios -Action "mcp" -Args '"docker exec supabase-full-db-motor psql -U postgres -d postgres -c "$fdwSQL" 2>&1"'
Write-Host $fdwResult

# PASO 6: Verificar
Write-Host "`n[6/7] Verificando tablas importadas..." -ForegroundColor Cyan
$verify = Run-ModoDios -Action "mcp" -Args '"docker exec supabase-full-db-motor psql -U postgres -d postgres -c "SELECT table_name FROM information_schema.tables WHERE table_schema='"'chatwoot'"' ORDER BY table_name;" 2>&1"'
Write-Host $verify

$counts = Run-ModoDios -Action "mcp" -Args '"docker exec supabase-full-db-motor psql -U postgres -d postgres -c "SELECT (SELECT COUNT(*) FROM chatwoot.contacts) AS contactos, (SELECT COUNT(*) FROM chatwoot.conversations) AS conversaciones;" 2>&1"'
Write-Host $counts

# PASO 7: Recargar schema
Write-Host "`n[7/7] Recargando schema PostgREST..." -ForegroundColor Cyan
$reload = Run-ModoDios -Action "reload-schema"
Write-Host $reload

# RESUMEN
Write-Host ""
Write-Host "========== BRIDGE COMPLETADO ==========" -ForegroundColor Green
Write-Host "Chatwoot conectado a Supabase Full via FDW" -ForegroundColor Green
Write-Host "Tablas disponibles en schema 'chatwoot':" -ForegroundColor Green
Write-Host "  - chatwoot.contacts" -ForegroundColor White
Write-Host "  - chatwoot.conversations" -ForegroundColor White
Write-Host "  - chatwoot.messages" -ForegroundColor White
Write-Host "========================================" -ForegroundColor Green
