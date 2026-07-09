# Script para subir imágenes a MinIO usando API directa
$headers = @{"X-API-Key"="xtreme-god-v3-8f2d9a1b4c"}
$tmpDir = "C:\tmp\filedn_images"

# Credenciales MinIO del alias local2
$MINIO_ENDPOINT = "http://localhost:9000"
$MINIO_ACCESS_KEY = "admin"
$MINIO_SECRET_KEY = "Produccion1520-"
$MINIO_BUCKET = "cotizaciones-xtreme"
$MINIO_PREFIX = "dossier/"

Write-Host "=== SUBIENDO A MINIO (v3 - API directa) ===" -ForegroundColor Cyan

# Función para firmar request S3
function Get-AuthHeader {
    param($Method, $Path, $PayloadHash, $ContentType, $Date)
    
    $signedHeaders = "content-type;host;x-amz-content-sha256;x-amz-date"
    $canonicalRequest = "$Method`n$Path`n`nContent-Type:$ContentType`nhost:localhost`nx-amz-content-sha256:$PayloadHash`nx-amz-date:$Date`n`n$PayloadHash`n$signedHeaders"
    $stringToSign = "AWS4-HMAC-SHA256`n$Date`n20210511/us-east-1/s3/aws4_request`n$(Get-SHA256Hash $canonicalRequest)"
    
    $kDate = HmacSHA256 "AWS4$MINIO_SECRET_KEY" $Date.Substring(0,8)
    $kRegion = HmacSHA256 $kDate "us-east-1"
    $kService = HmacSHA256 $kRegion "s3"
    $kSigning = HmacSHA256 $kService "aws4_request"
    
    $signature = HmacSHA256Hex $kSigning $stringToSign
    
    return "AWS4-HMAC-SHA256 Credential=$MINIO_ACCESS_KEY/20210511/us-east-1/s3/aws4_request, SignedHeaders=$signedHeaders, Signature=$signature"
}

function Get-SHA256Hash {
    param($data)
    $sha256 = [System.Security.Cryptography.SHA256]::Create()
    $hash = $sha256.ComputeHash([System.Text.Encoding]::UTF8.GetBytes($data))
    return [Convert]::ToHexString($hash).ToLower()
}

function HmacSHA256 {
    param($key, $data)
    $hmacsha = New-Object System.Security.Cryptography.HMACSHA256
    $hmacsha.key = [System.Text.Encoding]::UTF8.GetBytes($key)
    $hash = $hmacsha.ComputeHash([System.Text.Encoding]::UTF8.GetBytes($data))
    return $hash
}

function HmacSHA256Hex {
    param($key, $data)
    $hmacsha = New-Object System.Security.Cryptography.HMACSHA256
    $hmacsha.key = $key
    $hash = $hmacsha.ComputeHash([System.Text.Encoding]::UTF8.GetBytes($data))
    return [Convert]::ToHexString($hash).ToLower()
}

$images = @("logo-sin-fondo.png", "3-4-copia.jpg", "collage-1.png", "collage-2.png", "collage-3.png", "portada-face.png")

foreach ($img in $images) {
    $localPath = "$tmpDir\$img"
    
    if (Test-Path $localPath) {
        $size = (Get-Item $localPath).Length
        Write-Host "`nSubiendo: $img ($size bytes)" -ForegroundColor Yellow
        
        # Leer archivo
        $fileBytes = [System.IO.File]::ReadAllBytes($localPath)
        $content = [Convert]::ToBase64String($fileBytes)
        
        # Usar mc para subir directamente desde la máquina host
        # Primero verificar si podemos acceder al bucket desde el host
        $cmd = "curl -s -X PUT `"$MINIO_ENDPOINT/$MINIO_BUCKET/$MINIO_PREFIX$img`" -H `"Content-Type: image/png`" --data-binary `@$localPath`" 2>&1
        
        # Intentar con autenticación
        $curlCmd = @"
curl -X PUT "$MINIO_ENDPOINT/$MINIO_BUCKET/$MINIO_PREFIX$img" -H "Content-Type: image/png" -H "Authorization: AWS4-HMAC-SHA256 Credential=$MINIO_ACCESS_KEY/20210511/us-east-1/s3/aws4_request" --data-binary "@$localPath"
"@
        
        # Primero ver si podemos hacer una petición simple
        $checkCmd = "curl -s -o /dev/null -w '%{http_code}' http://localhost:9000/minio/health/live"
        $encodedCmd = [System.Uri]::EscapeDataString($checkCmd)
        try {
            $healthResp = Invoke-RestMethod -Uri "https://mcp-server.xtremediagnostics.com/shell/exec?cmd=$encodedCmd" -Headers $headers -Method Get
            Write-Host "  Health check: $($healthResp.stdout)" -ForegroundColor Cyan
        } catch {
            Write-Host "  Health check error: $_" -ForegroundColor Red
        }
        
        # Intentar subir con curl
        $uploadCmd = "curl -X PUT `"http://localhost:9000/cotizaciones-xtreme/dossier/$img`" -H `"Content-Type: image/png`" -T `"$localPath`""
        $encodedCmd = [System.Uri]::EscapeDataString($uploadCmd)
        try {
            $uploadResp = Invoke-RestMethod -Uri "https://mcp-server.xtremediagnostics.com/shell/exec?cmd=$encodedCmd" -Headers $headers -Method Get
            Write-Host "  Upload curl: $($uploadResp.stdout)" -ForegroundColor Green
        } catch {
            Write-Host "  Upload curl error: $($_.Exception.Message)" -ForegroundColor Red
        }
        
    } else {
        Write-Host "  NO ENCONTRADO: $localPath" -ForegroundColor Red
    }
}

Write-Host "`n=== VERIFICANDO ===" -ForegroundColor Cyan
$lsCmd = "docker exec minio_storage mc ls local2/cotizaciones-xtreme/dossier/"
$encodedCmd = [System.Uri]::EscapeDataString($lsCmd)
$lsResp = Invoke-RestMethod -Uri "https://mcp-server.xtremediagnostics.com/shell/exec?cmd=$encodedCmd" -Headers $headers -Method Get
Write-Host $lsResp.stdout