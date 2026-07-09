$bytes = [System.IO.File]::ReadAllBytes("C:\Users\javir\vs-code-proyectos\ERP-BEFORE-AI\scripts\test_quantity.py")
$b64 = [System.Convert]::ToBase64String($bytes)
$cmd = "docker exec estafeta_scraper sh -c 'echo `"$b64`" | base64 -d > /app/test_quantity.py'"
$encoded = [System.Uri]::EscapeDataString($cmd)
$uri = "https://mcp-server.xtremediagnostics.com/shell/exec?cmd=$encoded"
Invoke-WebRequest -Uri $uri -Method GET -Headers @{ "X-API-Key" = "xtreme-god-v3-8f2d9a1b4c" } -UseBasicParsing