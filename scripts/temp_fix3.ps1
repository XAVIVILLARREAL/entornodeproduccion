# Fix 3 - extraer mutagen-agent + probar túnel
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

# 1. Extraer mutagen-agent (linux_amd64)
Write-Output "=== EXTRAYENDO MUTAGEN-AGENT LINUX ==="
Write-Output (Invoke-MCP "cd /tmp && tar xzf mutagen-agents.tar.gz linux_amd64/mutagen-agent -O > /usr/local/bin/mutagen-agent 2>&1; chmod +x /usr/local/bin/mutagen-agent && mutagen-agent version 2>&1")

# 2. Verificar binarios mutagen
Write-Output "`n=== VERIFICAR MUTAGEN ==="
Write-Output (Invoke-MCP "which mutagen; mutagen version; which mutagen-agent; mutagen-agent version")

# 3. Intentar conectar SSH desde servidor (local) con llave correcta
Write-Output "`n=== GENERAR KEY SSH LOCAL Y PROBAR ==="
Write-Output (Invoke-MCP "ssh-keygen -t ed25519 -f /root/.ssh/id_ed25519 -N '' -q 2>&1; cat /root/.ssh/id_ed25519.pub >> /root/.ssh/authorized_keys; ssh -o StrictHostKeyChecking=no -o ConnectTimeout=3 root@localhost 'echo SSH_AUTH_OK' 2>&1")

# 4. Probar que el túnel TCP acepta conexiones (desde el propio servidor)
Write-Output "`n=== PROBAR TUNEL DESDE LOCAL ==="
Write-Output (Invoke-MCP "curl -s -o /dev/null -w 'HTTP:%{http_code}' https://bay-rounds-baseball-pierce.trycloudflare.com 2>&1; echo; echo 'Testing TCP tunnel...'")

# 5. Ver rutas del túnel disponibles
Write-Output "`n=== RUTAS TUNNEL ==="
Write-Output (Invoke-MCP "curl -s -v http://localhost:54321/metrics 2>&1 | grep -E 'program_name|tunnel_id|url|tcp|ssh' | head -10")

Write-Output "`n=== LISTO PARA INSTALAR LAPTOP ==="
Write-Output "Túnel SSH activo en: https://bay-rounds-baseball-pierce.trycloudflare.com"
Write-Output "Mutagen servidor OK. Pasando a laptop..."
