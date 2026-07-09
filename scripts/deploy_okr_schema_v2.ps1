$b64 = Get-Content -Path "C:\Users\javir\vs-code-proyectos\ERP-BEFORE-AI\scripts\001_nexus_okr_schema.b64" -Raw
$b64 = $b64 -replace "`r", "" -replace "`n", ""

# 1. Escribir archivo base64 en host y decodificar a SQL temporal
$cmd = "echo '$b64' | base64 -d > /tmp/001_nexus_okr_schema.sql"
$uri = 'https://mcp-server.xtremediagnostics.com/shell/exec?cmd=' + [System.Uri]::EscapeDataString($cmd)
$r = Invoke-RestMethod -Uri $uri -Method GET -Headers @{'X-API-Key' = 'xtreme-god-v3-8f2d9a1b4c'} -TimeoutSec 60
Write-Host "Paso 1 (Upload): $($r | ConvertTo-Json -Compress)"

# 2. Copiar al contenedor
$cmd2 = "docker cp /tmp/001_nexus_okr_schema.sql supabase-full-db-motor:/tmp/001_nexus_okr_schema.sql"
$uri2 = 'https://mcp-server.xtremediagnostics.com/shell/exec?cmd=' + [System.Uri]::EscapeDataString($cmd2)
$r2 = Invoke-RestMethod -Uri $uri2 -Method GET -Headers @{'X-API-Key' = 'xtreme-god-v3-8f2d9a1b4c'} -TimeoutSec 60
Write-Host "Paso 2 (Docker CP): $($r2 | ConvertTo-Json -Compress)"

# 3. Ejecutar SQL
$cmd3 = "docker exec supabase-full-db-motor sh -c 'psql -U postgres -d postgres -f /tmp/001_nexus_okr_schema.sql'"
$uri3 = 'https://mcp-server.xtremediagnostics.com/shell/exec?cmd=' + [System.Uri]::EscapeDataString($cmd3)
$r3 = Invoke-RestMethod -Uri $uri3 -Method GET -Headers @{'X-API-Key' = 'xtreme-god-v3-8f2d9a1b4c'} -TimeoutSec 60
Write-Host "Paso 3 (SQL Exec): $($r3 | ConvertTo-Json -Compress)"