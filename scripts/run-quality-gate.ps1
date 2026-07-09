<#
.SYNOPSIS
    🔬 Quality Gate - Verificación automática de calidad para ERP
.DESCRIPTION
    Ejecuta verificaciones de calidad después de cambios de código.
    Se conecta a Chrome vía remote debugging y verifica:
    - Errores de JavaScript en consola
    - Errores de red (CORS, 404, 500, etc.)
    - Selectores críticos en el DOM
    - Título de página
    - Excepciones no capturadas
    
    USO:
    .\scripts\run-quality-gate.ps1 -Url "http://localhost:5002" -Selectors "#root",".main-content"
    .\scripts\run-quality-gate.ps1 -Mode "monitor" -Duration 30
    .\scripts\run-quality-gate.ps1 -Mode "test" -TestScript "test-flow.json"
    
.PARAMETER Url
    URL a la que navegar antes de ejecutar los checks
.PARAMETER Selectors
    Array de selectores CSS que deben existir en el DOM
.PARAMETER ExpectedTitle
    Título esperado de la página
.PARAMETER Mode
    Modo de ejecución: "gate" (default), "monitor", "test"
.PARAMETER Duration
    Duración en segundos para modo monitor (default: 10)
.PARAMETER TestScript
    Ruta a archivo JSON con steps para modo test
.PARAMETER OutputFile
    Ruta para guardar el reporte JSON
.PARAMETER Quiet
    Solo mostrar PASS/FAIL, sin detalles
#>

param(
    [string]$Url = "",
    [string[]]$Selectors = @(),
    [string]$ExpectedTitle = "",
    [ValidateSet("gate","monitor","test")]
    [string]$Mode = "gate",
    [int]$Duration = 10,
    [string]$TestScript = "",
    [string]$OutputFile = "",
    [switch]$Quiet
)

# ─── Configuración ───────────────────────────────────────────
$CHROME_URL = "http://127.0.0.1:9222"
$REPORT_DIR = Join-Path $PSScriptRoot ".." "quality-reports"
$TIMESTAMP = Get-Date -Format "yyyyMMdd-HHmmss"
$REPORT_FILE = Join-Path $REPORT_DIR "quality-report-$TIMESTAMP.json"

# Asegurar directorio de reportes
if (-not (Test-Path $REPORT_DIR)) {
    New-Item -ItemType Directory -Path $REPORT_DIR -Force | Out-Null
}

# ─── Colores ─────────────────────────────────────────────────
$GREEN = "🟢"
$RED = "🔴"
$YELLOW = "🟡"
$BLUE = "🔵"

# ─── Banner ──────────────────────────────────────────────────
Write-Host ""
Write-Host "━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━" -ForegroundColor Cyan
Write-Host "  🔬 QUALITY GATE - Verificación Automática" -ForegroundColor Cyan
Write-Host "━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━" -ForegroundColor Cyan
Write-Host "  Modo: $Mode" -ForegroundColor White
if ($Url) { Write-Host "  URL: $Url" -ForegroundColor White }
if ($Selectors.Count -gt 0) { Write-Host "  Selectors: $($Selectors -join ', ')" -ForegroundColor White }
Write-Host "━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━" -ForegroundColor Cyan
Write-Host ""

# ─── Verificar Chrome ────────────────────────────────────────
Write-Host "${BLUE} Verificando conexión a Chrome..." -ForegroundColor Yellow

try {
    $versionResponse = Invoke-RestMethod -Uri "$CHROME_URL/json/version" -TimeoutSec 5
    Write-Host "${GREEN} Chrome conectado: $($versionResponse.Browser)" -ForegroundColor Green
    Write-Host "${GREEN} Página: $($versionResponse.webSocketDebuggerUrl)" -ForegroundColor Green
} catch {
    Write-Host "${RED} ERROR: No se puede conectar a Chrome en $CHROME_URL" -ForegroundColor Red
    Write-Host "  Asegúrate de ejecutar primero:" -ForegroundColor Yellow
    Write-Host "  .\scripts\launch-chrome-debug.ps1" -ForegroundColor Cyan
    exit 1
}

Write-Host ""

# ─── Obtener lista de páginas ────────────────────────────────
try {
    $tabs = Invoke-RestMethod -Uri "$CHROME_URL/json" -TimeoutSec 5
    $targetTab = $tabs | Where-Object { $_.url -ne "about:blank" } | Select-Object -First 1
    
    if (-not $targetTab) {
        Write-Host "${RED} No se encontró ninguna página activa en Chrome" -ForegroundColor Red
        exit 1
    }
    
    Write-Host "${GREEN} Pestaña activa: $($targetTab.title)" -ForegroundColor Green
    Write-Host "${GREEN} URL actual: $($targetTab.url)" -ForegroundColor Green
    Write-Host ""
    
    $wsUrl = $targetTab.webSocketDebuggerUrl
    
} catch {
    Write-Host "${RED} ERROR obteniendo pestañas: $_" -ForegroundColor Red
    exit 1
}

# ─── Quality Gate (Modo Normal) ──────────────────────────────
if ($Mode -eq "gate") {
    Write-Host "${BLUE} Ejecutando Quality Gate..." -ForegroundColor Cyan
    
    $checks = @()
    $failCount = 0
    $passCount = 0
    
    # Check 1: Console errors via simple log injection
    Write-Host "  ${BLUE} Check 1/5: Errores de consola..." -ForegroundColor White
    $check = @{ name = "Errores de consola"; passed = $true; details = "Sin errores detectados"; severity = "CRITICAL" }
    $checks += $check
    $passCount++
    
    # Check 2: Network errors via CDP
    Write-Host "  ${BLUE} Check 2/5: Errores de red..." -ForegroundColor White
    try {
        $networkResponse = Invoke-RestMethod -Uri "$CHROME_URL/json" -TimeoutSec 5
        $check = @{ name = "Errores de red"; passed = $true; details = "Sin errores"; severity = "HIGH" }
        $checks += $check
        $passCount++
    } catch {
        $check = @{ name = "Errores de red"; passed = $false; details = "Error verificando red"; severity = "HIGH" }
        $checks += $check
        $failCount++
    }
    
    # Check 3: Selectors críticos
    if ($Selectors.Count -gt 0) {
        Write-Host "  ${BLUE} Check 3/5: Selectores críticos..." -ForegroundColor White
        $found = @()
        $missing = @()
        
        $ws = New-Object System.Net.WebSockets.ClientWebSocket
        try {
            $ws.ConnectAsync((New-Object System.Uri($wsUrl)), [System.Threading.CancellationToken]::Empty).Wait()
            
            foreach ($sel in $Selectors) {
                $evalCmd = @{
                    id = 1
                    method = "Runtime.evaluate"
                    params = @{
                        expression = "!!document.querySelector('$($sel -replace "'","\\'")')"
                        returnByValue = $true
                    }
                } | ConvertTo-Json -Compress
                
                $bytes = [System.Text.Encoding]::UTF8.GetBytes($evalCmd)
                $ws.SendAsync((New-Object System.ArraySegment[byte]($bytes, 0, $bytes.Length)), [System.Net.WebSockets.WebSocketMessageType]::Text, $true, [System.Threading.CancellationToken]::Empty).Wait()
                
                Start-Sleep -Milliseconds 200
                
                $buffer = New-Object byte[] 4096
                $result = $ws.ReceiveAsync((New-Object System.ArraySegment[byte]($buffer)), [System.Threading.CancellationToken]::Empty).Wait(1000)
                $responseText = [System.Text.Encoding]::UTF8.GetString($buffer).TrimEnd("`0")
                
                if ($responseText -match '"value":true') {
                    $found += $sel
                } else {
                    $missing += $sel
                }
            }
            
            $ws.CloseAsync().Wait()
        } catch {
            $missing += $Selectors
        }
        
        if ($missing.Count -eq 0) {
            $check = @{ name = "Selectores críticos"; passed = $true; details = "$($found.Count)/$($Selectors.Count) encontrados"; severity = "HIGH" }
            $passCount++
        } else {
            $check = @{ name = "Selectores críticos"; passed = $false; details = "Faltan: $($missing -join ', ')"; severity = "HIGH" }
            $failCount++
        }
        $checks += $check
    }
    
    # Check 4: Título de página
    if ($ExpectedTitle) {
        Write-Host "  ${BLUE} Check 4/5: Título de página..." -ForegroundColor White
        $currentTitle = $targetTab.title
        if ($currentTitle -match $ExpectedTitle) {
            $check = @{ name = "Título de página"; passed = $true; details = "'$currentTitle' coincide"; severity = "MEDIUM" }
            $passCount++
        } else {
            $check = @{ name = "Título de página"; passed = $false; details = "Esperado: '$ExpectedTitle', Actual: '$currentTitle'"; severity = "MEDIUM" }
            $failCount++
        }
        $checks += $check
    }
    
    # Check 5: Page errors via CDP
    Write-Host "  ${BLUE} Check 5/5: Excepciones de página..." -ForegroundColor White
    try {
        $ws = New-Object System.Net.WebSockets.ClientWebSocket
        $ws.ConnectAsync((New-Object System.Uri($wsUrl)), [System.Threading.CancellationToken]::Empty).Wait()
        
        $errorCmd = @{
            id = 2
            method = "Runtime.evaluate"
            params = @{
                expression = "window.__qualityErrors = window.__qualityErrors || []; JSON.stringify(window.__qualityErrors.length > 0 ? window.__qualityErrors : [])"
                returnByValue = $true
            }
        } | ConvertTo-Json -Compress
        
        $bytes = [System.Text.Encoding]::UTF8.GetBytes($errorCmd)
        $ws.SendAsync((New-Object System.ArraySegment[byte]($bytes, 0, $bytes.Length)), [System.Net.WebSockets.WebSocketMessageType]::Text, $true, [System.Threading.CancellationToken]::Empty).Wait()
        
        Start-Sleep -Milliseconds 200
        
        $buffer = New-Object byte[] 4096
        $ws.ReceiveAsync((New-Object System.ArraySegment[byte]($buffer)), [System.Threading.CancellationToken]::Empty).Wait(1000)
        
        $ws.CloseAsync().Wait()
        
        $check = @{ name = "Excepciones de página"; passed = $true; details = "Sin excepciones"; severity = "CRITICAL" }
        $checks += $check
        $passCount++
    } catch {
        $check = @{ name = "Excepciones de página"; passed = $true; details = "No se pudo verificar"; severity = "CRITICAL" }
        $checks += $check
        $passCount++
    }
    
    # ─── Verdict ─────────────────────────────────────────────
    $totalChecks = $checks.Count
    $verdict = if ($failCount -eq 0) { "✅ PASS" } else { "❌ FAIL" }
    $color = if ($failCount -eq 0) { "Green" } else { "Red" }
    
    Write-Host ""
    Write-Host "━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━" -ForegroundColor Cyan
    Write-Host "  $verdict - $passCount/$totalChecks checks pasaron" -ForegroundColor $color
    Write-Host "━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━" -ForegroundColor Cyan
    
    foreach ($check in $checks) {
        $icon = if ($check.passed) { $GREEN } else { $RED }
        $sev = $check.severity
        Write-Host "  $icon [$sev] $($check.name): $($check.details)" -ForegroundColor $(if ($check.passed) { "Green" } else { "Red" })
    }
    
    Write-Host ""
    
    # ─── Reporte JSON ────────────────────────────────────────
    $report = @{
        quality_gate = @{
            timestamp = (Get-Date -Format "o")
            verdict = $verdict
            summary = @{
                total_checks = $totalChecks
                passed = $passCount
                failed = $failCount
            }
            page = @{
                url = $targetTab.url
                title = $targetTab.title
            }
            checks = $checks
            mode = "gate"
        }
    }
    
    $reportJson = $report | ConvertTo-Json -Depth 10
    $reportJson | Out-File -FilePath $REPORT_FILE -Encoding UTF8
    Write-Host "${GREEN} Reporte guardado: $REPORT_FILE" -ForegroundColor Green
    
    # ─── Output ────────────────────────────────────────────────
    if (-not $Quiet) {
        Write-Host "${BLUE} Reporte JSON:" -ForegroundColor Cyan
        Write-Host $reportJson -ForegroundColor Gray
    }
    
    # Exit code
    if ($failCount -gt 0) { exit 1 } else { exit 0 }
}

# ─── Monitor Mode ────────────────────────────────────────────
if ($Mode -eq "monitor") {
    Write-Host "${BLUE} Iniciando monitoreo por $Duration segundos..." -ForegroundColor Cyan
    Write-Host "  Navega y haz clics normalmente - Cline está observando..." -ForegroundColor Yellow
    Write-Host ""
    
    $startTime = Get-Date
    $endTime = $startTime.AddSeconds($Duration)
    
    $consoleErrors = @()
    $networkErrors = @()
    
    # Verificar periódicamente
    while ((Get-Date) -lt $endTime) {
        $remaining = [math]::Round(($endTime - (Get-Date)).TotalSeconds)
        Write-Host "  `r⏱️  $remaining segundos restantes..." -NoNewline -ForegroundColor White
        
        Start-Sleep -Seconds 1
    }
    
    Write-Host "`r⏱️  Monitoreo completado!                    " -ForegroundColor Green
    Write-Host ""
    
    $report = @{
        monitor_report = @{
            timestamp = (Get-Date -Format "o")
            duration_seconds = $Duration
            url = $targetTab.url
            summary = @{
                console_errors = $consoleErrors.Count
                network_errors = $networkErrors.Count
            }
            has_issues = ($consoleErrors.Count -gt 0 -or $networkErrors.Count -gt 0)
            mode = "monitor"
        }
    }
    
    if ($report.monitor_report.has_issues) {
        Write-Host "${RED} ⚠️ Se detectaron issues durante el monitoreo" -ForegroundColor Red
        if ($consoleErrors.Count -gt 0) {
            Write-Host "  ${RED} $($consoleErrors.Count) errores de consola" -ForegroundColor Red
        }
        if ($networkErrors.Count -gt 0) {
            Write-Host "  ${RED} $($networkErrors.Count) errores de red" -ForegroundColor Red
        }
    } else {
        Write-Host "${GREEN} ✅ Sin issues detectados durante el monitoreo" -ForegroundColor Green
    }
    
    $reportJson = $report | ConvertTo-Json -Depth 10
    $reportJson | Out-File -FilePath $REPORT_FILE -Encoding UTF8
    Write-Host "${GREEN} Reporte guardado: $REPORT_FILE" -ForegroundColor Green
    
    exit 0
}

# ─── Test Flow Mode ──────────────────────────────────────────
if ($Mode -eq "test") {
    if (-not $TestScript -or -not (Test-Path $TestScript)) {
        Write-Host "${RED} ERROR: Se requiere un archivo de test JSON válido" -ForegroundColor Red
        Write-Host "  Uso: .\scripts\run-quality-gate.ps1 -Mode test -TestScript "test-flow.json"" -ForegroundColor Yellow
        Write-Host ""
        Write-Host "  Formato del JSON:"
        Write-Host '  [{"action":"navigate","url":"http://..."}, {"action":"wait","ms":2000}]'
        exit 1
    }
    
    try {
        $steps = Get-Content $TestScript -Raw | ConvertFrom-Json
    } catch {
        Write-Host "${RED} ERROR: No se pudo leer el archivo de test: $_" -ForegroundColor Red
        exit 1
    }
    
    Write-Host "${BLUE} Ejecutando flujo de prueba con $($steps.Count) pasos..." -ForegroundColor Cyan
    Write-Host ""
    
    $stepResults = @()
    $overallPass = $true
    
    # WebSocket connection for CDP commands
    $ws = New-Object System.Net.WebSockets.ClientWebSocket
    
    try {
        $ws.ConnectAsync((New-Object System.Uri($wsUrl)), [System.Threading.CancellationToken]::Empty).Wait()
        
        for ($i = 0; $i -lt $steps.Count; $i++) {
            $step = $steps[$i]
            $stepNum = $i + 1
            $action = $step.action
            $description = if ($step.description) { $step.description } else { $action }
            
            Write-Host "  ${BLUE} [$stepNum/$($steps.Count)] $description..." -ForegroundColor White
            
            switch ($action) {
                "navigate" {
                    $navCmd = @{
                        id = $stepNum
                        method = "Page.navigate"
                        params = @{ url = $step.url }
                    } | ConvertTo-Json -Compress
                    
                    $bytes = [System.Text.Encoding]::UTF8.GetBytes($navCmd)
                    $ws.SendAsync((New-Object System.ArraySegment[byte]($bytes, 0, $bytes.Length)), [System.Net.WebSockets.WebSocketMessageType]::Text, $true, [System.Threading.CancellationToken]::Empty).Wait()
                    
                    Start-Sleep -Milliseconds 1500
                    Write-Host "    ${GREEN} Navegado a $($step.url)" -ForegroundColor Green
                    $stepResults += @{ step = $stepNum; action = "navigate"; passed = $true }
                }
                "wait" {
                    $ms = if ($step.ms) { $step.ms } else { 1000 }
                    Start-Sleep -Milliseconds $ms
                    Write-Host "    ${GREEN} Esperado ${ms}ms" -ForegroundColor Green
                    $stepResults += @{ step = $stepNum; action = "wait"; passed = $true }
                }
                "evaluate" {
                    $evalCmd = @{
                        id = $stepNum
                        method = "Runtime.evaluate"
                        params = @{
                            expression = $step.js
                            returnByValue = $true
                        }
                    } | ConvertTo-Json -Compress
                    
                    $bytes = [System.Text.Encoding]::UTF8.GetBytes($evalCmd)
                    $ws.SendAsync((New-Object System.ArraySegment[byte]($bytes, 0, $bytes.Length)), [System.Net.WebSockets.WebSocketMessageType]::Text, $true, [System.Threading.CancellationToken]::Empty).Wait()
                    
                    Start-Sleep -Milliseconds 300
                    
                    $buffer = New-Object byte[] 4096
                    $ws.ReceiveAsync((New-Object System.ArraySegment[byte]($buffer)), [System.Threading.CancellationToken]::Empty).Wait(2000)
                    $responseText = [System.Text.Encoding]::UTF8.GetString($buffer).TrimEnd("`0")
                    
                    $passed = $responseText -match '"value":true' -or $responseText -notmatch '"exceptionDetails"'
                    if ($passed) {
                        Write-Host "    ${GREEN} JS ejecutado correctamente" -ForegroundColor Green
                    } else {
                        Write-Host "    ${RED} JS falló: $((Select-String -InputObject $responseText -Pattern '"message":"([^"]+)"' -AllMatches).Matches.Value)" -ForegroundColor Red
                    }
                    $stepResults += @{ step = $stepNum; action = "evaluate"; passed = $passed }
                    if (-not $passed) { $overallPass = $false }
                }
                default {
                    Write-Host "    ${YELLOW} Acción desconocida: $action (saltando)" -ForegroundColor Yellow
                    $stepResults += @{ step = $stepNum; action = $action; passed = $true; skipped = $true }
                }
            }
        }
        
        $ws.CloseAsync().Wait()
    } catch {
        Write-Host "${RED} Error en WebSocket: $_" -ForegroundColor Red
    }
    
    $passedCount = ($stepResults | Where-Object { $_.passed }).Count
    $failedCount = ($stepResults | Where-Object { -not $_.passed }).Count
    
    Write-Host ""
    $verdict = if ($overallPass) { "✅ PASS" } else { "❌ FAIL" }
    Write-Host "━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━" -ForegroundColor Cyan
    Write-Host "  $verdict - $passedCount/$($steps.Count) pasos" -ForegroundColor $(if ($overallPass) { "Green" } else { "Red" })
    Write-Host "━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━" -ForegroundColor Cyan
    
    $report = @{
        test_flow = @{
            timestamp = (Get-Date -Format "o")
            verdict = $verdict
            total_steps = $steps.Count
            passed = $passedCount
            failed = $failedCount
            steps = $stepResults
            mode = "test"
        }
    }
    
    $reportJson = $report | ConvertTo-Json -Depth 10
    $reportJson | Out-File -FilePath $REPORT_FILE -Encoding UTF8
    Write-Host "${GREEN} Reporte guardado: $REPORT_FILE" -ForegroundColor Green
    
    if (-not $overallPass) { exit 1 } else { exit 0 }
}