# Script para inspeccionar cloudflared y configurar transporte Mutagen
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

Write-Output "=== CLOUDFLARED CONFIG ==="
Write-Output (Invoke-MCP "cat /root/.cloudflared/config.yml 2>&1 || docker exec cloudflared cat /etc/cloudflared/config.yml 2>&1 || find / -name 'config.yml' -path '*cloudflared*' 2>/dev/null | head -5")

Write-Output "=== CLOUDFLARED TUNNEL LIST ==="
Write-Output (Invoke-MCP "cloudflared tunnel list 2>&1 || docker exec cloudflared cloudflared tunnel list 2>&1 || echo 'No cloudflared command in container'")

Write-Output "=== SSH SERVER STATUS ==="
Write-Output (Invoke-MCP "systemctl status sshd 2>&1 | head -15 || service ssh status 2>&1 | head -5 || echo 'SSH not found'")

Write-Output "=== CLOUDFLARED PROCESS ==="
Write-Output (Invoke-MCP "docker inspect cloudflared --format '{{.Config.Image}} {{.State.Status}} {{.Args}}' 2>&1; ps aux | grep cloudflared 2>/dev/null | head -5")

Write-Output "=== OPEN PORTS ==="
Write-Output (Invoke-MCP "ss -tlnp | grep -E '22|33076' 2>&1; echo '---'; netstat -tlpn 2>&1 | grep -E '22|33076'")

Write-Output "=== TUNNEL CREDENTIALS ==="
Write-Output (Invoke-MCP "ls -la /root/.cloudflared/ 2>&1; find / -name '*.json' -path '*cloudflared*' 2>/dev/null | head -5")

Write-Output "=== DOCKER COMPOSE ==="
Write-Output (Invoke-MCP "find / -name 'docker-compose*' -path '*cloudflared*' -o -name 'docker-compose*' -path '*tunnel*' 2>/dev/null | head -5")
