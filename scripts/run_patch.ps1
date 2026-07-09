$bytes = [System.IO.File]::ReadAllBytes("c:/Users/javir/vs-code-proyectos/ERP-BEFORE-AI/scripts/patch_scraper.py")
$base64 = [Convert]::ToBase64String($bytes)

$uri = "https://mcp-server.xtremediagnostics.com/shell/exec?cmd=" + [Uri]::EscapeDataString("echo '$base64' | base64 -d > /tmp/patch_scraper.py && docker exec -i ebay_stealth_bot python3 /tmp/patch_scraper.py")
$r = Invoke-RestMethod -Uri $uri -Method GET -Headers @{'X-API-Key'='xtreme-god-v3-8f2d9a1b4c'} -TimeoutSec 60
Write-Host "Patch result:"
Write-Host $r.stdout