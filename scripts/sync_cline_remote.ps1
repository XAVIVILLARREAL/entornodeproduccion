# =============================================================================
# SYNC-CLINE-REMOTE.PS1 - Sincronización Cline Laptop ↔ Servidor
# =============================================================================
# Uso en PowerShell:
#   .\sync_cline_remote.ps1 -Action push   → Sube cambios locales al servidor
#   .\sync_cline_remote.ps1 -Action pull   → Descarga cambios del servidor
#   .\sync_cline_remote.ps1 -Action sync   → Ver diferencias
# =============================================================================

param(
    [ValidateSet("push", "pull", "sync", "help")]
    [string]$Action = "help"
)

$REMOTE_USER = "root"
$REMOTE_HOST = "tu-servidor.com"     # ← CAMBIAR por IP o hostname del servidor
$REMOTE_PATH = "/root/.cline"        # ← Ajustar según el usuario en el servidor
$LOCAL_PATH = "$env:USERPROFILE\.cline"

# Colores para consola
function Write-ColorOutput {
    param([string]$Message, [string]$Type = "INFO")
    
    switch ($Type) {
        "INFO"  { Write-Host "[INFO] $Message" -ForegroundColor Green }
        "WARN"  { Write-Host "[WARN] $Message" -ForegroundColor Yellow }
        "ERROR" { Write-Host "[ERROR] $Message" -ForegroundColor Red }
    }
}

# Verificar que existe la carpeta local
if (-not (Test-Path $LOCAL_PATH)) {
    Write-ColorOutput "No se encontró $LOCAL_PATH" "ERROR"
    exit 1
}

# -----------------------------------------------------------------------------
# PUSH: Subir configuración local al servidor
# -----------------------------------------------------------------------------
function Push-ClineChanges {
    Write-ColorOutput "Subiendo configuración de Cline al servidor..."
    
    $sshKey = "$env:USERPROFILE\.ssh\id_rsa"
    $sshOpts = "-i `"$sshKey`" -o StrictHostKeyChecking=no"
    
    # Usar scp para copiar recursivamente
    scp -r $sshOpts "$LOCAL_PATH\*" "$REMOTE_USER@$REMOTE_HOST`:$REMOTE_PATH/"
    
    if ($LASTEXITCODE -eq 0) {
        Write-ColorOutput "✓ Sincronización completada (local → remoto)"
    } else {
        Write-ColorOutput "✗ Error en la sincronización. Verifica:" "ERROR"
        Write-ColorOutput "  1. SSH key configurada"
        Write-ColorOutput "  2. Conexión al servidor"
        Write-ColorOutput "  3. Permisos de escritura en $REMOTE_PATH"
        exit 1
    }
}

# -----------------------------------------------------------------------------
# PULL: Descargar configuración del servidor
# -----------------------------------------------------------------------------
function Pull-ClineChanges {
    Write-ColorOutput "Descargando configuración de Cline desde el servidor..."
    
    $sshKey = "$env:USERPROFILE\.ssh\id_rsa"
    $sshOpts = "-i `"$sshKey`" -o StrictHostKeyChecking=no"
    
    # Crear backup local primero
    $backupPath = "$LOCAL_PATH`_backup_$(Get-Date -Format 'yyyyMMdd_HHmmss')"
    Copy-Item -Path $LOCAL_PATH -Destination $backupPath -Recurse
    Write-ColorOutput "Backup local creado en: $backupPath" "WARN"
    
    # Descargar desde servidor
    scp -r $sshOpts "$REMOTE_USER@$REMOTE_HOST`:$REMOTE_PATH/*" "$LOCAL_PATH/"
    
    if ($LASTEXITCODE -eq 0) {
        Write-ColorOutput "✓ Sincronización completada (remoto → local)"
    } else {
        Write-ColorOutput "✗ Error en la descarga" "ERROR"
        exit 1
    }
}

# -----------------------------------------------------------------------------
# SYNC: Ver diferencias
# -----------------------------------------------------------------------------
function Show-Differences {
    Write-ColorOutput "Comparando archivos locales con servidor..."
    
    $sshKey = "$env:USERPROFILE\.ssh\id_rsa"
    $sshOpts = "-i `"$sshKey`" -o StrictHostKeyChecking=no"
    
    # Listar archivos remotos
    $remoteFiles = ssh $sshOpts "$REMOTE_USER@$REMOTE_HOST" "find $REMOTE_PATH -type f 2>/dev/null | head -20"
    $localFiles = Get-ChildItem -Path $LOCAL_PATH -Recurse -File | Select-Object -ExpandProperty FullName
    
    Write-ColorOutput "`nArchivos REMOTOS:" "INFO"
    Write-ColorOutput ($remoteFiles -join "`n")
    
    Write-ColorOutput "`nArchivos LOCALES:" "INFO"
    $localFiles | ForEach-Object { Write-ColorOutput $_ }
}

# =============================================================================
# MENÚ PRINCIPAL
# =============================================================================
Write-Host "`n=============================================" -ForegroundColor Cyan
Write-Host "   SYNC CLINE - Laptop ↔ Servidor" -ForegroundColor Cyan
Write-Host "=============================================`n" -ForegroundColor Cyan

switch ($Action) {
    "push" { Push-ClineChanges }
    "pull" { Pull-ClineChanges }
    "sync" { Show-Differences }
    "help" {
        Write-Host "Uso: .\sync_cline_remote.ps1 -Action <opcion>`n" -ForegroundColor Yellow
        Write-Host "Opciones:"
        Write-Host "  push    - Subir cambios locales al servidor"
        Write-Host "  pull    - Descargar cambios del servidor (crea backup)"
        Write-Host "  sync    - Ver diferencias entre local y remoto"
        Write-Host "  help    - Mostrar esta ayuda`n"
        Write-Host "Configuración requerida:"
        Write-Host "  1. Edita `$REMOTE_HOST con la IP de tu servidor"
        Write-Host "  2. Genera SSH key: ssh-keygen -t rsa"
        Write-Host "  3. Copia key al servidor: ssh-copy-id usuario@servidor"
    }
}