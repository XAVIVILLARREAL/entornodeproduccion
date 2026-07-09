# Fix mutagen-agent extraction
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

Write-Output "=== EXTRAYENDO CORRECTAMENTE MUTAGEN-AGENT ==="

# Paso 1: extraer el tarball de agents
$step1 = Invoke-MCP "cd /tmp && rm -rf agents && mkdir agents && cd agents && tar xzf /tmp/mutagen-agents.tar.gz 2>&1 && ls -la"
Write-Output $step1

# Paso 2: ver qué hay dentro de linux_amd64
$step2 = Invoke-MCP "ls -la /tmp/agents/linux_amd64/ 2>&1"
Write-Output $step2

# Paso 3: extraer el binary
$step3 = Invoke-MCP "cd /tmp/agents/linux_amd64 && ls *.tar.gz *.tgz *.gz 2>/dev/null; ls -la 2>/dev/null"
Write-Output $step3

# Si es un tar.gz adentro, extraerlo
$step4 = Invoke-MCP "ls /tmp/agents/linux_amd64/mutagen-agent* 2>/dev/null; file /tmp/agents/linux_amd64/* 2>/dev/null"
Write-Output $step4
