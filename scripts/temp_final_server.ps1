# Instalar mutagen-agent + resumen final servidor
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

Write-Output "=== INSTALAR MUTAGEN-AGENT ==="
$agent = Invoke-MCP "cp /tmp/agents/linux_amd64 /usr/local/bin/mutagen-agent && chmod +x /usr/local/bin/mutagen-agent && mutagen-agent version 2>&1"
Write-Output $agent

Write-Output "`n=== EXTRAER VERSION WINDOWS PARA LAPTOP ==="
$winAgent = Invoke-MCP "cp /tmp/agents/windows_amd64 /tmp/mutagen-agent.exe && ls -la /tmp/mutagen-agent.exe"
Write-Output $winAgent

Write-Output "`n=== RESUMEN SERVIDOR ==="
$summary = Invoke-MCP "echo '--- Mutagen ---' && mutagen version && echo '--- Mutagen Agent ---' && mutagen-agent version && echo '--- SSH ---' && ss -tlnp | grep 22 | head -1 && echo '--- Target Dir ---' && ls -la /vs-code-proyectos && echo '--- Tunnel URL ---' && cat /tmp/sshtunnel.log | grep -o 'https://[a-z-]*\.trycloudflare\.com' && echo '--- Clouflared Host ---' && ps aux | grep 'cloudflared tunnel' | grep -v grep | grep -v docker | awk '{print \$2,\$8,\$11,\$12,\$13}'"
Write-Output $summary

Write-Output "`n✅ SERVIDOR LISTO"
