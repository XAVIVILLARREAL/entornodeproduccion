$uri = 'https://mcp-server.xtremediagnostics.com/shell/exec?cmd=docker%20exec%20ebay_stealth_bot%20sed%20-i%20%27s%2Fdriver%20%3D%20uc.Chrome(options%3Dopciones%2C%20version_main%3D134)%2FCHROME_PATH%20%3D%20%22%5C%2Fms-playwright%5C%2Fchromium-1217%5C%2Fchrome-linux64%5C%2Fchrome%22%5Cndriver%20%3D%20uc.Chrome(options%3Dopciones%2C%20executable_path%3DCHROME_PATH)%2F%27%20/app/ebay_stealth_scraper.py'
$r = Invoke-RestMethod -Uri $uri -Method GET -Headers @{'X-API-Key'='xtreme-god-v3-8f2d9a1b4c'} -TimeoutSec 30
Write-Host "Fix applied:"
Write-Host $r.stdout