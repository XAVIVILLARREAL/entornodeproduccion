$bytes = [System.IO.File]::ReadAllBytes("c:/Users/javir/vs-code-proyectos/ERP-BEFORE-AI/scripts/inject_func.py")
$base64 = [Convert]::ToBase64String($bytes)

$uri = "https://mcp-server.xtremediagnostics.com/shell/exec?cmd=" + [Uri]::EscapeDataString("echo '$base64' | base64 -d > /tmp/inject_func.py && docker exec -i ebay_stealth_bot python3 /tmp/inject_func.py")
$r = Invoke-RestMethod -Uri $uri -Method GET -Headers @{'X-API-Key'='xtreme-god-v3-8f2d9a1b4c'} -TimeoutSec 60
Write-Host "Inject result:"
Write-Host $r.stdout