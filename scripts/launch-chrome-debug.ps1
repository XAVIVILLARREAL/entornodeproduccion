# 🚀 Lanzar Chrome con Remote Debugging para Cline
# Este script abre Chrome conectado al ERP con el puerto 9222 abierto
# para que el MCP server de Cline pueda inspeccionar, debuggear y leer logs

param(
  [string]$Url = "http://localhost:5002",
  [int]$Port = 9222,
  [switch]$Prod
)

if ($Prod) {
  $Url = "https://erp.xtremediagnostics.com"
}

$ChromePath = "$env:LOCALAPPDATA\Google\Chrome\Application\chrome.exe"
$ErpUrl = $Url
$DebugPort = $Port
$UserDataDir = "$env:USERPROFILE\.chrome-debug-erp"

Write-Host "╔═══════════════════════════════════════════════════════════════╗" -ForegroundColor Cyan
Write-Host "║   🔍 CHROME DEBUG MODE - Conectado a Cline MCP             ║" -ForegroundColor Cyan
Write-Host "╠═══════════════════════════════════════════════════════════════╣" -ForegroundColor Cyan
Write-Host "║  ERP:      $ErpUrl" -ForegroundColor White
Write-Host "║  Puerto:   $DebugPort (remote debugging)" -ForegroundColor White
Write-Host "║  Perfil:   $UserDataDir" -ForegroundColor White
Write-Host "║                                                             ║" -ForegroundColor White
Write-Host "║  ⚡ Cline ahora puede:                                       ║" -ForegroundColor Green
Write-Host "║  • Leer console.log() en tiempo real                        ║" -ForegroundColor Green
Write-Host "║  • Inspeccionar el DOM completo                             ║" -ForegroundColor Green
Write-Host "║  • Ver peticiones de red y errores                          ║" -ForegroundColor Green
Write-Host "║  • Ejecutar JavaScript en la página                         ║" -ForegroundColor Green
Write-Host "║  • Tomar screenshots automáticos                            ║" -ForegroundColor Green
Write-Host "║                                                             ║" -ForegroundColor White
Write-Host "║  ⚠️  NO CIERRES esta ventana - es el puente con Cline        ║" -ForegroundColor Yellow
Write-Host "╚═══════════════════════════════════════════════════════════════╝" -ForegroundColor Cyan
Write-Host ""

# Verificar que Chrome existe
if (-not (Test-Path $ChromePath)) {
    Write-Host "❌ Chrome no encontrado en $ChromePath" -ForegroundColor Red
    Write-Host "🔍 Buscando Chrome en otras ubicaciones..."
    
    $altPaths = @(
        "$env:ProgramFiles\Google\Chrome\Application\chrome.exe",
        "${env:ProgramFiles(x86)}\Google\Chrome\Application\chrome.exe",
        "$env:LOCALAPPDATA\Google\Chrome SxS\Application\chrome.exe"
    )
    
    foreach ($path in $altPaths) {
        if (Test-Path $path) {
            $ChromePath = $path
            Write-Host "✅ Chrome encontrado en: $ChromePath" -ForegroundColor Green
            break
        }
    }
    
    if (-not (Test-Path $ChromePath)) {
        Write-Host "❌ No se pudo encontrar Chrome. Instálalo o especifica la ruta manualmente." -ForegroundColor Red
        exit 1
    }
}

# Crear directorio de perfil si no existe
if (-not (Test-Path $UserDataDir)) {
    New-Item -ItemType Directory -Path $UserDataDir -Force | Out-Null
    Write-Host "📁 Perfil creado en: $UserDataDir" -ForegroundColor Gray
}

# Matar cualquier instancia previa en el puerto
$existingProcess = netstat -ano | Select-String ":$DebugPort"
if ($existingProcess) {
    Write-Host "🔄 Cerrando proceso previo en puerto $DebugPort..." -ForegroundColor Yellow
    $pids = $existingProcess.Line | ForEach-Object { ($_ -split '\s+')[-1] } | Where-Object { $_ -match '^\d+$' } | Select-Object -Unique
    foreach ($pid in $pids) {
        Stop-Process -Id $pid -Force -ErrorAction SilentlyContinue
    }
    Start-Sleep -Seconds 2
}

Write-Host "🚀 Iniciando Chrome en modo debug..." -ForegroundColor Green
Write-Host "   Puerto: $DebugPort" -ForegroundColor Gray
Write-Host "   URL:    $ErpUrl" -ForegroundColor Gray
Write-Host ""

# Lanzar Chrome con remote debugging
$arguments = @(
    "--remote-debugging-port=$DebugPort",
    "--user-data-dir=$UserDataDir",
    "--no-first-run",
    "--no-default-browser-check",
    "--disable-features=TranslateUI",
    "--disable-features=OptimizationGuideModelDownloading",
    "--disable-features=OptimizationHints",
    "--disable-features=MediaRouter",
    "--disable-features=PrivacySandboxSettings4",
    "--disable-crash-reporter",
    "--disable-background-networking",
    "--disable-component-extensions-with-background-pages",
    "--disable-sync",
    "--disable-extensions",
    "--disable-plugins-discovery",
    "--hide-scrollbars",
    "--autoplay-policy=user-gesture-required",
    $ErpUrl
)

try {
    $process = Start-Process -FilePath $ChromePath -ArgumentList $arguments -WindowStyle Maximized -PassThru
    Write-Host "✅ Chrome iniciado con PID: $($process.Id)" -ForegroundColor Green
    Write-Host "✅ Debug activo en http://localhost:$DebugPort" -ForegroundColor Green
    Write-Host ""
    Write-Host "━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━" -ForegroundColor Cyan
    Write-Host "  Cline ya puede conectarse al navegador" -ForegroundColor White
    Write-Host "  y empezar a debuggear automáticamente!" -ForegroundColor White
    Write-Host "━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━" -ForegroundColor Cyan
    Write-Host ""
    Write-Host "💡 Tips:" -ForegroundColor Yellow
    Write-Host "  • Abre la consola (F12) para ver logs manualmente" -ForegroundColor Gray
    Write-Host "  • Cline leerá los errores automáticamente" -ForegroundColor Gray
    Write-Host "  • Si ves un bug, solo dile a Cline y él debuggea" -ForegroundColor Gray
    Write-Host ""
    
    # Esperar a que Chrome se cierre
    $process.WaitForExit()
}
catch {
    Write-Host "❌ Error al iniciar Chrome: $_" -ForegroundColor Red
    exit 1
}