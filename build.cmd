@echo off
REM ============================================
REM 🟦 ERP Bridge + Chatwoot — Self-Contained Build
REM ============================================
REM Un solo comando construye todo y lo levanta
REM
REM Uso:
REM   build           → construye y levanta con .env (tu config existente)
REM   build fresh     → construye desde cero sin cache
REM   build local     → construye y levanta con defaults autocontenidos
REM ============================================

setlocal enabledelayedexpansion
cd /d "%~dp0"

echo.
echo ╔═══════════════════════════════════════════════╗
echo ║  🟦  ERP Bridge + Chatwoot  🟦               ║
echo ║  Build autocontenido                          ║
echo ╚═══════════════════════════════════════════════╝
echo.

REM ── Detectar modo ──
set ENV_FILE=.env
set CACHE_OPT=
set MODE=%1

if "%MODE%"=="fresh" set CACHE_OPT=--no-cache
if "%MODE%"=="local" set ENV_FILE=.env.selfcontained
if "%MODE%"=="local" echo [INFO] Usando config autocontenida: %ENV_FILE%

REM ── 1. Construir bundles del bridge (local) ──
echo [1/3] Construyendo bundles del bridge...
if not exist node_modules (
    echo [INFO] Instalando dependencias...
    call npm install
    if !ERRORLEVEL! neq 0 (
        echo [ERROR] npm install fallo
        exit /b 1
    )
)

echo [INFO] Build: erp-bridge.js...
call npx vite build --config vite.bridge.config.ts
if %ERRORLEVEL% neq 0 (
    echo [WARN] Bridge build fallo, continuando...
)

echo [INFO] Build: sidecar-bundle.js...
call npx vite build --config vite.sidecar.config.ts
if %ERRORLEVEL% neq 0 (
    echo [WARN] Sidecar build fallo, continuando...
)

echo [INFO] Build: ERP app principal...
call npx vite build
if %ERRORLEVEL% neq 0 (
    echo [WARN] App build fallo, continuando...
)

REM ── 2. Verificar bundles ──
echo.
echo [2/3] Verificando bundles...
if exist dist-erp-bridge\erp-bridge.js (
    echo   ✅ erp-bridge.js listo
) else (
    echo   ⚠️  erp-bridge.js no encontrado
)
if exist dist-sidecar\sidecar-bundle.js (
    echo   ✅ sidecar-bundle.js listo
) else (
    echo   ⚠️  sidecar-bundle.js no encontrado
)

REM ── 3. Docker Compose ──
echo.
echo [3/3] Levantando servicios con Docker Compose...
echo.
docker compose --env-file %ENV_FILE% up -d --build %CACHE_OPT%

if %ERRORLEVEL% equ 0 (
    echo.
    echo ╔═══════════════════════════════════════════════╗
    echo ║  ✅  TODO LISTO                              ║
    echo ║                                             ║
    echo ║  Chatwoot: http://localhost:3000              ║
    echo ║  ERP App:   http://localhost:5010              ║
    echo ║  MinIO:     http://localhost:9001              ║
    echo ║                                             ║
    echo ║  Primera vez? Ejecuta Chatwoot:              ║
    echo ║    Crear cuenta en http://localhost:3000       ║
    echo ║    Ir a Settings → API Tokens → Generar       ║
    echo ║    Copiar token a .env como CHATWOOT_API_TOKEN║
    echo ║    Luego: docker compose restart chatwoot-web ║
    echo ╚═══════════════════════════════════════════════╝
) else (
    echo.
    echo [ERROR] Docker Compose fallo. Revisa los logs.
)

pause
