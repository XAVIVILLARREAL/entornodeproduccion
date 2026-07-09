$uri = 'https://mcp-server.xtremediagnostics.com/shell/exec?cmd=find%20/app%20-name%20%22*.py.orig%22%20-o%20-name%20%22*backup*%22%20-type%20f%202>/dev/null%20%7C%20head%20-20'
$r = Invoke-RestMethod -Uri $uri -Method GET -Headers @{'X-API-Key'='xtreme-god-v3-8f2d9a1b4c'} -TimeoutSec 30
Write-Host $r.stdout