# SYNC-CLINE-VIA-DIOS.PS1 - Sincronizacion Cline Laptop a Servidor
# Usa Modo Dios API para sincronizar configuracion de Cline

param(
    [ValidateSet("push", "pull", "diff", "status", "help")]
    [string]$Action = "help"
)

$API_ENDPOINT = "https://mcp-server.xtremediagnostics.com/shell/exec"
$API_KEY = "xtreme-god-v3-8f2d9a1b4c"
$LOCAL_PATH = "$env:USERPROFILE\.cline"
$REMOTE_BASE = "/config/data/User/globalStorage/rooveterinaryinc.roo-cline"
$CONTAINER = "nexus-vscode-web"

function Invoke-DiosCommand {
    param([string]$Cmd)
    # URL encode manual para Windows compatibility
    $encoded = $Cmd.Replace(" ", "%20").Replace("/", "%2F").Replace(":", "%3A").Replace("&", "%26")
    $uri = "$API_ENDPOINT`?cmd=$encoded"
    
    # Usar Invoke-RestMethod que es mejor en PowerShell
    try {
        $headers = @{ "X-API-Key" = $API_KEY }
        $response = Invoke-RestMethod -Uri $uri -Headers $headers -SkipCertificateCheck
        return $response
    } catch {
        # Fallback: intentar con curl.exe si Invoke-RestMethod falla
        $result = & curl.exe -k -s "$uri" --header "X-API-Key: $API_KEY" 2>$null
        if ($result) {
            return $result | ConvertFrom-Json
        }
        return $null
    }
}

function Write-Color {
    param([string]$Msg, [string]$Type = "INFO")
    switch ($Type) {
        "INFO"  { Write-Host "[INFO] $Msg" -ForegroundColor Green }
        "WARN"  { Write-Host "[WARN] $Msg" -ForegroundColor Yellow }
        "ERROR" { Write-Host "[ERROR] $Msg" -ForegroundColor Red }
        "OK"    { Write-Host "[OK] $Msg" -ForegroundColor Cyan }
    }
}

function Show-Status {
    Write-Color "=== ESTADO LOCAL ===" "INFO"
    if (Test-Path $LOCAL_PATH) {
        $files = Get-ChildItem -Path $LOCAL_PATH -Recurse -File
        Write-Color "Archivos locales: $($files.Count)" "OK"
        Write-Color "Ubicacion: $LOCAL_PATH" "INFO"
    } else {
        Write-Color "No existe directorio local" "ERROR"
    }

    Write-Color "=== ESTADO REMOTO ===" "INFO"
    $result = Invoke-DiosCommand "find $REMOTE_BASE -type f 2>/dev/null | wc -l"
    if ($result) {
        $count = ($result.stdout -replace '[^0-9]', '')
        Write-Color "Archivos remotos: $count" "OK"
    } else {
        Write-Color "Archivos remotos: (no se pudo conectar)" "ERROR"
    }
    Write-Color "Ubicacion: $CONTAINER`:$REMOTE_BASE" "INFO"
}

function Show-Diff {
    Write-Color "=== DIFERENCIAS ===" "INFO"
    Write-Color "Archivos LOCALES:" "INFO"
    if (Test-Path $LOCAL_PATH) {
        Get-ChildItem -Path $LOCAL_PATH -Recurse -File | ForEach-Object { 
            $rel = $_.FullName.Replace("$LOCAL_PATH\", "")
            Write-Host "  $rel"
        }
    }
    
    Write-Color "Archivos REMOTOS:" "INFO"
    $result = Invoke-DiosCommand "find $REMOTE_BASE -type f 2>/dev/null"
    if ($result -and $result.stdout) {
        Write-Host $result.stdout
    }
}

function Push-ToRemote {
    Write-Color "Subiendo configuracion local al servidor..." "INFO"
    $backupDate = Get-Date -Format "yyyyMMdd_HHmmss"
    $r1 = Invoke-DiosCommand "mkdir -p $REMOTE_BASE/backup_$backupDate"
    $r2 = Invoke-DiosCommand "cp -r $REMOTE_BASE/tasks $REMOTE_BASE/backup_$backupDate/ 2>/dev/null || true"
    Write-Color "Backup remoto en: $REMOTE_BASE/backup_$backupDate" "OK"
    Write-Color "Para subir archivos, usa docker cp desde el host Docker" "WARN"
}

function Pull-FromRemote {
    Write-Color "Descargando configuracion del servidor..." "INFO"
    $backupDate = Get-Date -Format "yyyyMMdd_HHmmss"
    $backupPath = "$LOCAL_PATH`_backup_$backupDate"
    if (Test-Path $LOCAL_PATH) {
        Copy-Item -Path $LOCAL_PATH -Destination $backupPath -Recurse -Force
        Write-Color "Backup local en: $backupPath" "WARN"
    }
    Write-Color "Para descargar, usa docker cp desde el host Docker" "WARN"
}

# Main
Write-Host ""
Write-Host "SYNC CLINE - Laptop a Servidor (Modo Dios)" -ForegroundColor Cyan
Write-Host ""

switch ($Action) {
    "status" { Show-Status }
    "diff"   { Show-Diff }
    "push"   { Push-ToRemote }
    "pull"   { Pull-FromRemote }
    "help"   {
        Write-Host "Uso: .\sync_cline_via_dios.ps1 -Action opcion" -ForegroundColor Yellow
        Write-Host "Opciones:" 
        Write-Host "  status  - Ver estado"
        Write-Host "  diff    - Ver diferencias"
        Write-Host "  push    - Subir al servidor"
        Write-Host "  pull    - Descargar del servidor"
        Write-Host "  help    - Mostrar ayuda"
    }
}