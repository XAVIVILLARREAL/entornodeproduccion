# FASE 1 - Configurar Servidor para Mutagen + SSH + Cloudflare B1
$ep = "https://mcp-server.xtremediagnostics.com/shell/exec"
$ak = "xtreme-god-v3-8f2d9a1b4c"

function Invoke-MCP {
    param([string]$Command)
    $enc = [System.Uri]::EscapeDataString($Command)
    $uri = "$($ep)?cmd=$enc"
    try {
        $r = Invoke-WebRequest -Uri $uri -Method GET -Headers @{"X-API-Key"=$ak} -UseBasicParsing -TimeoutSec 30
        Write-Output $r.Content
    } catch {
        Write-Output "ERROR: $($_.Exception.Message)"
    }
}

Write-Output "============================================"
Write-Output "FASE 1.1 - INSTALAR OPENSSH-SERVER"
Write-Output "============================================"

Write-Output "[1] Verificando SSH actual..."
$sshCheck = Invoke-MCP "which sshd 2>&1; dpkg -l openssh-server 2>&1 | tail -3"
Write-Output $sshCheck

Write-Output "[2] Instalando/configurando openssh-server..."
$sshInstall = Invoke-MCP "DEBIAN_FRONTEND=noninteractive apt-get install -y openssh-server 2>&1 | tail -3"
Write-Output $sshInstall

Write-Output "[3] Configurando SSH..."
$sshCfg = Invoke-MCP "sed -i 's/^#PubkeyAuthentication yes/PubkeyAuthentication yes/' /etc/ssh/sshd_config 2>/dev/null; sed -i 's/^PubkeyAuthentication no/PubkeyAuthentication yes/' /etc/ssh/sshd_config 2>/dev/null; sed -i 's/^PasswordAuthentication yes/PasswordAuthentication no/' /etc/ssh/sshd_config 2>/dev/null; echo 'OK'"
Write-Output $sshCfg

Write-Output "[4] Agregando llave SSH de la laptop..."
$sshKey = Invoke-MCP "mkdir -p /root/.ssh && chmod 700 /root/.ssh && echo 'ssh-rsa AAAAB3NzaC1yc2EAAAADAQABAAACAQDP64fARemeSKH6a3RXgQuSoIMqEk/oXHjPP+aAuXpFBfmqUhlng1LHy13QzCXE6Iy2YBmR53uJeBAZAi3lqWEtD3b6QaP2udLmUCKAUy+MbT91LN2iOfCsM0fHKR4wN2FxQk+0aLOvfRzA3WzscQNTeS2cu0eBKUp+45mxevW+fD2xK8kSLmvMoTcLXZgoYp2L/bSroswimxlEhgc/VTRxAW3UFpuqeE2kEKcZEGB4vODRVQYMEhsekV06vSmuEXcvLNd6aNwxDHqWWRMc/q2WZMe3fkQke2zx3uRssZ62v2cNZsJe0tC8sSfMxlY14n8VDtCsbM1ArE58j6SypvcuZCwMPr8G4YD4N4H99FYxB8UZ6T5H7Vp4s2h3FYLiK/9S+fHGZIF41HGwVB2YV4zsNzTOWUbds4LUznstNK3yGZLUix9Go3RQMyJfxhVSuE1wkteYYLXj3a8fDheVDdaMQXBxLn0+LKZjaxDEwLva4Cvc9NnAIkzAqVGW05r7uRtlgzgiuOvIzha+wWwrbuwgVwNU4yPdaTcLvyqN0SUoeVR28I/Lwh8N9tFjx5D86d5Y8UZphGWTZAQHY26Iiwrg/rm7aZVvy+1vWxMEhNBUCpReVKcOt96H/DUG7bgAAOiv1Nc+52RAOi7mDDzfUFfqZd1RLYNpLy20YsPfWFOIMQ==' > /root/.ssh/authorized_keys && chmod 600 /root/.ssh/authorized_keys && echo 'SSH_KEY_ADDED'"
Write-Output $sshKey

Write-Output "[5] Arrancando servicio SSH..."
$sshStart = Invoke-MCP "systemctl start sshd 2>&1 || service ssh start 2>&1; systemctl enable sshd 2>&1; sleep 2; ss -tlnp | grep 22 2>&1; echo '---'; netstat -tlpn 2>&1 | grep 22"
Write-Output $sshStart

Write-Output "============================================"
Write-Output "FASE 1.2 - INSTALAR MUTAGEN EN SERVIDOR"
Write-Output "============================================"

Write-Output "[6] Descargando Mutagen Linux..."
$dl = Invoke-MCP "apt-get install -y -qq curl 2>&1 | tail -2; curl -fsSL -o /tmp/mutagen.tar.gz 'https://github.com/mutagen-io/mutagen/releases/download/v0.18.0/mutagen_linux_amd64_v0.18.0.tar.gz' 2>&1; ls -la /tmp/mutagen.tar.gz 2>&1"
Write-Output $dl

Write-Output "[7] Extrayendo e instalando..."
$install = Invoke-MCP "cd /tmp && tar xzf mutagen.tar.gz 2>&1 && cp mutagen /usr/local/bin/mutagen && cp mutagen-agent /usr/local/bin/mutagen-agent && chmod +x /usr/local/bin/mutagen /usr/local/bin/mutagen-agent && echo 'MUTAGEN_INSTALL_OK'"
Write-Output $install

Write-Output "[8] Verificando..."
$ver = Invoke-MCP "mutagen version 2>&1 && mutagen-agent version 2>&1"
Write-Output $ver

Write-Output "============================================"
Write-Output "FASE 1.3 - CREAR CARPETA DESTINO"
Write-Output "============================================"

$mkdir = Invoke-MCP "mkdir -p /vs-code-proyectos && echo 'DIR_CREADO' && ls -la /vs-code-proyectos"
Write-Output $mkdir

Write-Output "============================================"
Write-Output "FASE 1.4 - INSTALAR CLOUDFLARED (HOST)"
Write-Output "============================================"

Write-Output "[9] Instalando cloudflared host..."
$cfInstall = Invoke-MCP "curl -fsSL -o /usr/local/bin/cloudflared 'https://github.com/cloudflare/cloudflared/releases/latest/download/cloudflared-linux-amd64' 2>&1 && chmod +x /usr/local/bin/cloudflared && cloudflared version 2>&1"
Write-Output $cfInstall

Write-Output "[10] CREANDO QUICK TUNNEL SSH..."
$tunnelStart = Invoke-MCP "nohup cloudflared tunnel --url tcp://localhost:22 --metrics localhost:54321 > /tmp/sshtunnel.log 2>&1 & echo PID:\$!; sleep 3; cat /tmp/sshtunnel.log 2>&1"
Write-Output $tunnelStart

Write-Output "============================================"
Write-Output "FASE 1.5 - RESUMEN SERVIDOR"
Write-Output "============================================"

Write-Output ">>> SSH STATUS:"
Write-Output (Invoke-MCP "systemctl status sshd 2>&1 | head -5 || service ssh status 2>&1 | head -5")

Write-Output ">>> MUTAGEN VERSION:"
Write-Output (Invoke-MCP "mutagen version")

Write-Output ">>> TUNNEL SSH LOG:"
Write-Output (Invoke-MCP "cat /tmp/sshtunnel.log 2>&1; ps aux | grep cloudflared | grep -v grep | head -3")

Write-Output ">>> DESTINO CREADO:"
Write-Output (Invoke-MCP "ls -la / | grep vs-code-proyectos")

Write-Output "FASE 1 COMPLETADA"
