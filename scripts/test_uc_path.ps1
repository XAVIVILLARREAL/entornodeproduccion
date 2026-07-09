$uri = 'https://mcp-server.xtremediagnostics.com/shell/exec?cmd=docker%20exec%20ebay_stealth_bot%20python3%20-c%20%22import%20undetected_chromedriver%20as%20uc%3B%20from%20playwright.sync_api%20import%20sync_playwright%3B%20pw%20%3D%20sync_playwright().start()%3B%20b%20%3D%20pw.chromium.launch()%3B%20p%20%3D%20b.executable_path%3B%20pw.stop()%3B%20print(p)%22'
$r = Invoke-RestMethod -Uri $uri -Method GET -Headers @{'X-API-Key'='xtreme-god-v3-8f2d9a1b4c'} -TimeoutSec 30
Write-Host "Playwright path:"
Write-Host $r.stdout