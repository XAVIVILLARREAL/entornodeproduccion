$headers = @{'X-API-Key'='xtreme-god-v3-8f2d9a1b4c'}

# Verificar el archivo de test
$cmd = "docker exec ebay_stealth_bot cat /app/test_cookies.py | head -20"
$cmdEsc = [System.Uri]::EscapeDataString($cmd)
$uri = "https://mcp-server.xtremediagnostics.com/shell/exec?cmd=$cmdEsc"
$response = Invoke-RestMethod -Uri $uri -Headers $headers -TimeoutSec 30
Write-Output "=== FILE CONTENT ==="
Write-Output $response.stdout

# Ejecutar con traceback completo
$cmd2 = "docker exec ebay_stealth_bot python3 /app/test_cookies.py 2>&1; echo 'EXIT CODE: '$?"
$cmdEsc2 = [System.Uri]::EscapeDataString($cmd2)
$uri2 = "https://mcp-server.xtremediagnostics.com/shell/exec?cmd=$cmdEsc2"
$response2 = Invoke-RestMethod -Uri $uri2 -Headers $headers -TimeoutSec 180
Write-Output "=== TEST RESULT ==="
Write-Output $response2.stdout