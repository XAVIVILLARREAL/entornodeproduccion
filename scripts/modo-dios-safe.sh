#!/usr/bin/env bash
# ==========================================
# 🛡️ MODO DIOS - Secure Shell Wrapper
# ==========================================
# Lee credenciales de variables de entorno,
# NUNCA de texto plano en el código.
#
# Uso:
#   source .env.modo-dios
#   ./modo-dios-safe.sh sql "SELECT * FROM compras_ebay LIMIT 5"
#   ./modo-dios-safe.sh reload-schema
#   ./modo-dios-safe.sh mcp "docker ps"
# ==========================================
set -euo pipefail

# ── Cargar configuración ───────────────────
SCRIPT_DIR="$(cd "$(dirname "${BASH_SOURCE[0]}")" && pwd)"
ENV_FILE="$SCRIPT_DIR/../.env.modo-dios"

if [[ ! -f "$ENV_FILE" ]]; then
  echo "❌ ERROR: Archivo .env.modo-dios no encontrado en $ENV_FILE"
  echo "   Copia .env.modo-dios.example y configura tus credenciales:"
  echo "   cp .env.modo-dios.example .env.modo-dios"
  exit 1
fi

source "$ENV_FILE"

# ── Validar variables obligatorias ─────────
if [[ -z "${MCP_API_KEY:-}" || "$MCP_API_KEY" == *"CHANGE-ME"* ]]; then
  echo "❌ ERROR: MCP_API_KEY no configurada o usa valor de ejemplo."
  echo "   Edita .env.modo-dios y coloca tu API Key real."
  exit 1
fi

# ── Cloudflare Config ──────────────────────
CF_TOKEN="${CLOUDFLARE_TOKEN:-}"
CF_API="https://api.cloudflare.com/client/v4"

# ── GitHub Config ──────────────────────────
GH_SSH_FINGERPRINT="${GITHUB_SSH_FINGERPRINT:-}"

# ── Rate Limiting simple ───────────────────
# ... (rest of rate limiting logic)
RATE_FILE="/tmp/modo-dios-rate-$(date +%Y%m%d%H%M).count"
RATE_LIMIT="${RATE_LIMIT_PER_MINUTE:-5}"
CURRENT_COUNT=$(cat "$RATE_FILE" 2>/dev/null || echo 0)

if [[ "$CURRENT_COUNT" -ge "$RATE_LIMIT" ]]; then
  echo "⛔ RATE LIMIT: Máximo $RATE_LIMIT ejecuciones por minuto. Espera..."
  exit 1
fi
echo $((CURRENT_COUNT + 1)) > "$RATE_FILE"

# ── IP Check (si está disponible) ──────────
if [[ -n "${ALLOWED_IPS:-}" ]]; then
  CURRENT_IP=$(curl -s ifconfig.me 2>/dev/null || wget -qO- ifconfig.me 2>/dev/null || echo "unknown")
  # Simple check - en producción usar iptables o firewall
  echo "📍 IP actual: $CURRENT_IP (permitidas: $ALLOWED_IPS)"
fi

# ── Función: Ejecutar SQL directo ──────────
function run_sql() {
  local query="$1"
  echo "🗄️  Ejecutando SQL en $DB_NAME..."
  echo "   Query: ${query:0:100}..."
  
  docker exec "$DB_CONTAINER" \
    psql -U "$DB_USER" -d "$DB_NAME" \
    -c "$query"
  
  echo "✅ SQL ejecutado correctamente"
}

# ── Función: Recargar schema PostgREST ─────
function reload_schema() {
  echo "🔄 Recargando schema PostgREST..."
  docker exec "$DB_CONTAINER" \
    psql -U "$DB_USER" -d "$DB_NAME" \
    -c "NOTIFY pgrst, 'reload schema';"
  echo "✅ Schema recargado"
}

# ── Función: Llamar al MCP Bridge ──────────
function call_mcp() {
  local shell_command="$1"
  echo "🌐 Llamando MCP Bridge..."
  
  # 1. Opción Primordial: Ejecución Directa en Host (si Docker está localmente disponible y responde)
  if command -v docker &>/dev/null && docker ps &>/dev/null; then
    echo "   ⚡ Modo Dios Directo: Ejecutando comando directamente en la terminal del host..."
    local exit_code=0
    local stdout=""
    stdout=$(eval "$shell_command" 2>&1) || exit_code=$?
    
    # Escapar el output a formato JSON seguro usando Python
    local escaped_stdout
    escaped_stdout=$(echo -n "$stdout" | python3 -c 'import sys, json; print(json.dumps(sys.stdin.read()))' 2>/dev/null || echo "\"$stdout\"")
    
    local response_json
    response_json="{\"command\": \"$shell_command\", \"exit_code\": $exit_code, \"stdout\": $escaped_stdout, \"stderr\": \"\", \"timestamp\": \"$(date -u +"%Y-%m-%dT%H:%M:%SZ")\"}"
    
    echo "✅ MCP Response (Local Direct 200):"
    echo "$response_json"
    return 0
  fi

  # URL encode the command using pure bash
  local string="${shell_command}"
  local strlen=${#string}
  local encoded=""
  local pos c o
  for (( pos=0 ; pos<strlen ; pos++ )); do
     c=${string:$pos:1}
     case "$c" in
        [-_.~a-zA-Z0-9] ) o="${c}" ;;
        * )               printf -v o '%%%02x' "'$c"
     esac
     encoded+="${o}"
  done
  local encoded_command="${encoded}"
  
  # Detectar dinámicamente la IP de la Gateway de Docker (Host)
  local host_gateway=""
  if command -v ip &>/dev/null; then
    host_gateway=$(ip route show | awk '/default/ {print $3}' | head -n 1)
  elif command -v route &>/dev/null; then
    host_gateway=$(route -n | awk '/^0.0.0.0/ {print $2}' | head -n 1)
  fi

  # Lista de candidatos a evaluar en paralelo
  local candidates=()
  if [[ -n "$host_gateway" ]]; then
    candidates+=(
      "http://${host_gateway}:8002/health"
      "http://${host_gateway}:8003/health"
    )
  fi
  candidates+=(
    "http://xtreme-bridge:8002/health"
    "http://172.17.0.1:8002/health"
    "http://172.18.0.1:8002/health"
    "http://172.20.0.1:8002/health"
    "http://localhost:8002/health"
    "http://127.0.0.1:8002/health"
    "http://host.docker.internal:8002/health"
    "http://localhost:8003/health"
    "${MCP_ENDPOINT%/shell/exec}/health"
  )

  # Crear un archivo temporal para escribir el endpoint que responda primero
  local tmp_file
  tmp_file=$(mktemp)

  echo "   ⚡ Buscando el endpoint local más rápido en paralelo..."
  for health_url in "${candidates[@]}"; do
    if [[ -z "$health_url" ]]; then continue; fi
    (
      # Hacemos una comprobación de salud ultra-rápida (1s de conexión, 2s máx)
      local code
      code=$(curl -s -o /dev/null -w "%{http_code}" "$health_url" \
        -H "$MCP_HEADER_NAME: $MCP_API_KEY" \
        --connect-timeout 1 \
        --max-time 2 2>/dev/null) || true
      if [[ "$code" == "200" ]]; then
        # Escribimos el endpoint de ejecución correspondiente en el archivo temporal
        local exec_ep="${health_url%/health}/shell/exec"
        echo "$exec_ep" >> "$tmp_file"
      fi
    ) &
  done

  # Esperar un máximo de 1.5s a que aparezca la primera respuesta exitosa
  local selected_endpoint=""
  local count=0
  while [[ $count -lt 15 ]]; do
    if [[ -s "$tmp_file" ]]; then
      selected_endpoint=$(head -n 1 "$tmp_file")
      break
    fi
    sleep 0.1
    count=$((count + 1))
  done

  # Limpiar procesos en background restantes y el archivo temporal
  kill $(jobs -p) 2>/dev/null || true
  rm -f "$tmp_file"

  # Si ningún candidato local respondió, caemos en el MCP_ENDPOINT por defecto
  local ep="${selected_endpoint:-$MCP_ENDPOINT}"
  echo "   📍 Endpoint seleccionado: $ep"

  local response=""
  local http_code=""
  local success=false

  # Ejecutamos el comando sobre el endpoint ganador (intentando GET, y si falla POST)
  local res=""
  res=$(curl -s -w "\n%{http_code}" \
    -X GET "$ep?cmd=$encoded_command" \
    -H "$MCP_HEADER_NAME: $MCP_API_KEY" \
    --connect-timeout 2 \
    --max-time 45 2>/dev/null) || true
    
  local code=""
  code=$(echo "$res" | tail -1)
  local body=""
  body=$(echo "$res" | sed '$d')

  if [[ "$code" != "200" ]]; then
    echo "      ⚠️ GET falló ($code). Intentando POST de compatibilidad..."
    local json_data
    json_data=$(python3 -c "import json, sys; print(json.dumps({'command': sys.argv[1]}))" "$shell_command")
    
    res=$(curl -s -w "\n%{http_code}" \
      -X POST "$ep" \
      -H "Content-Type: application/json" \
      -H "$MCP_HEADER_NAME: $MCP_API_KEY" \
      -d "$json_data" \
      --connect-timeout 2 \
      --max-time 45 2>/dev/null) || true
      
    code=$(echo "$res" | tail -1)
    body=$(echo "$res" | sed '$d')
  fi

  if [[ "$code" == "200" ]]; then
    response="$body"
    http_code="$code"
    success=true
  else
    echo "   ❌ Error al ejecutar sobre el endpoint (HTTP $code)"
  fi

  if [ "$success" = true ]; then
    echo "✅ MCP Response (200):"
    echo "$response"
  else
    echo "❌ MCP Error: No se pudo conectar a ningún endpoint de Modo Dios (incluyendo fallbacks)."
    exit 1
  fi
}

# ── Función: Control Cloudflare ────────────
function run_cloudflare() {
  local cmd="${1:-verify}"
  if [[ -z "$CF_TOKEN" ]]; then
    echo "❌ ERROR: CLOUDFLARE_TOKEN no configurado en .env.modo-dios"
    exit 1
  fi

  # Helper para jq si no está instalado
  function _jq() {
    if command -v jq &> /dev/null; then
      jq "$@"
    else
      cat
    fi
  }

  case "$cmd" in
    verify)
      echo "☁️  Verificando Token de Cloudflare..."
      curl -s -X GET "$CF_API/user/tokens/verify" \
        -H "Authorization: Bearer $CF_TOKEN" | _jq .
      ;;
    zones)
      echo "☁️  Listando Zonas (Dominios)..."
      curl -s -X GET "$CF_API/zones" \
        -H "Authorization: Bearer $CF_TOKEN" | _jq .
      ;;

    *)
      echo "❓ Comando Cloudflare desconocido: $cmd"
      echo "   Uso: cloudflare [verify|zones]"
      ;;
  esac
}

# ── Función: Control GitHub ────────────────
function run_github() {
  local cmd="${1:-test}"
  echo "🐙 Iniciando Control GitHub..."
  
  case "$cmd" in
    test)
      echo "🔍 Probando conexión SSH con GitHub..."
      ssh -T git@github.com 2>&1 || true
      ;;
    fingerprint)
      echo "🔑 Fingerprint configurado: $GH_SSH_FINGERPRINT"
      ;;
    *)
      echo "❓ Comando GitHub desconocido: $cmd"
      echo "   Uso: github [test|fingerprint]"
      ;;
  esac
}

# ── Main dispatcher ─────────────────────────
ACTION="${1:-help}"
shift || true

case "$ACTION" in
  sql)
    run_sql "$*"
    ;;
  reload-schema)
    reload_schema
    ;;
  mcp)
    call_mcp "$*"
    ;;
  cloudflare)
    run_cloudflare "${1:-verify}"
    ;;
  github)
    run_github "${1:-test}"
    ;;
  health)
    echo "🏥 Health Check..."
    echo "   DB Container: $(docker ps --filter name=$DB_CONTAINER --format '{{.Status}}' 2>/dev/null || echo 'NOT RUNNING (OR NO DOCKER)')"
    echo "   MCP Endpoint: $(curl -s -o /dev/null -w '%{http_code}' "$MCP_ENDPOINT" 2>/dev/null || echo 'UNREACHABLE')"
    echo "   Cloudflare API: $(curl -s -I "$CF_API/user/tokens/verify" -H "Authorization: Bearer $CF_TOKEN" 2>/dev/null | head -n 1 || echo 'UNREACHABLE')"
    ;;
  help|*)
    echo "🛡️  MODO DIOS - Secure Wrapper"
    echo ""
    echo "Uso: $0 <acción> [argumentos]"
    echo ""
    echo "Acciones:"
    echo "  sql \"QUERY\"        - Ejecutar SQL directo en la DB"
    echo "  reload-schema       - Recargar schema de PostgREST"
    echo "  mcp \"COMMAND\"      - Ejecutar comando via MCP Bridge"
    echo "  cloudflare [cmd]    - Control Cloudflare (verify, zones)"
    echo "  github [cmd]        - Control GitHub (test, fingerprint)"
    echo "  health              - Verificar conectividad general"
    echo ""
    echo "⚠️  Requiere .env.modo-dios configurado"
    ;;
esac

