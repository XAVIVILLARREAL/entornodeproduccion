# ==========================================
# 🏗️ ARQUITECTURA: Mutagen sobre Cloudflare Tunnel
# ==========================================
# Propósito: Sincronizar C:\Users\javir\vs-code-proyectos
#            entre laptop local y servidor remoto vía Mutagen
# ==========================================

# ─── FUNCIONES AUXILIARES ──────────────────
$ep = "https://mcp-server.xtremediagnostics.com/shell/exec"
$ak = "xtreme-god-v3-8f2d9a1b4c"

function Invoke-MCP {
    param([string]$Command)
    $enc = [System.Uri]::EscapeDataString($Command)
    $uri = "$($ep)?cmd=$enc"
    try {
        $r = Invoke-WebRequest -Uri $uri -Method GET -Headers @{"X-API-Key"=$ak} -UseBasicParsing -TimeoutSec 20
        Write-Output $r.Content
    } catch {
        Write-Output "ERROR: $($_.Exception.Message)"
    }
}

# ════════════════════════════════════════════
# FASE 1: INSTALAR MUTAGEN EN SERVIDOR
# ════════════════════════════════════════════
Write-Output "`n============================================"
Write-Output "FASE 1: INSTALAR MUTAGEN EN SERVIDOR"
Write-Output "============================================"

# Descargar mutagen para Linux
Write-Output "`n[1.1] Descargando Mutagen Linux..."
Write-Output (Invoke-MCP "apt-get update -qq && apt-get install -y -qq wget unzip 2>&1 | tail -5")
Write-Output (Invoke-MCP "curl -fsSL https://github.com/mutagen-io/mutagen/releases/download/v0.18.0/mutagen_linux_amd64_v0.18.0.tar.gz -o /tmp/mutagen.tar.gz 2>&1; echo DOWNLOAD:$?")

# Extraer
Write-Output "`n[1.2] Extrayendo..."
Write-Output (Invoke-MCP "cd /tmp && tar xzf mutagen.tar.gz && cp mutagen /usr/local/bin/mutagen && cp mutagen-agent /usr/local/bin/mutagen-agent && chmod +x /usr/local/bin/mutagen /usr/local/bin/mutagen-agent && echo 'INSTALL_OK'")

# Verificar instalación
Write-Output "`n[1.3] Verificando..."
Write-Output (Invoke-MCP "mutagen version")

# ════════════════════════════════════════════
# FASE 2: CONFIGURAR SSH + CLOUDFLARE
# ════════════════════════════════════════════
Write-Output "`n============================================"
Write-Output "FASE 2: CONFIGURAR SSH EN SERVIDOR"
Write-Output "============================================"

# Verificar si SSH está instalado
Write-Output "`n[2.1] Verificando SSH..."
Write-Output (Invoke-MCP "which sshd 2>&1 && sshd --version 2>&1 | head -2 || echo 'sshd NOT_FOUND'")

# Si no está, instalar
Write-Output "`n[2.2] Instalando/verificando openssh-server..."
Write-Output (Invoke-MCP "DEBIAN_FRONTEND=noninteractive apt-get install -y openssh-server 2>&1 | tail -3")

# Configurar SSH (puerto 22, permitir key auth)
Write-Output "`n[2.3] Configurando SSH..."
Write-Output (Invoke-MCP "sed -i 's/^#PubkeyAuthentication yes/PubkeyAuthentication yes/' /etc/ssh/sshd_config; sed -i 's/^#PasswordAuthentication yes/PasswordAuthentication no/' /etc/ssh/sshd_config; echo 'SSH_CONFIG_OK'")

# Iniciar SSH
Write-Output "`n[2.4] Iniciando SSH..."
Write-Output (Invoke-MCP "systemctl start sshd 2>&1 || service ssh start 2>&1; systemctl enable sshd 2>&1; echo 'SSH_STARTED'")

# Verificar puerto
Write-Output "`n[2.5] Verificando puerto SSH..."
Write-Output (Invoke-MCP "ss -tlnp | grep 22; netstat -tlpn 2>&1 | grep 22")

# Añadir SSH key de laptop
Write-Output "`n[2.6] Configurando SSH key..."
Write-Output (Invoke-MCP "mkdir -p /root/.ssh && chmod 700 /root/.ssh")

# ════════════════════════════════════════════
# FASE 3: CONFIGURAR TÚNEL CLOUDFLARE PARA SSH
# ════════════════════════════════════════════
Write-Output "`n============================================"
Write-Output "FASE 3: EXPONER SSH VÍA CLOUDFLARE"
Write-Output "============================================"

# Obtener tunnel token del contenedor existente
Write-Output "`n[3.1] Obteniendo configuración del túnel..."
Write-Output (Invoke-MCP "docker inspect cloudflared --format '{{index .Config.Env}}' 2>&1 | tr ' ' '\n' | grep -i TUNNEL | head -5")

# Verificar si podemos acceder al host desde el contenedor cloudflared
Write-Output "`n[3.2] Verificando red..."
Write-Output (Invoke-MCP "docker inspect cloudflared --format '{{.HostConfig.NetworkMode}}'")

# ════════════════════════════════════════════
# FASE 4: CREAR CARPETA DESTINO
# ════════════════════════════════════════════
Write-Output "`n============================================"
Write-Output "FASE 4: CREAR CARPETA VS-CODE-PROYECTOS"
Write-Output "============================================"

# Crear en raíz
Write-Output "`n[4.1] Creando /vs-code-proyectos..."
Write-Output (Invoke-MCP "mkdir -p /vs-code-proyectos && ln -s /vs-code-proyectos /config/workspace/vs-code-proyectos 2>/dev/null; echo 'DIR_CREATED'; ls -la /vs-code-proyectos")

# Crear también en el workspace de code-server
Write-Output "`n[4.2] Creando enlace en workspace de code-server..."
Write-Output (Invoke-MCP "docker exec nexus-vscode-web ls -la /config/workspace 2>&1 | head -10")

# ════════════════════════════════════════════
# FASE 5: RESUMEN
# ════════════════════════════════════════════
Write-Output "`n============================================"
Write-Output "RESUMEN DE LO EJECUTADO"
Write-Output "============================================"
Write-Output (Invoke-MCP "echo '--- Mutagen version ---' && mutagen version")
Write-Output (Invoke-MCP "echo '--- SSH status ---' && systemctl status sshd 2>&1 | head -3")
Write-Output (Invoke-MCP "echo '--- Target dir ---' && ls -la /")
Write-Output "`n✅ FASE EJECUTADA"
