# Reparar Fase 1 - detalles faltantes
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

# 1. Ver contenido del tar de Mutagen
Write-Output "=== CONTENIDO DEL TAR MUTAGEN ==="
Write-Output (Invoke-MCP "tar tzf /tmp/mutagen.tar.gz 2>&1")

# 2. Intentar arrancar SSH de otra forma
Write-Output "`n=== INTENTANDO ARRANCAR SSH (service) ==="
Write-Output (Invoke-MCP "which sshd; sshd --version 2>&1 | head -1; service ssh start 2>&1 || /usr/sbin/sshd -D & 2>&1; sleep 2; ps aux | grep sshd | grep -v grep | head -3")

# 3. Ver puerto SSH
Write-Output "`n=== PUERTOS ESCUCHANDO ==="
Write-Output (Invoke-MCP "ss -tlnp 2>&1 | head -20")

# 4. Ver URL del túnel SSH
Write-Output "`n=== TUNNEL SSH URL ==="
Write-Output (Invoke-MCP "cat /tmp/sshtunnel.log 2>&1 | grep -oE 'https?://[a-zA-Z0-9.-]+\.trycloudflare\.com' | head -3")

# 5. Ver si el proceso cloudflared host está vivo
Write-Output "`n=== PROCESO CLOUDFLARED HOST ==="
Write-Output (Invoke-MCP "ps aux | grep 'cloudflared tunnel' | grep -v grep | grep -v docker | head -5")

# 6. Para teste: conectividad SSH local
Write-Output "`n=== TEST SSH LOCAL ==="
Write-Output (Invoke-MCP "ssh -o StrictHostKeyChecking=no -o ConnectTimeout=5 root@localhost 'echo SSH_LOCAL_OK' 2>&1 || echo 'SSH_LOCAL_FAILED'")
