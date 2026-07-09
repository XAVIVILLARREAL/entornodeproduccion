#!/usr/bin/env bash
# Scripts de configuración universal para el Servidor MCP de Chrome DevTools.
# Garantiza que las configuraciones MCP estén listas y usa npx (no requiere instalación global).
#
# Reemplaza el enfoque anterior de:
#   - Instalación global de Google Chrome (pesado, ~300MB)
#   - Instalación global de chrome-devtools-mcp (npm install -g)
#   - Path hardcoded /usr/bin/chrome-devtools-mcp
#
# Por el enfoque moderno con npx:
#   - chrome-devtools-mcp se descarga on-demand vía npx -y (siempre última versión)
#   - Usa el Chromium ya instalado en el sistema (Playwright o /usr/bin/chromium)
#   - Sin instalación global, sin mantenimiento de versiones

set -e

echo "=== Configurando Chrome DevTools MCP (modo npx, sin instalación global) ==="

# 1. Validar versión de Node.js (requiere >= 18, recomendado 20+)
if ! command -v node >/dev/null 2>&1; then
    echo "[-] Node.js no está instalado. Instale Node.js >= 18."
    exit 1
fi

NODE_VERSION=$(node -v | cut -d'v' -f2)
NODE_MAJOR=$(echo "$NODE_VERSION" | cut -d'.' -f1)
echo "[+] Node.js v$NODE_VERSION detectado."

if [ "$NODE_MAJOR" -lt 18 ]; then
    echo "[-] Versión de Node.js ($NODE_VERSION) menor a v18. Actualiza antes de continuar."
    exit 1
fi

# 2. Detectar Chrome/Chromium existente (NO instalamos nada nuevo)
CHROME_PATH=""
if command -v google-chrome-stable >/dev/null 2>&1; then
    CHROME_PATH="$(command -v google-chrome-stable)"
elif command -v google-chrome >/dev/null 2>&1; then
    CHROME_PATH="$(command -v google-chrome)"
elif command -v chromium >/dev/null 2>&1; then
    CHROME_PATH="$(command -v chromium)"
elif [ -x "/root/.cache/ms-playwright/chromium-1223/chrome-linux64/chrome" ]; then
    CHROME_PATH="/root/.cache/ms-playwright/chromium-1223/chrome-linux64/chrome"
fi

if [ -n "$CHROME_PATH" ]; then
    echo "[+] Browser detectado: $CHROME_PATH"
else
    echo "[!] ADVERTENCIA: No se detectó Chrome/Chromium. El MCP lo descargará automáticamente."
fi

# 3. Configuración MCP universal — usa npx (sin instalación global)
# chrome-devtools-mcp se descarga automáticamente la última versión cada vez
read -r -d '' MCP_CONFIG <<EOF || true
{
  "mcpServers": {
    "chrome-devtools": {
      "command": "npx",
      "args": [
        "-y",
        "chrome-devtools-mcp@latest",
        "--headless",
        "--chrome-arg=--no-sandbox",
        "--chrome-arg=--disable-setuid-sandbox",
        "--chrome-arg=--disable-dev-shm-usage"
$( [ -n "$CHROME_PATH" ] && echo "        ,\"--executablePath=$CHROME_PATH\"" )
      ]
    }
  }
}
EOF

# 4. Crear configuraciones MCP en ubicaciones estándar del sistema

# Antigravity / Gemini CLI
echo "[*] Configurando Antigravity/Gemini..."
mkdir -p /root/.gemini/config
mkdir -p /root/.gemini/antigravity-cli
echo "$MCP_CONFIG" > /root/.gemini/config/mcp_config.json
echo "$MCP_CONFIG" > /root/.gemini/antigravity-cli/mcp_config.json
echo "[+] Configuración de Antigravity guardada."

# Claude Desktop
CLAUDE_DIR="$HOME/.config/Claude"
mkdir -p "$CLAUDE_DIR"
echo "$MCP_CONFIG" > "$CLAUDE_DIR/claude_desktop_config.json"
echo "[+] Configuración de Claude Desktop guardada."

# Cline / Roo Code (VS Code Extension)
CLINE_DIR="$HOME/.code/User/globalStorage/saoudrizwan.claude-dev/settings"
if [ -d "$HOME/.config/Code" ]; then
    CLINE_DIR="$HOME/.config/Code/User/globalStorage/saoudrizwan.claude-dev/settings"
fi
mkdir -p "$CLINE_DIR"
echo "$MCP_CONFIG" > "$CLINE_DIR/cline_mcp_settings.json"
echo "[+] Configuración de Cline/Roo Code guardada."

# OpenCode (este es el que usa opencode.jsonc)
OPENCODE_DIR="$HOME/.config/opencode"
mkdir -p "$OPENCODE_DIR"
cat > "$OPENCODE_DIR/opencode.jsonc" <<OCEOF
{
  "\$schema": "https://opencode.ai/config.json",
  "mcp": {
    "chrome-devtools": {
      "type": "local",
      "command": ["npx", "-y", "chrome-devtools-mcp@latest"],
      "enabled": true
    }
  }
}
OCEOF
echo "[+] Configuración de OpenCode guardada en $OPENCODE_DIR/opencode.jsonc"

echo ""
echo "=== Configuración Completada Exitosamente ==="
echo ""
echo "[i] Chrome DevTools MCP usa npx — siempre última versión, sin instalación global."
echo "[i] Browser detectado: ${CHROME_PATH:-<será descargado automáticamente por el MCP>}"
echo ""
echo "[i] Para probar manualmente:"
echo "    npx -y chrome-devtools-mcp@latest --headless --chrome-arg=--no-sandbox"
echo ""
echo "[i] Reinicia tu cliente MCP (opencode, antigravity, claude desktop, etc.) para que detecte la nueva config."