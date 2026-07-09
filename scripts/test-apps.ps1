<#
.SYNOPSIS
    Tests ERP apps using Playwright CLI — opens, snapshots, checks console and network.
.DESCRIPTION
    For each specified app, this script runs Playwright CLI commands to:
    1. Open the app via ?app=<id>
    2. Take a snapshot
    3. Read the browser console
    4. Check network requests for 404/500 errors
    5. Take a screenshot
    Outputs per-app pass/fail indicators.
.PARAMETER ErpUrl
    Base URL of the ERP. Defaults to http://localhost:5010.
.PARAMETER Apps
    Array of app IDs to test. Defaults to panel-general, cotizaciones, inventario.
.PARAMETER ResultsDir
    Directory to save screenshots and logs. Defaults to test-results.
.EXAMPLE
    ./test-apps.ps1
.EXAMPLE
    ./test-apps.ps1 -ErpUrl "http://localhost:5010" -Apps @("panel-general","cotizaciones","inventario","gastos")
#>

param(
    [string]$ErpUrl = "http://localhost:5010",
    [string[]]$Apps = @("panel-general","cotizaciones","inventario"),
    [string]$ResultsDir = "test-results"
)

$ErrorActionPreference = "Continue"

# Ensure results directory exists
New-Item -ItemType Directory -Path $ResultsDir -Force | Out-Null

function Test-App {
    param([string]$AppName, [string]$AppUrl)

    Write-Host "`n───── Testing: $AppName ─────" -ForegroundColor Cyan
    $appOk = $true
    $timestamp = Get-Date -Format "yyyyMMdd-HHmmss"
    $errors = @()

    # 1. Open the app
    Write-Host "  [1/5] Opening $AppUrl ..." -ForegroundColor Gray
    playwright-cli open $AppUrl 2>&1 | Out-Null
    if ($LASTEXITCODE -and $LASTEXITCODE -ne 0) {
        Write-Host "  [1/5]   FAILED to open" -ForegroundColor Red
        return @{ App = $AppName; Ok = $false; Errors = @("Failed to open URL") }
    }
    Start-Sleep -Seconds 2

    # 2. Snapshot
    Write-Host "  [2/5] Taking snapshot ..." -ForegroundColor Gray
    $snapshot = playwright-cli snapshot 2>&1
    if ($snapshot -match "body\.innerText\s*<\s*100|innerText.*\d+") {
        Write-Host "  [2/5]   WHITE SCREEN detected" -ForegroundColor Red
        $appOk = $false
        $errors += "White screen / empty body"
    }

    # 3. Console
    Write-Host "  [3/5] Reading console ..." -ForegroundColor Gray
    $console = playwright-cli console 2>&1
    $consoleErrors = $console | Select-String "(ERROR|error|Cannot read|is not a function|Uncaught|Failed to load)" -CaseSensitive:$false
    if ($consoleErrors) {
        Write-Host "  [3/5]   Console errors found:" -ForegroundColor Red
        $consoleErrors | ForEach-Object { Write-Host "         $_" }
        $appOk = $false
        $errors += $consoleErrors
    }
    # Save full console output
    $console | Out-File -FilePath "$ResultsDir\console-$AppName-$timestamp.log" -Encoding utf8

    # 4. Network requests — check for 404/500
    Write-Host "  [4/5] Checking network requests ..." -ForegroundColor Gray
    $requests = playwright-cli requests 2>&1
    $badRequests = $requests | Select-String "404|500|502|503|timeout"
    if ($badRequests) {
        Write-Host "  [4/5]   Bad HTTP statuses found:" -ForegroundColor Red
        $badRequests | ForEach-Object { Write-Host "         $_" }
        $appOk = $false
        $errors += $badRequests
    }

    # 5. Screenshot
    Write-Host "  [5/5] Taking screenshot ..." -ForegroundColor Gray
    playwright-cli screenshot 2>&1 | Out-Null
    # Copy to results directory if a file was created
    $screenshotFiles = Get-ChildItem ".playwright-cli\page-*.png" -ErrorAction SilentlyContinue
    if ($screenshotFiles) {
        $latest = $screenshotFiles | Sort-Object LastWriteTime -Descending | Select-Object -First 1
        Copy-Item $latest.FullName "$ResultsDir\$AppName-$timestamp.png" -Force
        Write-Host "  [5/5]   Screenshot saved: $ResultsDir\$AppName-$timestamp.png"
    }

    # Result
    $icon = if ($appOk) { "" } else { " " }
    Write-Host "  Result: $icon $AppName" -ForegroundColor $(if ($appOk) { "Green" } else { "Red" })

    return @{ App = $AppName; Ok = $appOk; Errors = $errors }
}

# ─── MAIN ───
Write-Host "══════════════════════════════════════════"
Write-Host "   ERP APP TESTER"
Write-Host "   URL: $ErpUrl"
Write-Host "   Apps: $($Apps -join ', ')"
Write-Host "══════════════════════════════════════════"

$allResults = @()
foreach ($app in $Apps) {
    $url = "$ErpUrl/?app=$app"
    $allResults += Test-App -AppName $app -AppUrl $url
}

# ─── SUMMARY ───
Write-Host "`n══════════════════════════════════════════"
Write-Host "   SUMMARY"
Write-Host "──────────────────────────────────────"
$passed = 0; $failed = 0
foreach ($r in $allResults) {
    if ($r.Ok) { $passed++ } else { $failed++ }
    $icon = if ($r.Ok) { "" } else { " " }
    Write-Host "  $icon $($r.App)"
    if (-not $r.Ok -and $r.Errors) {
        $r.Errors | ForEach-Object { Write-Host "         $_" }
    }
}
Write-Host "──────────────────────────────────────"
if ($failed -eq 0) {
    Write-Host "  All $passed apps passed" -ForegroundColor Green
} else {
    Write-Host "  $passed passed, $failed failed" -ForegroundColor Yellow
}
Write-Host "══════════════════════════════════════════"

if ($failed -gt 0) { exit 1 } else { exit 0 }
