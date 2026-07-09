@echo off
title MUTAGEN SYNC - Mutagen + Cloudflare
echo ============================================
echo   MUTAGEN SYNC - Xtreme Diagnostics
echo   Sincronizacion bidireccional permanente
echo ============================================
echo.

:: Step 1: Kill any old cloudflared proxy
taskkill /F /IM cloudflared.exe 2>nul
timeout /t 1 /nobreak >nul

:: Step 2: Start Cloudflare TCP proxy (background)
echo [1/3] Iniciando proxy Cloudflare SSH...
start /B "Cloudflare-Mutagen" C:\Users\javir\.local\bin\cloudflared.exe access tcp --hostname mutagen.xtremediagnostics.com --url localhost:2222 --service-token-id 5ca7d1c8-37f0-4630-9111-a3789e709ee2 --service-token-secret 738f098d7316957bdf818a18f60bb16b430c688a4fb4264813bec9e50baac1b5
timeout /t 3 /nobreak >nul
echo   Proxy iniciado en localhost:2222

:: Step 3: Start Mutagen daemon y sync
echo [2/3] Iniciando Mutagen daemon...
C:\Users\javir\.local\bin\mutagen.exe daemon start 2>nul
timeout /t 2 /nobreak >nul

echo [3/3] Creando sesion de sincronizacion...
C:\Users\javir\.local\bin\mutagen.exe sync create "C:\Users\javir\vs-code-proyectos" "root@localhost:2222:/vs-code-proyectos" --name vs-code-proyectos --mode two-way-resolved --max-entry-count 100000 --ignore-vcs --ignore node_modules --ignore .git --ignore target --ignore .next --ignore .nuxt --ignore dist --ignore build --ignore __pycache__ --ignore .pytest_cache --ignore .venv --ignore vendor --ignore .terraform --ignore .serverless --ignore .wrangler/artifacts 2>&1

echo.
echo ============================================
echo   ESTADO DE SINCRONIZACION:
echo ============================================
timeout /t 3 /nobreak >nul
C:\Users\javir\.local\bin\mutagen.exe sync list

echo.
echo ============================================
echo   ✅ SINCRONIZACION ACTIVA
echo   Proxy Cloudflare corriendo en segundo plano
echo   Para detener: Cierre esta ventana
echo   Para reanudar: Vuelva a ejecutar este script
echo ============================================
pause
