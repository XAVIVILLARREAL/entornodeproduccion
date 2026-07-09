@echo off
setlocal enabledelayedexpansion

set "APIKEY=eyJhbGciOiJIUzI1NiIsInR5cCI6IkpXVCJ9.eyJyb2xlIjoid2ViX2Fub24ifQ.pJXD3almCyEVF_Z5tWenWDXXot6L9zPBsn_gziHlwzY"
set "URL=https://full-supabase.xtremediagnostics.com/rest/v1/rpc/exec_sql"

if "%1"=="check" (
  echo === Checking columns in cotizaciones ===
  curl -s -X POST "%URL%" -H "apikey: %APIKEY%" -H "Authorization: Bearer %APIKEY%" -H "Content-Type: application/json" -d "{\"sql\":\"SELECT column_name, data_type, is_nullable FROM information_schema.columns WHERE table_name = 'cotizaciones' ORDER BY ordinal_position;\"}"
  echo.
  goto :eof
)

if "%1"=="add_columns" (
  echo === Adding status column ===
  curl -s -X POST "%URL%" -H "apikey: %APIKEY%" -H "Authorization: Bearer %APIKEY%" -H "Content-Type: application/json" -d "{\"sql\":\"ALTER TABLE cotizaciones ADD COLUMN IF NOT EXISTS status text DEFAULT 'active';\"}"
  echo.
  timeout /t 2 /nobreak >nul
  echo === Adding deleted_at column ===
  curl -s -X POST "%URL%" -H "apikey: %APIKEY%" -H "Authorization: Bearer %APIKEY%" -H "Content-Type: application/json" -d "{\"sql\":\"ALTER TABLE cotizaciones ADD COLUMN IF NOT EXISTS deleted_at timestamp;\"}"
  echo.
  timeout /t 2 /nobreak >nul
  echo === Verifying columns ===
  curl -s -X POST "%URL%" -H "apikey: %APIKEY%" -H "Authorization: Bearer %APIKEY%" -H "Content-Type: application/json" -d "{\"sql\":\"SELECT column_name, data_type, is_nullable FROM information_schema.columns WHERE table_name = 'cotizaciones' ORDER BY ordinal_position;\"}"
  echo.
  goto :eof
)

if "%1"=="check_all" (
  echo === All data in cotizaciones ===
  curl -s -X POST "%URL%" -H "apikey: %APIKEY%" -H "Authorization: Bearer %APIKEY%" -H "Content-Type: application/json" -d "{\"sql\":\"SELECT id::text, folio, contact_id, agente, monto, estado, status, deleted_at, created_at FROM cotizaciones ORDER BY created_at DESC LIMIT 20;\"}"
  echo.
  goto :eof
)

echo Usage: check_cotizaciones_bd.cmd [check^|add_columns^|check_all]