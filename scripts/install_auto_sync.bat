@echo off
echo ============================================
echo   INSTALACION COMPLETA - SINCRONIZACION
echo   Automatica, sin intervencion
echo ============================================
echo.

:: ============================================
:: 1. MATAR PROCESOS ANTERIORES
:: ============================================
echo [1/7] Limpiando procesos anteriores...
taskkill /F /IM cloudflared.exe 2>nul
C:\Users\javir\.local\bin\mutagen.exe sync terminate vs-code-proyectos 2>nul
C:\Users\javir\.local\bin\mutagen.exe daemon stop 2>nul
schtasks /delete /tn "Mutagen-Cloudflare-Proxy" /f 2>nul
schtasks /delete /tn "Mutagen-Sync-Daemon" /f 2>nul

:: ============================================
:: 2. CREAR SCRIPT DE ARRANQUE OCULTO (VBS)
:: ============================================
echo [2/7] Creando scripts de arranque...
mkdir C:\Users\javir\.config\mutagen-start 2>nul

:: Crear script VBS que ejecuta sin ventana
del C:\Users\javir\.config\mutagen-start\start-proxy.vbs 2>nul
echo Set WshShell = CreateObject("WScript.Shell") > C:\Users\javir\.config\mutagen-start\start-proxy.tmp
echo WshShell.Run chr(34) ^& "C:\Users\javir\.local\bin\cloudflared.exe" ^& chr(34) ^& " access tcp --hostname mutagen.xtremediagnostics.com --url localhost:2222 --service-token-id 06891345-6e1a-4946-aba6-1323f8c13120 --service-token-secret efa1a50bc67c495f7b034d4a7b85060654217ef56dcd1016ab5cbe172912be6a", 0, False >> C:\Users\javir\.config\mutagen-start\start-proxy.tmp
move /Y C:\Users\javir\.config\mutagen-start\start-proxy.tmp C:\Users\javir\.config\mutagen-start\start-proxy.vbs 2>nul
powershell -Command "(Get-Content C:\Users\javir\.config\mutagen-start\start-proxy.vbs) -join \"`r`n\" | Set-Content C:\Users\javir\.config\mutagen-start\start-proxy.vbs"

:: Crear script batch de post-logueo
del C:\Users\javir\.config\mutagen-start\post-login.bat 2>nul
echo @echo off > C:\Users\javir\.config\mutagen-start\post-login.bat
echo C:\Users\javir\.local\bin\mutagen.exe daemon start 2^>nul >> C:\Users\javir\.config\mutagen-start\post-login.bat
echo C:\Users\javir\.local\bin\mutagen.exe sync create "C:\Users\javir\vs-code-proyectos" "root@localhost:2222:/vs-code-proyectos" --name vs-code-proyectos --mode two-way-resolved --max-entry-count 100000 --ignore-vcs --ignore node_modules --ignore .git --ignore target --ignore .next --ignore .nuxt --ignore dist --ignore build --ignore __pycache__ --ignore .pytest_cache --ignore .venv --ignore vendor --ignore .terraform --ignore .serverless --ignore .wrangler/artifacts --paused 2^>nul >> C:\Users\javir\.config\mutagen-start\post-login.bat
echo C:\Users\javir\.local\bin\mutagen.exe sync resume vs-code-proyectos 2^>nul >> C:\Users\javir\.config\mutagen-start\post-login.bat
echo exit 0 >> C:\Users\javir\.config\mutagen-start\post-login.bat

:: ============================================
:: 3. CREAR TAREAS PROGRAMADAS
:: ============================================
echo [3/7] Creando tarea: Proxy Cloudflare (arr. sistema)...
schtasks /create /tn "Mutagen-Cloudflare-Proxy" /tr "C:\Windows\System32\wscript.exe //B C:\Users\javir\.config\mutagen-start\start-proxy.vbs" /sc ONSTART /delay 0000:15 /f /ru SYSTEM /rl HIGHEST 2>&1

echo [4/7] Creando tarea: Mutagen Daemon (al loguearse)...
schtasks /create /tn "Mutagen-Sync-Daemon" /tr "C:\Users\javir\.config\mutagen-start\post-login.bat" /sc ONLOGON /delay 0000:30 /f /rl HIGHEST 2>&1

:: ============================================
:: 4. INICIAR AHORA (sin esperar reinicio)
:: ============================================
echo [5/7] Iniciando proxy Cloudflare ahora...
schtasks /run /tn "Mutagen-Cloudflare-Proxy" /i 2>nul
timeout /t 5 /nobreak >nul

echo [6/7] Iniciando Mutagen daemon y sesion...
C:\Users\javir\.local\bin\mutagen.exe daemon start 2>nul
timeout /t 3 /nobreak >nul
C:\Users\javir\.local\bin\mutagen.exe sync create "C:\Users\javir\vs-code-proyectos" "root@localhost:2222:/vs-code-proyectos" --name vs-code-proyectos --mode two-way-resolved --max-entry-count 100000 --ignore-vcs --ignore node_modules --ignore .git --ignore target --ignore .next --ignore .nuxt --ignore dist --ignore build --ignore __pycache__ --ignore .pytest_cache --ignore .venv --ignore vendor --ignore .terraform --ignore .serverless --ignore .wrangler/artifacts 2>&1

:: ============================================
:: 5. VERIFICAR ESTADO
:: ============================================
echo [7/7] Verificando estado...
timeout /t 5 /nobreak >nul
echo.
C:\Users\javir\.local\bin\mutagen.exe sync list 2>&1
echo.

:: ============================================
:: 6. MOSTRAR RESUMEN
:: ============================================
echo ============================================
echo   INSTALACION COMPLETADA
echo ============================================
echo.
echo   La sincronizacion es COMPLETAMENTE AUTOMATICA:
echo   - Al encender la laptop: proxy Cloudflare se inicia solo
echo   - Al iniciar sesion: daemon Mutagen arranca y conecta
echo   - Cuando hay cambios en cualquier lado: se sincronizan
echo   - Cuando cierras la laptop: se pausa solo
echo   - Cuando abres la laptop: se reanuda solo
echo.
echo   Sin ventanas, sin interaccion, sin pensar.
echo.
echo   Para ver estado en cualquier momento:
echo      C:\Users\javir\.local\bin\mutagen.exe sync list
echo.
echo   Para detener permanentemente:
echo      scripts\stop_sync.bat
echo ============================================
pause
