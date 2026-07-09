$headers = @{"X-API-Key"="xtreme-god-v3-8f2d9a1b4c"}
$uri = "https://mcp-server.xtremediagnostics.com/shell/exec?cmd=docker%20exec%20minio_storage%20mc%20ls%20local2%2Fcotizaciones-xtreme%2F"
$response = Invoke-RestMethod -Uri $uri -Headers $headers -Method Get
Write-Host "Contenido cotizaciones-xtreme:"
Write-Host $response.stdout

# Verificar si hay estructura duplicada
$uri2 = "https://mcp-server.xtremediagnostics.com/shell/exec?cmd=docker%20exec%20minio_storage%20mc%20ls%20local2%2F"
$response2 = Invoke-RestMethod -Uri $uri2 -Headers $headers -Method Get
Write-Host "`nTodos los buckets:"
Write-Host $response2.stdout
