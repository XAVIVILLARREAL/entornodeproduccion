@echo off
echo ============================================
echo   DETENER SINCRONIZACION
echo ============================================
echo.
echo Deteniendo sincronizacion...

:: Detener sync session
C:\Users\javir\.local\bin\mutagen.exe sync terminate vs-code-proyectos 2>nul

:: Detener daemon
C:\Users\javir\.local\bin\mutagen.exe daemon stop 2>nul

:: Matar proxy
taskkill /F /IM cloudflared.exe 2>nul

:: Eliminar tareas programadas
schtasks /delete /tn "Mutagen-Cloudflare-Proxy" /f 2>nul
schtasks /delete /tn "Mutagen-Sync-Daemon" /f 2>nul

echo.
echo   Sincronizacion detenida.
echo   Para reactivar, ejecuta: install_auto_sync.bat
echo ============================================
pause
