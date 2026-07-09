$fixScript = "import re`nimport sys`n`nwith open('/app/ebay_stealth_scraper.py', 'r', encoding='utf-8') as f:`n    content = f.read()`n`nold_line = 'driver = uc.Chrome(options=opciones, version_main=134)'`nnew_lines = '''CHROME_PATH = \"/ms-playwright/chromium-1217/chrome-linux64/chrome\"`n        driver = uc.Chrome(options=opciones, executable_path=CHROME_PATH)'''`n`ncontent = content.replace(old_line, new_lines)`n`nwith open('/app/ebay_stealth_scraper.py', 'w', encoding='utf-8') as f:`n    f.write(content)`n`nprint('Fix applied!')`n"

$bytes = [System.Text.Encoding]::UTF8.GetBytes($fixScript)
$base64 = [Convert]::ToBase64String($bytes)

$cmd = "echo '$base64' | base64 -d > /tmp/fix_driver.py && docker exec ebay_stealth_bot python3 /tmp/fix_driver.py"
$uri = "https://mcp-server.xtremediagnostics.com/shell/exec?cmd=" + [Uri]::EscapeDataString($cmd)
$r = Invoke-RestMethod -Uri $uri -Method GET -Headers @{'X-API-Key'='xtreme-god-v3-8f2d9a1b4c'} -TimeoutSec 60
Write-Host $r.stdout