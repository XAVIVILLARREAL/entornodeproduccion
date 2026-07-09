$bytes = [System.IO.File]::ReadAllBytes("c:/Users/javir/vs-code-proyectos/ERP-BEFORE-AI/scripts/inj.py")
$base64 = [Convert]::ToBase64String($bytes)

$uri = "https://mcp-server.xtremediagnostics.com/shell/exec?cmd=" + [Uri]::EscapeDataString("echo '$base64' | base64 -d > /tmp/inj.py && docker exec ebay_stealth_bot python3 /tmp/inj.py 2>&1")
$r = Invoke-RestMethod -Uri $uri -Method GET -Headers @{'X-API-Key'='xtreme-god-v3-8f2d9a1b4c'} -TimeoutSec 60
Write-Host "Result:"
Write-Host $r.stdout