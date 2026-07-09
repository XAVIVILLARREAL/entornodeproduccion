$headers = @{"X-API-Key"="xtreme-god-v3-8f2d9a1b4c"}
Write-Host "=== CORS TEST ===" -ForegroundColor Cyan
$c = [System.Uri]::EscapeDataString("docker exec minio_storage curl -s -I -X OPTIONS -H 'Origin: https://erp.xtremediagnostics.com' -H 'Access-Control-Request-Method: PUT' https://nube.xtremediagnostics.com/cotizaciones-xtreme/test.txt")
$r = Invoke-RestMethod -Uri "https://mcp-server.xtremediagnostics.com/shell/exec?cmd=$c" -Headers $headers -Method Get
Write-Host $r.stdout
Write-Host "=== ANONYMOUS POLICY ===" -ForegroundColor Cyan
$p = [System.Uri]::EscapeDataString("docker exec minio_storage mc anonymous get local2/cotizaciones-xtreme/")
$pr = Invoke-RestMethod -Uri "https://mcp-server.xtremediagnostics.com/shell/exec?cmd=$p" -Headers $headers -Method Get
Write-Host $pr.stdout