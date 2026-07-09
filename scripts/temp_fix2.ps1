# Fix 2 - mutagen-agent + verificar túnel TCP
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

# 1. Extraer mutagen-agent del tarball anidado
Write-Output "=== EXTRAYENDO MUTAGEN-AGENT ==="
Write-Output (Invoke-MCP "cd /tmp && tar xzf mutagen-agents.tar.gz 2>&1 && ls -la mutagen-agent* 2>&1")

# Si no está, buscar
Write-Output (Invoke-MCP "find /tmp -name 'mutagen-agent*' -type f 2>/dev/null; tar tzf /tmp/mutagen-agents.tar.gz 2>&1 | head -20")

# 2. Verificar authorized_keys
Write-Output "`n=== VERIFICANDO SSH KEY ==="
Write-Output (Invoke-MCP "cat /root/.ssh/authorized_keys | wc -c; head -c 100 /root/.ssh/authorized_keys; echo; ls -la /root/.ssh/")

# 3. Verificar el túnel - qué tipo de conexión acepta
Write-Output "`n=== METADATA DEL TUNNEL SSH ==="
Write-Output (Invoke-MCP "cat /tmp/sshtunnel.log 2>&1 | tail -20")

# 4. Ver si el Quick Tunnel TCP generó URL usable
Write-Output "`n=== CHECK TUNNEL URL ==="
Write-Output (Invoke-MCP "curl -s http://localhost:54321/metrics 2>&1 | grep -i tunnel | head -5")
Write-Output (Invoke-MCP "curl -s http://localhost:54321/metrics 2>&1 | grep -i tcp | head -5")

# 5. Ver si podemos obtener la info del túnel
Write-Output "`n=== TUNNEL METRICS ==="
Write-Output (Invoke-MCP "curl -s http://localhost:54321/metrics 2>&1 | grep -E 'cloudflared_tunnel|tunnel_id|hostname' | head -10")

# 6. Test: probar SSH local con la key correcta
Write-Output "`n=== TEST SSH LOCAL (escuchando) ==="
Write-Output (Invoke-MCP "ssh -v -o StrictHostKeyChecking=no -o PasswordAuthentication=no -o ConnectTimeout=3 root@localhost 'id' 2>&1 | head -20")
