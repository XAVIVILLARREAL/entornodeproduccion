$base64 = Get-Content "c:/Users/javir/vs-code-proyectos/ERP-BEFORE-AI/scripts/simple_b64.txt" -Raw

# Use printf with base64 decode - more reliable
$cmd = "printf '%s' '" + $base64 + "' | base64 -d > /tmp/simple.py"
$uri = 'https://mcp-server.xtremediagnostics.com/shell/exec?cmd=' + [Uri]::EscapeDataString($cmd)
$r = Invoke-RestMethod -Uri $uri -Method GET -Headers @{'X-API-Key'='xtreme-god-v3-8f2d9a1b4c'} -TimeoutSec 60
Write-Host "Write result:"
Write-Host $r.stdout