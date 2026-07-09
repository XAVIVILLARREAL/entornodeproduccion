$uri = 'https://mcp-server.xtremediagnostics.com/shell/exec?cmd=echo%20%22test%22%20%3E%20%2Ftmp%2Ftest.txt%20%26%26%20cat%20%2Ftmp%2Ftest.txt'
$r = Invoke-RestMethod -Uri $uri -Method GET -Headers @{'X-API-Key'='xtreme-god-v3-8f2d9a1b4c'} -TimeoutSec 30
Write-Host "Write test:"
Write-Host $r.stdout