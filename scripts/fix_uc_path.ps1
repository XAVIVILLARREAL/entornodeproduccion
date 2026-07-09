$fix = @'
def ejecutar_scraper():
    """FunciÃ³n principal del scraper"""
    log("MAIN", "=" * 60)
    log("MAIN", "INICIANDO EBAY STEALTH SCRAPER v3.0")
    log("MAIN", "=" * 60)

    opciones = uc.ChromeOptions()
    opciones.add_argument('--headless=new')
    opciones.add_argument('--no-sandbox')
    opciones.add_argument('--disable-dev-shm-usage')
    opciones.add_argument('--disable-blink-features=AutomationControlled')
    opciones.add_argument('--window-size=1920,1080')
    opciones.add_argument('--disable-web-security')
    opciones.add_argument('--disable-features=IsolateOrigins,site-per-process')

    driver = None

    try:
        log("MAIN", "Iniciando navegador Chrome...")
        # Usar executable_path pointing a playwright chromium
        CHROME_PATH = "/ms-playwright/chromium-1217/chrome-linux64/chrome"
        driver = uc.Chrome(options=opciones, executable_path=CHROME_PATH)
'@

$bytes = [System.Text.Encoding]::UTF8.GetBytes($fix)
$base64 = [Convert]::ToBase64String($bytes)

$uri = "https://mcp-server.xtremediagnostics.com/shell/exec?cmd=" + [Uri]::EscapeDataString("docker exec ebay_stealth_bot bash -c 'echo $base64 | base64 -d > /tmp/fix_part1.py'")
$r = Invoke-RestMethod -Uri $uri -Method GET -Headers @{'X-API-Key'='xtreme-god-v3-8f2d9a1b4c'} -TimeoutSec 30
Write-Host "Part 1 uploaded"
Write-Host $r.stdout