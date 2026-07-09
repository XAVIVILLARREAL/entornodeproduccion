# Abrir Chrome con Remote Debugging
$chromePath = "C:\Program Files\Google\Chrome\Application\chrome.exe"
$debugPort = 9222
$userDataDir = "$env:USERPROFILE\.chrome-debug-erp"
$erpUrl = "http://localhost:5002"

$args = @(
    "--remote-debugging-port=$debugPort",
    "--user-data-dir=$userDataDir",
    "--no-first-run",
    "--no-default-browser-check",
    "--disable-features=TranslateUI,OptimizationGuideModelDownloading,OptimizationHints,MediaRouter,PrivacySandboxSettings4",
    "--disable-crash-reporter",
    "--disable-background-networking",
    "--disable-sync",
    "--disable-extensions",
    "--hide-scrollbars",
    $erpUrl
)

Start-Process $chromePath -ArgumentList $args -WindowStyle Maximized
Write-Host "Chrome iniciado en modo debug con puerto $debugPort"