<#
.SYNOPSIS
    Runs an 8-step Docker Desktop diagnostic.
.DESCRIPTION
    Checks Docker processes, engine version, WSL distros, daemon logs,
    container status, WSL disk usage, .wslconfig, and the Docker Windows service.
    Based on section 3.4.1 of the Docker validation skill.
.EXAMPLE
    ./docker-diagnose.ps1
#>

$ErrorActionPreference = "Continue"

Write-Host "══════════════════════════════════════════"
Write-Host "   DOCKER DESKTOP DIAGNOSTIC"
Write-Host "══════════════════════════════════════════"

# 1. Docker processes
Write-Host "`n[1/8]  Docker processes:"
$procs = Get-Process "*docker*" -ErrorAction SilentlyContinue
if ($procs) {
    $procs | Select-Object Id, ProcessName, Responding, @{n='CPU(s)';e={[math]::Round($_.CPU,1)}} | ForEach-Object {
        $icon = if ($_.Responding) { "" } else { " " }
        Write-Host "  $icon PID $($_.Id) $($_.ProcessName) CPU=$($_.'CPU(s)')s Responding=$($_.Responding)"
    }
} else {
    Write-Host "    No Docker processes running" -ForegroundColor Red
}

# 2. Docker engine version
Write-Host "`n[2/8]  Engine:"
$eng = docker version --format '{{.Server.Version}}' 2>&1
if ($eng -match '^\d') {
    Write-Host "    Server: $eng"
} else {
    Write-Host "    $eng" -ForegroundColor Red
}

# 3. WSL distros
Write-Host "`n[3/8]  WSL distros:"
$wslOut = wsl -l -v 2>&1
if ($wslOut) {
    $wslOut | ForEach-Object { Write-Host "    $_" }
} else {
    Write-Host "    No WSL output (WSL may not be installed)" -ForegroundColor Red
}

# 4. Docker daemon logs (last errors)
Write-Host "`n[4/8]  Docker daemon logs (last errors):"
$logPath = "$env:LOCALAPPDATA\Docker\log\vm\init.log"
if (Test-Path $logPath) {
    $errors = Get-Content $logPath -Tail 30 | Select-String "(error|panic|fatal|failed|OOM|out of memory|disk full|refused|timeout)" -CaseSensitive:$false
    if ($errors) {
        $errors | ForEach-Object { Write-Host "    $_" -ForegroundColor Red }
    } else {
        Write-Host "    No errors in init.log" -ForegroundColor Green
    }
} else {
    Write-Host "    init.log not found at $logPath" -ForegroundColor Yellow
}

# 5. Containers
Write-Host "`n[5/8]  Containers:"
$containers = docker ps -a --format "table {{.Names}}\t{{.Status}}" 2>$null
if ($containers) {
    $containers | ForEach-Object { Write-Host "    $_" }
} else {
    Write-Host "    No containers or Docker not responding" -ForegroundColor Yellow
}

# 6. WSL docker-desktop-data disk usage
Write-Host "`n[6/8]  WSL docker-desktop-data disk:"
$disk = wsl -d docker-desktop-data df -h / 2>$null
if ($disk) {
    $disk | ForEach-Object { Write-Host "    $_" }
} else {
    Write-Host "    Could not query docker-desktop-data distro" -ForegroundColor Yellow
}

# 7. WSL config
Write-Host "`n[7/8]  WSL config (.wslconfig):"
$wslconfig = "$env:USERPROFILE\.wslconfig"
if (Test-Path $wslconfig) {
    Get-Content $wslconfig | ForEach-Object { Write-Host "    $_" }
} else {
    Write-Host "    No .wslconfig (using defaults)" -ForegroundColor Yellow
}

# 8. Docker Windows service
Write-Host "`n[8/8]  Docker service:"
$svc = Get-Service com.docker.service -ErrorAction SilentlyContinue
if ($svc) {
    Write-Host "    Status=$($svc.Status) StartType=$($svc.StartType) Name=$($svc.Name)"
} else {
    Write-Host "    Service 'com.docker.service' not found" -ForegroundColor Yellow
}

Write-Host "`n══════════════════════════════════════════"
Write-Host "Diagnostic complete — review any  indicators above"
Write-Host "══════════════════════════════════════════"
