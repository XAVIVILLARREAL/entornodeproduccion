<#
.SYNOPSIS
    Checks all ERP services health in parallel.
.DESCRIPTION
    Loads .env.selfcontained then checks ERP, PostgREST, PostgreSQL and MinIO
    services simultaneously. Outputs a clean table with status indicators.
.PARAMETER EnvFile
    Path to the .env file to load. Defaults to ".env.selfcontained".
.EXAMPLE
    ./health-check.ps1
.EXAMPLE
    ./health-check.ps1 -EnvFile ".env.production"
#>

param(
    [string]$EnvFile = ".env.selfcontained"
)

$ErrorActionPreference = "Stop"
$allOk = $true

# Load environment variables from .env file
if (Test-Path $EnvFile) {
    Get-Content $EnvFile | ForEach-Object {
        if ($_ -match '^\s*([^#=]+)=(.*)') {
            $name = $matches[1].Trim()
            $value = $matches[2].Trim()
            Set-Item -Path "Env:$name" -Value $value -ErrorAction SilentlyContinue
        }
    }
    Write-Host "==> Loaded $EnvFile" -ForegroundColor Cyan
} else {
    Write-Warning "Env file '$EnvFile' not found — using defaults"
}

# ─── PARALLEL HEALTH CHECKS ───
Write-Host "`n==> Checking all services in parallel..." -ForegroundColor Cyan

$jobs = @{}

$jobs.erp = Start-Job -ScriptBlock {
    param($url)
    try {
        $r = Invoke-WebRequest -Uri $url -TimeoutSec 10 -UseBasicParsing -ErrorAction Stop
        $r.StatusCode
    } catch { "FAIL: $($_.Exception.Message)" }
} -ArgumentList "http://localhost:5010"

$jobs.postgrest = Start-Job -ScriptBlock {
    param($url)
    try {
        $r = Invoke-WebRequest -Uri $url -TimeoutSec 10 -UseBasicParsing -ErrorAction Stop
        $r.StatusCode
    } catch { "FAIL: $($_.Exception.Message)" }
} -ArgumentList "http://localhost:3000"

$jobs.postgres = Start-Job -ScriptBlock {
    try {
        $out = docker exec postgres-db pg_isready -U postgres 2>&1
        if ($LASTEXITCODE -eq 0) { "ready" } else { "down: $out" }
    } catch { "FAIL: $($_.Exception.Message)" }
}

$jobs.minio = Start-Job -ScriptBlock {
    param($url)
    try {
        $r = Invoke-WebRequest -Uri $url -TimeoutSec 10 -UseBasicParsing -ErrorAction Stop
        $r.StatusCode
    } catch { "FAIL: $($_.Exception.Message)" }
} -ArgumentList "http://localhost:9002/minio/health/live"

$results = @{}
$jobs.Keys | ForEach-Object {
    $results[$_] = $jobs[$_] | Wait-Job -Timeout 30 | Receive-Job
    Remove-Job $jobs[$_] -ErrorAction SilentlyContinue
}

# ─── OUTPUT TABLE ───
Write-Host "`n══════════════════════════════════════════"
Write-Host "   ERP HEALTH CHECK"
Write-Host "══════════════════════════════════════════"

$checks = @(
    @{ Name = "ERP App";       Key = "erp";       Expect = 200 }
    @{ Name = "PostgREST";     Key = "postgrest"; Expect = 200 }
    @{ Name = "PostgreSQL";    Key = "postgres";  Expect = "ready" }
    @{ Name = "MinIO";         Key = "minio";     Expect = 200 }
)

foreach ($check in $checks) {
    $val = $results[$check.Key]
    $ok = $val -eq $check.Expect
    $icon = if ($ok) { "✅" } else { "❌" }
    Write-Host "  $icon $($check.Name): $val"
    if (-not $ok) { $allOk = $false }
}

Write-Host "──────────────────────────────────────"
if ($allOk) {
    Write-Host "  ✅ All services healthy" -ForegroundColor Green
} else {
    Write-Host "  ❌ Some services are down — check logs" -ForegroundColor Red
}
Write-Host "══════════════════════════════════════════"

if (-not $allOk) { exit 1 } else { exit 0 }
