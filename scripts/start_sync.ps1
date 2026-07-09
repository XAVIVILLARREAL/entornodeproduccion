# =============================================
# 🚀 MUTAGEN SYNC - Iniciar sincronizacion
# =============================================
# 1. Inicia proxy Cloudflare para SSH
# 2. Verifica conexion SSH
# 3. Inicia sync Mutagen
# =============================================

$CLOUDFLARED = "C:\Users\javir\.local\bin\cloudflared.exe"
$MUTAGEN = "C:\Users\javir\.local\bin\mutagen.exe"
$SSH = "C:\Windows\System32\OpenSSH\ssh.exe"
$PROXY_PORT = 2222
$CF_LOG = "C:\Users\javir\cf_mutagen.log"

Write-Host "============================================" -ForegroundColor Cyan
Write-Host "  MUTAGEN SYNC - Xtreme Diagnostics" -ForegroundColor Cyan
Write-Host "============================================" -ForegroundColor Cyan

# Paso 1: Verificar que cloudflared existe
if (-not (Test-Path $CLOUDFLARED)) {
    Write-Host "ERROR: cloudflared no encontrado en $CLOUDFLARED" -ForegroundColor Red
    exit 1
}

# Paso 2: Iniciar proxy TCP Cloudflare en background
Write-Host "`n[1/4] Iniciando proxy Cloudflare SSH..." -ForegroundColor Yellow
$proc = Start-Process -FilePath $CLOUDFLARED -ArgumentList "access tcp --hostname mutagen.xtremediagnostics.com --url localhost:$PROXY_PORT --service-token-id 06891345-6e1a-4946-aba6-1323f8c13120 --service-token-secret efa1a50bc67c495f7b034d4a7b85060654217ef56dcd1016ab5cbe172912be6a" -NoNewWindow -PassThru
Start-Sleep 2
Write-Host "  Proxy iniciado (PID: $($proc.Id))" -ForegroundColor Green

# Paso 3: Probar conexion SSH
Write-Host "`n[2/4] Probando conexion SSH a traves del tunel..." -ForegroundColor Yellow
try {
    $result = & $SSH -o StrictHostKeyChecking=no -o ConnectTimeout=10 -i C:\Users\javir\.ssh\id_rsa root@localhost -p $PROXY_PORT "echo OK"
    if ($LASTEXITCODE -eq 0) {
        Write-Host "  SSH OK! Conectado a traves de Cloudflare" -ForegroundColor Green
    } else {
        Write-Host "  SSH fallo (exit: $LASTEXITCODE)" -ForegroundColor Red
        Write-Host "  Revisa que el Access App este bien configurado" -ForegroundColor Yellow
    }
} catch {
    Write-Host "  SSH Error: $_" -ForegroundColor Red
}

# Paso 4: Iniciar Mutagen sync
Write-Host "`n[3/4] Iniciando Mutagen sync..." -ForegroundColor Yellow
$mutagenDir = "C:\Users\javir\vs-code-proyectos\ERP-BEFORE-AI"
if (Test-Path "$mutagenDir\mutagen.yml") {
    & $MUTAGEN project start --project-file "$mutagenDir\mutagen.yml"
    Write-Host "  Mutagen sync iniciado!" -ForegroundColor Green
} else {
    Write-Host "  mutagen.yml no encontrado en $mutagenDir" -ForegroundColor Red
    Write-Host "  Creando sync manual..." -ForegroundColor Yellow
    & $MUTAGEN sync create --name vs-code-proyectos `
        --alpha "C:\Users\javir\vs-code-proyectos" `
        --beta "root@mutagen.xtremediagnostics.com:/vs-code-proyectos" `
        --beta-identity C:\Users\javir\.ssh\id_rsa `
        --beta-connect-protocol SSH
}

# Paso 5: Verificar estado
Write-Host "`n[4/4] Estado de la sincronizacion:" -ForegroundColor Yellow
& $MUTAGEN sync list

Write-Host "`n============================================" -ForegroundColor Green
Write-Host "  SYNC ACTIVO - Los archivos se sincronizan" -ForegroundColor Green
Write-Host "============================================" -ForegroundColor Green
Write-Host "Proxy PID: $($proc.Id) - No cierres esta ventana" -ForegroundColor DarkGray
Write-Host "Para detener: mutagen sync terminate" -ForegroundColor DarkGray
