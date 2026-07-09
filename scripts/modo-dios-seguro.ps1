# ==========================================
# 🛡️ MODO DIOS - PowerShell Secure Wrapper
# ==========================================
# Reemplaza a run_modo_dios.ps1 (inseguro)
# Lee credenciales de .env.modo-dios
# NUNCA expone claves en el código fuente
#
# Uso:
#   .\modo-dios-seguro.ps1 sql "SELECT * FROM compras_ebay LIMIT 5"
#   .\modo-dios-seguro.ps1 reload-schema
#   .\modo-dios-seguro.ps1 mcp "docker ps"
#   .\modo-dios-seguro.ps1 health
# ==========================================
param(
    [Parameter(Position=0)]
    [ValidateSet("sql", "reload-schema", "mcp", "health", "help", "supabase", "cloudflare", "github")]
    [string]$Action = "help",
    
    [Parameter(Position=1, ValueFromRemainingArguments=$true)]
    [string[]]$Arguments
)

$ErrorActionPreference = "Stop"

# ── Cargar archivo .env ────────────────────
$ScriptDir = Split-Path -Parent $MyInvocation.MyCommand.Path
$ProjectRoot = Resolve-Path "$ScriptDir\.."
$EnvFile = Join-Path $ProjectRoot ".env.modo-dios"

if (-not (Test-Path $EnvFile)) {
    Write-Host "❌ ERROR: Archivo .env.modo-dios no encontrado en:" -ForegroundColor Red
    Write-Host "   $EnvFile" -ForegroundColor Red
    Write-Host ""
    Write-Host "   Copia el template y configura tus credenciales:" -ForegroundColor Yellow
    Write-Host "   copy .env.modo-dios.example .env.modo-dios" -ForegroundColor Yellow
    exit 1
}

# Cargar variables del .env
Get-Content $EnvFile | ForEach-Object {
    $line = $_.Trim()
    if ($line -and $line -notmatch '^\s*#' -and $line -match '^\s*([^#=]+)=(.*)') {
        $key = $matches[1].Trim()
        $value = $matches[2].Trim()
        # Quitar comillas si existen
        $value = $value -replace '^["'']|["'']$', ''
        [Environment]::SetEnvironmentVariable($key, $value, "Process")
    }
}

# ── Validar credenciales mínimas ───────────
$API_KEY = $env:MCP_API_KEY
if (-not $API_KEY -or $API_KEY -match "CHANGE-ME|TU_KEY|tu_key") {
    Write-Host "❌ ERROR: MCP_API_KEY no configurada o usa valor de ejemplo." -ForegroundColor Red
    Write-Host "   Edita .env.modo-dios con tus credenciales reales." -ForegroundColor Red
    exit 1
}

# ── Rate Limiting ──────────────────────────
$RateLimit = [int]($env:RATE_LIMIT_PER_MINUTE -as [int])
if ($RateLimit -eq 0) { $RateLimit = 10 }
$RateFile = Join-Path $env:TEMP "modo-dios-rate-$((Get-Date).ToString('yyyyMMddHHmm')).count"
$CurrentCount = 0
if (Test-Path $RateFile) {
    $CurrentCount = [int](Get-Content $RateFile -Raw)
}
if ($CurrentCount -ge $RateLimit) {
    Write-Host "⛔ RATE LIMIT: Máximo $RateLimit ejecuciones por minuto." -ForegroundColor Yellow
    Write-Host "   Espera unos segundos y vuelve a intentar." -ForegroundColor Yellow
    exit 1
}
($CurrentCount + 1) | Out-File $RateFile -Encoding ASCII

# ── Funciones ──────────────────────────────

function Invoke-ModoDiosCloudflare {
    param([string]$Cmd = "verify")
    $token = $env:CLOUDFLARE_TOKEN
    $api = "https://api.cloudflare.com/client/v4"
    
    if (-not $token) {
        Write-Host "❌ ERROR: CLOUDFLARE_TOKEN no configurado en .env.modo-dios" -ForegroundColor Red
        return
    }

    $headers = @{"Authorization" = "Bearer $token"}

    switch ($Cmd) {
        "verify" {
            Write-Host "☁️  Verificando Token de Cloudflare..." -ForegroundColor Cyan
            $res = Invoke-WebRequest -Uri "$api/user/tokens/verify" -Headers $headers -Method GET -UseBasicParsing
            $res.Content | ConvertFrom-Json | ConvertTo-Json | Write-Host
        }
        "zones" {
            Write-Host "☁️  Listando Zonas (Dominios)..." -ForegroundColor Cyan
            $res = Invoke-WebRequest -Uri "$api/zones" -Headers $headers -Method GET -UseBasicParsing
            $res.Content | ConvertFrom-Json | ConvertTo-Json | Write-Host
        }
        default {
            Write-Host "❓ Comando Cloudflare desconocido: $Cmd" -ForegroundColor Yellow
        }
    }
}

function Invoke-ModoDiosGitHub {
    param([string]$Cmd = "test")
    
    switch ($Cmd) {
        "test" {
            Write-Host "🔍 Probando conexión SSH con GitHub..." -ForegroundColor Cyan
            ssh -T git@github.com 2>&1 | Write-Host
        }
        "fingerprint" {
            Write-Host "🔑 Fingerprint configurado: $($env:GITHUB_SSH_FINGERPRINT)" -ForegroundColor Cyan
        }
        default {
            Write-Host "❓ Comando GitHub desconocido: $Cmd" -ForegroundColor Yellow
        }
    }
}

function Invoke-ModoDiosSQL {
    param([string]$Query)
    $container = $env:DB_CONTAINER
    $user = $env:DB_USER
    $db = $env:DB_NAME
    
    Write-Host "🗄️  Ejecutando SQL en $db (contenedor: $container)..." -ForegroundColor Cyan
    Write-Host "   Query: $($Query.Substring(0, [Math]::Min(120, $Query.Length)))..." -ForegroundColor DarkGray
    
    $result = docker exec $container psql -U $user -d $db -c $Query 2>&1
    Write-Host $result
    Write-Host "✅ SQL ejecutado" -ForegroundColor Green
}

function Invoke-ModoDiosReloadSchema {
    $container = $env:DB_CONTAINER
    $user = $env:DB_USER
    $db = $env:DB_NAME
    
    Write-Host "🔄 Recargando schema PostgREST..." -ForegroundColor Cyan
    docker exec $container psql -U $user -d $db -c "NOTIFY pgrst, 'reload schema';" 2>&1
    Write-Host "✅ Schema recargado exitosamente" -ForegroundColor Green
}

function Invoke-ModoDiosMCP {
    param([string]$Command)
    $endpoint = $env:MCP_ENDPOINT
    $apiKey = $env:MCP_API_KEY
    $headerName = $env:MCP_HEADER_NAME
    
    Write-Host "🌐 Llamando MCP Bridge..." -ForegroundColor Cyan
    Write-Host "   Command:  $Command" -ForegroundColor DarkGray

    # 1. Opción Primordial: Ejecución Directa en Host (si Docker local está disponible y responde)
    if (Get-Command docker -ErrorAction SilentlyContinue) {
        $dockerOk = $false
        try {
            docker ps > $null 2>&1
            $dockerOk = $true
        } catch {}
        
        if ($dockerOk) {
            Write-Host "   ⚡ Modo Dios Directo: Ejecutando comando directamente en la terminal del host..." -ForegroundColor Green
            $exitCode = 0
            $stdout = ""
            try {
                $stdout = Invoke-Expression $Command 2>&1
            } catch {
                $exitCode = 1
                $stdout = $_.Exception.Message
            }
            
            # Formatear a JSON idéntico al bridge
            $resObj = @{
                command = $Command
                exit_code = $exitCode
                stdout = "$stdout"
                stderr = ""
                timestamp = (Get-Date).ToUniversalTime().ToString("yyyy-MM-ddTHH:mm:ssZ")
            }
            $json = $resObj | ConvertTo-Json -Compress
            Write-Host "✅ MCP Response (Local Direct 200):" -ForegroundColor Green
            Write-Host $json
            return
        }
    }
    
    $encoded = [System.Uri]::EscapeDataString($Command)
    
    $endpoints = @(
        "http://xtreme-bridge:8002/shell/exec",
        "http://172.26.0.1:8002/shell/exec",
        "http://172.17.0.1:8002/shell/exec",
        "http://172.20.0.1:8002/shell/exec",
        "http://172.18.0.1:8002/shell/exec",
        "http://localhost:8002/shell/exec",
        "http://127.0.0.1:8002/shell/exec",
        "http://172.26.0.1:8003/shell/exec",
        "http://172.17.0.1:8003/shell/exec",
        "http://172.20.0.1:8003/shell/exec",
        "http://172.18.0.1:8003/shell/exec",
        "http://localhost:8003/shell/exec",
        $endpoint
    )
    
    $success = $false
    $response = $null
    
    foreach ($ep in $endpoints) {
        if (-not $ep) { continue }
        Write-Host "   Intentando endpoint: $ep..." -ForegroundColor Gray
        
        $code = 0
        $uri = "$ep`?cmd=$encoded"
        try {
            $response = Invoke-WebRequest -Uri $uri -Method GET `
                -Headers @{$headerName = $apiKey} `
                -UseBasicParsing `
                -TimeoutSec 3
            
            $code = $response.StatusCode
        } catch {
            if ($_.Exception.Response) {
                $code = [int]$_.Exception.Response.StatusCode
            }
        }
        
        # Si GET falla, intentamos POST
        if ($code -ne 200) {
            Write-Host "      ⚠️ GET falló ($code). Intentando POST..." -ForegroundColor Yellow
            $bodyJson = @{ command = $Command } | ConvertTo-Json -Compress
            $bytes = [System.Text.Encoding]::UTF8.GetBytes($bodyJson)
            try {
                $response = Invoke-WebRequest -Uri $ep -Method POST `
                    -Headers @{
                        $headerName = $apiKey
                        "Content-Type" = "application/json"
                    } `
                    -Body $bytes `
                    -UseBasicParsing `
                    -TimeoutSec 3
                
                $code = $response.StatusCode
            } catch {
                if ($_.Exception.Response) {
                    $code = [int]$_.Exception.Response.StatusCode
                }
            }
        }
        
        if ($code -eq 200) {
            Write-Host "   ⚡ Conectado exitosamente vía: $ep" -ForegroundColor Green
            $success = $true
            break
        } else {
            Write-Host "   ⚠️ Falló endpoint: $ep (HTTP $code)" -ForegroundColor Yellow
        }
    }
    
    if ($success) {
        Write-Host "✅ MCP Response (HTTP $($response.StatusCode)):" -ForegroundColor Green
        Write-Host $response.Content
    } else {
        Write-Host "❌ MCP Error: No se pudo conectar a ningún endpoint de Modo Dios (incluyendo fallbacks)." -ForegroundColor Red
        exit 1
    }
}

function Invoke-ModoDiosSupabase {
    param([string]$Table, [string]$Params, [string]$Method = "GET")
    $url = $env:SUPABASE_URL
    $key = $env:SUPABASE_KEY
    
    $targetUrl = "$url/rest/v1/$Table"
    if ($Params) { $targetUrl += "?$Params" }
    
    Write-Host "📡 Consultando Supabase: $targetUrl" -ForegroundColor Cyan
    
    try {
        $headers = @{
            "apikey" = $key
            "Authorization" = "Bearer $key"
            "Accept" = "application/json"
        }
        
        $response = Invoke-WebRequest -Uri $targetUrl -Method $Method `
            -Headers $headers -UseBasicParsing -TimeoutSec 15
        
        Write-Host "✅ Supabase Response (HTTP $($response.StatusCode)):" -ForegroundColor Green
        # Pretty print JSON si es posible
        try {
            $json = $response.Content | ConvertFrom-Json
            $json | ConvertTo-Json -Depth 3 | Write-Host
        } catch {
            Write-Host $response.Content
        }
    } catch {
        Write-Host "❌ Supabase Error: $($_.Exception.Message)" -ForegroundColor Red
    }
}

function Show-ModoDiosHealth {
    Write-Host "`n🏥 MODO DIOS - Health Check" -ForegroundColor Magenta
    Write-Host "═══════════════════════════════════════════" -ForegroundColor DarkGray
    
    # DB Container
    $dbStatus = docker ps --filter "name=$($env:DB_CONTAINER)" --format "{{.Status}}" 2>$null
    if ($dbStatus) {
        Write-Host "✅ DB Container: $dbStatus" -ForegroundColor Green
    } else {
        Write-Host "❌ DB Container: NO ENCONTRADO / DETENIDO" -ForegroundColor Red
    }
    
    # MCP Endpoint
    try {
        $mcpResponse = Invoke-WebRequest -Uri $env:MCP_ENDPOINT -Method GET `
            -Headers @{$env:MCP_HEADER_NAME = $env:MCP_API_KEY} `
            -UseBasicParsing -TimeoutSec 5
        Write-Host "✅ MCP Bridge: ONLINE (HTTP $($mcpResponse.StatusCode))" -ForegroundColor Green
    } catch {
        Write-Host "❌ MCP Bridge: $($_.Exception.Message)" -ForegroundColor Red
    }
    
    # Supabase
    try {
        $sbResponse = Invoke-WebRequest -Uri "$($env:SUPABASE_URL)/rest/v1/" -Method GET `
            -Headers @{"apikey" = $env:SUPABASE_KEY} `
            -UseBasicParsing -TimeoutSec 5
        Write-Host "✅ Supabase REST: ONLINE" -ForegroundColor Green
    } catch {
        Write-Host "⚠️  Supabase REST: $($_.Exception.Message)" -ForegroundColor Yellow
    }

    # Cloudflare
    try {
        $cfResponse = Invoke-WebRequest -Uri "https://api.cloudflare.com/client/v4/user/tokens/verify" -Method GET `
            -Headers @{"Authorization" = "Bearer $($env:CLOUDFLARE_TOKEN)"} `
            -UseBasicParsing -TimeoutSec 5
        Write-Host "✅ Cloudflare API: ONLINE" -ForegroundColor Green
    } catch {
        Write-Host "❌ Cloudflare API: $($_.Exception.Message)" -ForegroundColor Red
    }
    
    # Docker info
    $dockerInfo = docker info --format "{{.ContainersRunning}}" 2>$null
    if ($dockerInfo) {
        Write-Host "✅ Docker: $dockerInfo contenedores activos" -ForegroundColor Green
    }
    
    Write-Host "═══════════════════════════════════════════`n" -ForegroundColor DarkGray
}

# ── Main Dispatcher ─────────────────────────
$commandArgs = $Arguments -join " "

switch ($Action) {
    "sql" {
        if (-not $commandArgs) {
            Write-Host "❌ Debes proporcionar una consulta SQL." -ForegroundColor Red
            Write-Host "   Ejemplo: .\modo-dios-seguro.ps1 sql 'SELECT * FROM compras_ebay LIMIT 5'" -ForegroundColor Yellow
            exit 1
        }
        Invoke-ModoDiosSQL -Query $commandArgs
    }
    "reload-schema" {
        Invoke-ModoDiosReloadSchema
    }
    "mcp" {
        if (-not $commandArgs) {
            Write-Host "❌ Debes proporcionar un comando para MCP." -ForegroundColor Red
            Write-Host "   Ejemplo: .\modo-dios-seguro.ps1 mcp 'docker ps'" -ForegroundColor Yellow
            exit 1
        }
        Invoke-ModoDiosMCP -Command $commandArgs
    }
    "cloudflare" {
        Invoke-ModoDiosCloudflare -Cmd $Arguments[0]
    }
    "github" {
        Invoke-ModoDiosGitHub -Cmd $Arguments[0]
    }
    "supabase" {
        # Uso: modo-dios-seguro.ps1 supabase "compras_ebay" "limit=5"
        $table = $Arguments[0]
        $params = if ($Arguments.Count -gt 1) { $Arguments[1..$($Arguments.Count-1)] -join " " } else { "" }
        if (-not $table) {
            Write-Host "❌ Especifica la tabla." -ForegroundColor Red
            Write-Host "   Ejemplo: .\modo-dios-seguro.ps1 supabase compras_ebay 'limit=5'" -ForegroundColor Yellow
            exit 1
        }
        Invoke-ModoDiosSupabase -Table $table -Params $params
    }
    "health" {
        Show-ModoDiosHealth
    }
    "help" {
        Write-Host @"

🛡️  MODO DIOS - Secure PowerShell Wrapper
═══════════════════════════════════════════════
Credenciales: .env.modo-dios (NO commiteado)
═══════════════════════════════════════════════

USO: .\modo-dios-seguro.ps1 <acción> [argumentos]

ACCIONES DISPONIBLES:

  sql "QUERY"         Ejecutar SQL directo en PostgreSQL
  reload-schema       Recargar schema de PostgREST
  mcp "COMMAND"       Ejecutar comando via MCP Bridge
  supabase TABLA PARAMS  Consultar Supabase REST API
  cloudflare [cmd]    Control Cloudflare (verify, zones)
  github [cmd]        Control GitHub (test, fingerprint)
  health              Verificar conectividad de todos los servicios
  
EJEMPLOS:

  .\modo-dios-seguro.ps1 sql "SELECT COUNT(*) FROM compras_ebay"
  .\modo-dios-seguro.ps1 cloudflare verify
  .\modo-dios-seguro.ps1 github test
  .\modo-dios-seguro.ps1 health

⚠️  LAS CREDENCIALES SE LEEN DE .env.modo-dios
    Este archivo NUNCA se sube al repositorio.
    Verifica que existe antes de ejecutar.

"@
    }
}
