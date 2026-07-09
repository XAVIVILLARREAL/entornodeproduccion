# Temp diagnostic script - ejecuta comandos MCP con output capturable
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

Write-Output "=== HEALTH CHECK ==="
Write-Output (Invoke-MCP "echo CONNECTED_OK")

Write-Output "=== ROOT DIR ==="
Write-Output (Invoke-MCP "ls -la /")

Write-Output "=== CHECK /vs-code-proyectos ==="
Write-Output (Invoke-MCP "ls -la /vs-code-proyectos 2>&1; echo EXIT_CODE:$?")

Write-Output "=== DOCKER PS ==="
Write-Output (Invoke-MCP "docker ps --format '{{.Names}} {{.Status}}' 2>&1 | head -20")

Write-Output "=== CODE-SERVER WORKSPACE ==="
Write-Output (Invoke-MCP "docker exec nexus-vscode-web ls -la /config/workspace 2>&1")

Write-Output "=== CLOUDFLARED LOGS ==="
Write-Output (Invoke-MCP "docker logs --tail 10 cloudflared 2>&1")

Write-Output "=== MUTAGEN ON SERVER ==="
Write-Output (Invoke-MCP "which mutagen 2>&1 || echo 'mutagen not found on server'")

Write-Output "=== DOCKER VOLUMES ==="
Write-Output (Invoke-MCP "docker volume ls 2>&1")
