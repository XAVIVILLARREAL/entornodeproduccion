@echo off
setlocal enabledelayedexpansion

set "API_URL=https://mcp-server.xtremediagnostics.com/shell/exec"
set "API_KEY=xtreme-god-v3-8f2d9a1b4c"

:: Encode the command manually
set "CMD=docker exec supabase-full-db-motor psql -U postgres -d postgres -c \"SELECT column_name, data_type, is_nullable FROM information_schema.columns WHERE table_name = 'cotizaciones' ORDER BY ordinal_position;\""

:: URL encode the command (simple version)
set "ENCODED=docker%20exec%20supabase-full-db-motor%20psql%20-U%20postgres%20-d%20postgres%20-c%20%22SELECT%20column_name%2C%20data_type%2C%20is_nullable%20FROM%20information_schema.columns%20WHERE%20table_name%20%3D%20%27cotizaciones%27%20ORDER%20BY%20ordinal_position%3B%22"

set "FULL_URL=%API_URL%?cmd=%ENCODED%"

echo Calling: %FULL_URL%
echo.

:: Use powershell to make the request
powershell -NoProfile -Command "$response = try { Invoke-WebRequest -Uri '%FULL_URL%' -Headers @{'X-API-Key'='%API_KEY%'} -UseBasicParsing -SkipCertificateCheck; Write-Host ('StatusCode: ' + $response.StatusCode); Write-Host 'Response: ' + $response.Content } catch { Write-Host 'Error: ' + $_.Exception.Message; if ($_.Exception.Response) { $stream = $_.Exception.Response.GetResponseStream(); $reader = New-Object System.IO.StreamReader($stream); Write-Host 'Body: ' + $reader.ReadToEnd() } }"